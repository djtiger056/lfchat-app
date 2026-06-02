import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:pretty_dio_logger/pretty_dio_logger.dart' show PrettyDioLogger;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:linyu_mobile/utils/network_url_resolver.dart';

class Http {
  static final Http _instance = Http._internal();
  static const String _defaultBaseUrl = 'http://120.26.114.174:9200';
  static const String _defaultAiGatewayBaseUrl = 'http://120.26.114.174:8003';

  factory Http() => _instance;

  late Dio dio;

  Http._internal() {
    dio = Dio(BaseOptions(
      baseUrl: _defaultBaseUrl,
      connectTimeout: const Duration(seconds: 20),
      receiveTimeout: const Duration(seconds: 20),
    ));
    _loadBaseUrl();
    // 添加拦截器
    dio.interceptors
        .add(InterceptorsWrapper(onRequest: (options, handler) async {
      // 从本地存储获取token
      SharedPreferences prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('x-token');
      if (token != null) {
        options.headers['x-token'] = token;
      }
      return handler.next(options);
    }, onResponse: (response, handler) async {
      try {
        response.data = await NetworkUrlResolver.normalizeDynamic(response.data);
      } catch (_) {}
      // 确保 Map 类型正确转换为 Map<String, dynamic>
      if (response.data is Map && response.data is! Map<String, dynamic>) {
        response.data = Map<String, dynamic>.from(response.data);
      }
      return handler.next(response);
    }, onError: (error, handler) {
      if (error.response?.statusCode == 401) {
        // 处理token过期
      }
      return handler.next(error);
    }));
    if (!kReleaseMode)
      dio.interceptors.add(PrettyDioLogger(
        // requestHeader: true,
        // requestBody: true,
        // responseHeader: true,
        responseBody: true,
      ));
  }

  Future<void> _loadBaseUrl() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString('api_base_url');
    if (saved != null && saved.trim().isNotEmpty) {
      dio.options.baseUrl = _normalizeBaseUrl(saved.trim());
    }
  }

  Future<void> setBaseUrl(String baseUrl) async {
    final value = _normalizeBaseUrl(baseUrl);
    if (value.isEmpty) return;
    dio.options.baseUrl = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('api_base_url', value);
  }

  Future<String> getBaseUrl() async {
    final prefs = await SharedPreferences.getInstance();
    final base = prefs.getString('api_base_url') ?? dio.options.baseUrl;
    return _normalizeBaseUrl(base);
  }

  Future<void> setAiGatewayBaseUrl(String baseUrl) async {
    final value = _normalizeBaseUrl(baseUrl);
    if (value.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('ai_gateway_base_url', value);
  }

  Future<String> getAiGatewayBaseUrl() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = (prefs.getString('ai_gateway_base_url') ?? '').trim();
    if (saved.isNotEmpty) return _normalizeBaseUrl(saved);
    final base = prefs.getString('api_base_url') ?? dio.options.baseUrl;
    final derived = _deriveAiGatewayBaseUrl(base);
    return _normalizeBaseUrl(derived);
  }

  String _normalizeBaseUrl(String value) {
    return value.trim().replaceAll(RegExp(r'/+$'), '');
  }

  String _deriveAiGatewayBaseUrl(String apiBaseUrl) {
    final normalized = _normalizeBaseUrl(apiBaseUrl);
    final uri = Uri.tryParse(normalized);
    if (uri == null || uri.scheme.isEmpty || uri.host.isEmpty) {
      return _defaultAiGatewayBaseUrl;
    }
    final int port = uri.hasPort
        ? (uri.port == 9200 ? 8003 : uri.port)
        : 8003;
    return Uri(
      scheme: uri.scheme,
      host: uri.host,
      port: port,
    ).toString();
  }
}
