import 'dart:convert';

class AiCallEvent {
  final String type;
  final String? requestId;
  final String sessionId;
  final int ts;
  final Map<String, dynamic> payload;

  const AiCallEvent({
    required this.type,
    required this.sessionId,
    required this.payload,
    this.requestId,
    required this.ts,
  });

  factory AiCallEvent.create({
    required String type,
    required String sessionId,
    Map<String, dynamic>? payload,
    String? requestId,
  }) {
    return AiCallEvent(
      type: type,
      sessionId: sessionId,
      payload: payload ?? const <String, dynamic>{},
      requestId: requestId,
      ts: DateTime.now().millisecondsSinceEpoch,
    );
  }

  factory AiCallEvent.fromJson(Map<String, dynamic> json) {
    final dynamic payloadValue = json['payload'];
    return AiCallEvent(
      type: (json['event'] ?? json['type'] ?? '').toString(),
      requestId: json['request_id']?.toString(),
      sessionId: (json['session_id'] ?? '').toString(),
      ts: ((json['ts'] as num?) ?? 0).toInt(),
      payload: Map<String, dynamic>.from(
        (payloadValue is Map ? payloadValue : null) ??
            const <String, dynamic>{},
      ),
    );
  }

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{
      'event': type,
      'payload': payload,
    };
    if (requestId != null && requestId!.isNotEmpty) {
      map['request_id'] = requestId;
    }
    if (sessionId.isNotEmpty) {
      map['session_id'] = sessionId;
    }
    if (ts > 0) {
      map['ts'] = ts;
    }
    return map;
  }

  String encode() => jsonEncode(toJson());

  static AiCallEvent? tryDecode(String raw) {
    try {
      final dynamic data = jsonDecode(raw);
      if (data is! Map<String, dynamic>) return null;
      return AiCallEvent.fromJson(data);
    } catch (_) {
      return null;
    }
  }
}
