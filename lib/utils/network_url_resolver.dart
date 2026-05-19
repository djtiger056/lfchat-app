import 'package:shared_preferences/shared_preferences.dart';

class NetworkUrlResolver {
  static const String _defaultApiBaseUrl = 'http://120.26.114.174:9200';
  static const String _defaultAiGatewayBaseUrl = 'http://120.26.114.174:8002';
  static const String _defaultWsUrl = 'ws://120.26.114.174:9100';

  static Future<String> normalizeUrl(String rawUrl) async {
    final config = await _loadConfig();
    return _normalizeUrlWithConfig(rawUrl, config: config);
  }

  static Future<dynamic> normalizeDynamic(dynamic data) async {
    final config = await _loadConfig();
    return _normalizeDynamicWithConfig(data, config: config);
  }

  static String normalizeUrlWithApiBase(
    String rawUrl, {
    required String apiBaseUrl,
    String? aiGatewayBaseUrl,
    String? wsUrl,
  }) {
    final config = _ResolverConfig(
      apiBaseUrl: apiBaseUrl,
      aiGatewayBaseUrl: aiGatewayBaseUrl ?? _deriveAiGatewayBaseUrl(apiBaseUrl),
      wsUrl: wsUrl ?? _deriveWsUrl(apiBaseUrl),
    );
    return _normalizeUrlWithConfig(rawUrl, config: config);
  }

  static String _normalizeUrlWithConfig(
    String rawUrl, {
    required _ResolverConfig config,
  }) {
    final String value = rawUrl.trim();
    if (value.isEmpty) return '';

    final Uri? sourceUri = Uri.tryParse(value);
    if (sourceUri == null || sourceUri.scheme.isEmpty || sourceUri.host.isEmpty) {
      return value;
    }

    final Uri? apiUri = Uri.tryParse(config.apiBaseUrl);
    if (apiUri == null || apiUri.scheme.isEmpty || apiUri.host.isEmpty) {
      return value;
    }

    final bool isWsScheme = sourceUri.scheme == 'ws' || sourceUri.scheme == 'wss';
    final bool isApiPath = sourceUri.path.startsWith('/v1/api/');
    final bool isFilePath =
        sourceUri.path.startsWith('/linyu/') || sourceUri.path.startsWith('/file/');
    final bool isAiPath = sourceUri.path.contains('/api/voice-session');

    if (!isWsScheme && !isApiPath && !isFilePath && !isAiPath) {
      return value;
    }

    Uri targetUri = sourceUri;

    if (isWsScheme) {
      final Uri? wsUri = Uri.tryParse(config.wsUrl);
      if (wsUri == null || wsUri.scheme.isEmpty || wsUri.host.isEmpty) {
        return value;
      }
      targetUri = sourceUri.replace(
        scheme: wsUri.scheme,
        host: wsUri.host,
        port: _resolvePort(wsUri),
      );
      return targetUri.toString();
    }

    if (isAiPath) {
      final Uri? aiUri = Uri.tryParse(config.aiGatewayBaseUrl);
      if (aiUri == null || aiUri.scheme.isEmpty || aiUri.host.isEmpty) {
        return value;
      }
      targetUri = sourceUri.replace(
        scheme: aiUri.scheme,
        host: aiUri.host,
        port: _resolvePort(aiUri),
      );
      return targetUri.toString();
    }

    if (isApiPath) {
      targetUri = sourceUri.replace(
        scheme: apiUri.scheme,
        host: apiUri.host,
        port: _resolvePort(apiUri),
      );
      return targetUri.toString();
    }

    if (isFilePath) {
      // 替换 host 为公网地址，并去掉预签名参数（签名绑定了原始 host，替换后会 403）
      // 前提：MinIO bucket 已设置公开读权限
      targetUri = sourceUri.replace(
        scheme: apiUri.scheme,
        host: apiUri.host,
        port: 9000,
        query: '',
      );
      // Uri.replace(query: '') 会保留 '?'，用 removeFragment 清理
      final cleanUrl = targetUri.toString().split('?').first;
      return cleanUrl;
    }

    return value;
  }

  static dynamic _normalizeDynamicWithConfig(
    dynamic data, {
    required _ResolverConfig config,
  }) {
    if (data is String) {
      return _normalizeUrlWithConfig(data, config: config);
    }
    if (data is List) {
      return data
          .map((item) => _normalizeDynamicWithConfig(item, config: config))
          .toList();
    }
    if (data is Map) {
      return Map<String, dynamic>.fromEntries(
        data.entries.map(
          (entry) => MapEntry(
            entry.key.toString(),
            _normalizeDynamicWithConfig(entry.value, config: config),
          ),
        ),
      );
    }
    return data;
  }

  static Future<_ResolverConfig> _loadConfig() async {
    final prefs = await SharedPreferences.getInstance();
    final String apiBaseUrl =
        (prefs.getString('api_base_url') ?? _defaultApiBaseUrl).trim();
    final String aiGatewayBaseUrl =
        (prefs.getString('ai_gateway_base_url') ?? '').trim();
    final String wsUrl = (prefs.getString('ws_url') ?? '').trim();
    return _ResolverConfig(
      apiBaseUrl: apiBaseUrl.isEmpty ? _defaultApiBaseUrl : apiBaseUrl,
      aiGatewayBaseUrl: aiGatewayBaseUrl.isEmpty
          ? _deriveAiGatewayBaseUrl(apiBaseUrl)
          : aiGatewayBaseUrl,
      wsUrl: wsUrl.isEmpty ? _deriveWsUrl(apiBaseUrl) : wsUrl,
    );
  }

  static String _deriveAiGatewayBaseUrl(String apiBaseUrl) {
    final Uri? uri = Uri.tryParse(apiBaseUrl.trim());
    if (uri == null || uri.scheme.isEmpty || uri.host.isEmpty) {
      return _defaultAiGatewayBaseUrl;
    }
    return Uri(
      scheme: uri.scheme,
      host: uri.host,
      port: 8002,
    ).toString();
  }

  static String _deriveWsUrl(String apiBaseUrl) {
    final Uri? uri = Uri.tryParse(apiBaseUrl.trim());
    if (uri == null || uri.scheme.isEmpty || uri.host.isEmpty) {
      return _defaultWsUrl;
    }
    final String scheme = uri.scheme == 'https' ? 'wss' : 'ws';
    return Uri(
      scheme: scheme,
      host: uri.host,
      port: 9100,
    ).toString();
  }

  static int _resolvePort(Uri uri) {
    if (uri.hasPort) return uri.port;
    return uri.scheme == 'https' || uri.scheme == 'wss' ? 443 : 80;
  }
}

class _ResolverConfig {
  final String apiBaseUrl;
  final String aiGatewayBaseUrl;
  final String wsUrl;

  const _ResolverConfig({
    required this.apiBaseUrl,
    required this.aiGatewayBaseUrl,
    required this.wsUrl,
  });
}
