import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:linyu_mobile/api/http.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AiVoiceSessionToken {
  final String token;
  final int expiresIn;
  final String sessionId;
  final String wsUrl;

  const AiVoiceSessionToken({
    required this.token,
    required this.expiresIn,
    required this.sessionId,
    required this.wsUrl,
  });
}

class AiCallApi {
  final Dio _dio = Http().dio;

  Future<AiVoiceSessionToken> createSessionToken({
    required String chatId,
    required String userId,
    required String deviceId,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final userToken = (prefs.getString('x-token') ?? '').trim();
    if (userToken.isEmpty) {
      throw Exception('登录凭证不存在，请重新登录');
    }

    final aiGatewayBaseUrl = await Http().getAiGatewayBaseUrl();
    final tokenEndpoint = _buildTokenEndpoint(aiGatewayBaseUrl);
    if (kDebugMode) {
      debugPrint('ai_call token endpoint: $tokenEndpoint');
    }
    late final Response response;
    try {
      response = await _dio.post(
        tokenEndpoint,
        data: <String, dynamic>{
          'chat_id': chatId,
          'user_id': userId,
          'device_id': deviceId,
          'platform': 'android',
        },
        options: Options(
          headers: <String, dynamic>{
            'Authorization': 'Bearer $userToken',
          },
        ),
      );
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      final detail = _extractErrorDetail(e.response?.data);
      throw Exception(
        'AI语音网关请求失败(${status ?? 'network'}): $detail',
      );
    }

    final dynamic body = response.data;
    final Map<String, dynamic> payload = _unwrapPayload(body);
    final token = (payload['token'] ?? '').toString().trim();
    final sessionId = (payload['session_id'] ?? '').toString().trim();
    final wsUrl = _normalizeWsUrl(
      (payload['ws_url'] ?? '').toString().trim(),
      aiGatewayBaseUrl,
    );
    if (kDebugMode) {
      final maskedWsUrl = _maskWsUrl(wsUrl);
      debugPrint('ai_call ws_url from server: $maskedWsUrl');
    }
    final expiresIn = ((payload['expires_in'] as num?) ?? 0).toInt();
    if (token.isEmpty || sessionId.isEmpty || wsUrl.isEmpty) {
      throw Exception('语音会话令牌响应缺少关键字段');
    }

    return AiVoiceSessionToken(
      token: token,
      expiresIn: expiresIn,
      sessionId: sessionId,
      wsUrl: wsUrl,
    );
  }

  Map<String, dynamic> _unwrapPayload(dynamic body) {
    if (body is! Map) {
      throw Exception('语音会话令牌响应格式异常');
    }

    final map = Map<String, dynamic>.from(body);
    final data = map['data'];
    if (data is Map) {
      return Map<String, dynamic>.from(data);
    }
    return map;
  }

  String _buildTokenEndpoint(String baseUrl) {
    final normalized = baseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    if (normalized.isEmpty) {
      return '/api/voice-session/token';
    }
    return '$normalized/api/voice-session/token';
  }

  String _extractErrorDetail(dynamic data) {
    if (data is Map) {
      final map = Map<String, dynamic>.from(data);
      final detail = map['detail']?.toString().trim();
      if (detail != null && detail.isNotEmpty) return detail;
      final message = map['message']?.toString().trim();
      if (message != null && message.isNotEmpty) return message;
      final msg = map['msg']?.toString().trim();
      if (msg != null && msg.isNotEmpty) return msg;
    }
    final text = data?.toString().trim() ?? '';
    if (text.isNotEmpty) return text;
    return '网络连接异常或接口不可用';
  }

  String _normalizeWsUrl(String rawWsUrl, String aiGatewayBaseUrl) {
    final raw = rawWsUrl.trim();
    if (raw.isEmpty) return raw;
    if (raw.startsWith('ws://') || raw.startsWith('wss://')) {
      return raw;
    }

    final baseUri = Uri.tryParse(aiGatewayBaseUrl.trim());
    if (baseUri == null || baseUri.host.isEmpty) return raw;
    final wsScheme = baseUri.scheme == 'https' ? 'wss' : 'ws';

    if (raw.startsWith('/')) {
      final relativeUri = Uri.tryParse(raw);
      if (relativeUri == null) return raw;
      return Uri(
        scheme: wsScheme,
        host: baseUri.host,
        port: baseUri.hasPort ? baseUri.port : null,
        path: relativeUri.path,
        query: relativeUri.query.isEmpty ? null : relativeUri.query,
      ).toString();
    }

    if (raw.startsWith('http://') || raw.startsWith('https://')) {
      final uri = Uri.tryParse(raw);
      if (uri == null || uri.host.isEmpty) return raw;
      return Uri(
        scheme: uri.scheme == 'https' ? 'wss' : 'ws',
        host: uri.host,
        port: uri.hasPort ? uri.port : null,
        path: uri.path,
        query: uri.query.isEmpty ? null : uri.query,
      ).toString();
    }

    return raw;
  }

  String _maskWsUrl(String wsUrl) {
    final uri = Uri.tryParse(wsUrl);
    if (uri == null) return wsUrl;
    if (!uri.queryParameters.containsKey('token')) return wsUrl;
    final token = uri.queryParameters['token'] ?? '';
    final masked = token.length <= 8
        ? '***'
        : '${token.substring(0, 4)}***${token.substring(token.length - 4)}';
    final updated = Map<String, String>.from(uri.queryParameters);
    updated['token'] = masked;
    return uri.replace(queryParameters: updated).toString();
  }
}
