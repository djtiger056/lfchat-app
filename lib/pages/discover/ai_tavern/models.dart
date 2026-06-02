class AiTavernMessage {
  final String role;
  final String content;
  final String name;
  final DateTime createdAt;

  const AiTavernMessage({
    required this.role,
    required this.content,
    required this.name,
    required this.createdAt,
  });

  bool get isUser => role == 'user';
}

class AiTavernPreset {
  final String name;
  final String tag;
  final String characterName;
  final String scenario;
  final String persona;
  final String firstMessage;
  final String worldBook;
  final String systemPrompt;

  const AiTavernPreset({
    required this.name,
    required this.tag,
    required this.characterName,
    required this.scenario,
    required this.persona,
    required this.firstMessage,
    required this.worldBook,
    required this.systemPrompt,
  });
}

class AiTavernConfig {
  final String baseUrl;
  final String apiKey;
  final String model;
  final double temperature;
  final double topP;
  final int maxTokens;
  final int presetIndex;

  const AiTavernConfig({
    required this.baseUrl,
    required this.apiKey,
    required this.model,
    required this.temperature,
    required this.topP,
    required this.maxTokens,
    required this.presetIndex,
  });

  AiTavernConfig copyWith({
    String? baseUrl,
    String? apiKey,
    String? model,
    double? temperature,
    double? topP,
    int? maxTokens,
    int? presetIndex,
  }) {
    return AiTavernConfig(
      baseUrl: baseUrl ?? this.baseUrl,
      apiKey: apiKey ?? this.apiKey,
      model: model ?? this.model,
      temperature: temperature ?? this.temperature,
      topP: topP ?? this.topP,
      maxTokens: maxTokens ?? this.maxTokens,
      presetIndex: presetIndex ?? this.presetIndex,
    );
  }
}
