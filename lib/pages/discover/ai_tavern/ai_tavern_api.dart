import 'package:dio/dio.dart';

import 'models.dart';

class AiTavernApi {
  final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 20),
      receiveTimeout: const Duration(seconds: 60),
    ),
  );

  Future<String> sendChat({
    required AiTavernConfig config,
    required AiTavernPreset preset,
    required List<AiTavernMessage> history,
  }) async {
    final endpoint = _chatEndpoint(config.baseUrl);
    final messages = _buildMessages(preset, history);

    try {
      final response = await _dio.post(
        endpoint,
        data: <String, dynamic>{
          'model': config.model.trim(),
          'messages': messages,
          'temperature': config.temperature,
          'top_p': config.topP,
          'max_tokens': config.maxTokens,
        },
        options: Options(
          headers: <String, dynamic>{
            'Content-Type': 'application/json',
            if (config.apiKey.trim().isNotEmpty)
              'Authorization': 'Bearer ${config.apiKey.trim()}',
          },
        ),
      );

      return _extractContent(response.data);
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      final detail = _extractErrorDetail(e.response?.data);
      throw Exception('AI酒馆请求失败(${status ?? 'network'}): $detail');
    }
  }

  List<Map<String, String>> _buildMessages(
    AiTavernPreset preset,
    List<AiTavernMessage> history,
  ) {
    return <Map<String, String>>[
      {
        'role': 'system',
        'content': [
          preset.systemPrompt,
          '当前角色：${preset.characterName}',
          '场景：${preset.scenario}',
          '世界书：${preset.worldBook}',
          '回复要求：保持角色设定，优先用中文，像聊天一样自然回应。',
        ].join('\n\n'),
      },
      ...history.where((item) => item.content.trim().isNotEmpty).map(
            (item) => <String, String>{
              'role': item.role,
              'content': item.content.trim(),
            },
          ),
    ];
  }

  String _chatEndpoint(String rawBaseUrl) {
    final baseUrl = rawBaseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    if (baseUrl.isEmpty) {
      throw Exception('请先填写 AI 接口地址');
    }
    if (baseUrl.endsWith('/chat/completions')) return baseUrl;
    if (baseUrl.endsWith('/v1')) return '$baseUrl/chat/completions';
    return '$baseUrl/v1/chat/completions';
  }

  String _extractContent(dynamic data) {
    if (data is Map) {
      final map = Map<String, dynamic>.from(data);
      final choices = map['choices'];
      if (choices is List && choices.isNotEmpty) {
        final first = choices.first;
        if (first is Map) {
          final message = first['message'];
          if (message is Map) {
            final content = message['content']?.toString().trim();
            if (content != null && content.isNotEmpty) return content;
          }
          final text = first['text']?.toString().trim();
          if (text != null && text.isNotEmpty) return text;
        }
      }
      final content = map['content']?.toString().trim();
      if (content != null && content.isNotEmpty) return content;
    }
    throw Exception('AI响应格式异常');
  }

  String _extractErrorDetail(dynamic data) {
    if (data is Map) {
      final map = Map<String, dynamic>.from(data);
      final error = map['error'];
      if (error is Map) {
        final message = error['message']?.toString().trim();
        if (message != null && message.isNotEmpty) return message;
      }
      for (final key in ['detail', 'message', 'msg']) {
        final value = map[key]?.toString().trim();
        if (value != null && value.isNotEmpty) return value;
      }
    }
    final text = data?.toString().trim() ?? '';
    if (text.isNotEmpty) return text;
    return '网络连接异常或接口不可用';
  }
}
