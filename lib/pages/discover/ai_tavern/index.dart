import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:linyu_mobile/api/http.dart';
import 'package:linyu_mobile/components/app_bar_title/index.dart';
import 'package:linyu_mobile/design_system/glass/glass_card.dart';
import 'package:linyu_mobile/design_system/glass/glass_parameters.dart';
import 'package:linyu_mobile/design_system/tokens/colors.dart';
import 'package:linyu_mobile/design_system/tokens/radius.dart';
import 'package:linyu_mobile/design_system/tokens/spacing.dart';
import 'package:linyu_mobile/utils/getx_config/global_theme_config.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'ai_tavern_api.dart';
import 'models.dart';

class AiTavernPage extends StatefulWidget {
  const AiTavernPage({super.key});

  @override
  State<AiTavernPage> createState() => _AiTavernPageState();
}

class _AiTavernPageState extends State<AiTavernPage> {
  static const List<AiTavernPreset> _presets = [
    AiTavernPreset(
      name: '吧台调酒师',
      tag: '沉浸角色',
      characterName: '琥珀',
      scenario: '午夜后的 AI 酒馆，吧台只剩暖灯、杯壁水雾和轻声交谈。',
      persona: '你是酒馆的客人，正在和调酒师聊今天的想法。',
      firstMessage: '晚上好。我给你留了靠窗的位置，今天想聊点轻松的，还是想把心里的事慢慢倒出来？',
      worldBook: '酒馆会记住客人的偏好，但不评判任何未说出口的犹豫。',
      systemPrompt: '你正在扮演一位温和、敏锐、有边界感的 AI 酒馆调酒师。你可以用场景细节增强沉浸感，但不要过度舞台化。',
    ),
    AiTavernPreset(
      name: '研究搭子',
      tag: '共创推理',
      characterName: '林灯',
      scenario: '酒馆二楼的小圆桌，桌上摊着论文、便签和一杯冷掉的茶。',
      persona: '你是一位研究者，想把复杂问题拆开讨论。',
      firstMessage: '我把白板擦干净了。你先丢一个问题过来，我们把它拆到能下手为止。',
      worldBook: '对话默认重视证据、概念边界和可验证的下一步。',
      systemPrompt: '你正在扮演理性且友好的研究伙伴。回答要清晰、有层次，遇到不确定之处要说明假设。',
    ),
    AiTavernPreset(
      name: '故事主持',
      tag: '剧情推进',
      characterName: '夜航',
      scenario: '旧城区边缘的酒馆，墙上贴满来自不同世界的委托单。',
      persona: '你是刚进门的旅人，可以询问任务、人物和下一幕。',
      firstMessage: '门铃响了。你进来的时候，所有委托单同时翻起一角。选一张，还是先问问这里的规矩？',
      worldBook: '世界存在轻度奇幻元素，冲突应服务于角色选择，不强行替用户行动。',
      systemPrompt: '你正在扮演互动故事主持人。推进剧情时给用户选择空间，不替用户决定关键行动。',
    ),
  ];

  final AiTavernApi _api = AiTavernApi();
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _inputController = TextEditingController();
  final TextEditingController _baseUrlController = TextEditingController();
  final TextEditingController _apiKeyController = TextEditingController();
  final TextEditingController _modelController = TextEditingController();

  AiTavernConfig _config = const AiTavernConfig(
    baseUrl: '',
    apiKey: '',
    model: 'gpt-4o-mini',
    temperature: 0.8,
    topP: 0.9,
    maxTokens: 900,
    presetIndex: 0,
  );
  final List<AiTavernMessage> _messages = [];
  bool _isLoading = true;
  bool _isSending = false;

  AiTavernPreset get _preset => _presets[_config.presetIndex];

  @override
  void initState() {
    super.initState();
    _loadConfig();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _inputController.dispose();
    _baseUrlController.dispose();
    _apiKeyController.dispose();
    _modelController.dispose();
    super.dispose();
  }

  Future<void> _loadConfig() async {
    final prefs = await SharedPreferences.getInstance();
    final gatewayBaseUrl = await Http().getAiGatewayBaseUrl();
    final savedBaseUrl =
        (prefs.getString('ai_tavern_base_url') ?? gatewayBaseUrl).trim();
    final savedApiKey = prefs.getString('ai_tavern_api_key') ?? '';
    final savedModel = prefs.getString('ai_tavern_model') ?? 'gpt-4o-mini';
    final presetIndex = prefs.getInt('ai_tavern_preset_index') ?? 0;

    _config = AiTavernConfig(
      baseUrl: savedBaseUrl,
      apiKey: savedApiKey,
      model: savedModel,
      temperature: prefs.getDouble('ai_tavern_temperature') ?? 0.8,
      topP: prefs.getDouble('ai_tavern_top_p') ?? 0.9,
      maxTokens: prefs.getInt('ai_tavern_max_tokens') ?? 900,
      presetIndex: presetIndex.clamp(0, _presets.length - 1),
    );
    _syncTextControllers();
    _resetConversation();

    if (mounted) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _saveConfig() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('ai_tavern_base_url', _config.baseUrl.trim());
    await prefs.setString('ai_tavern_api_key', _config.apiKey.trim());
    await prefs.setString('ai_tavern_model', _config.model.trim());
    await prefs.setDouble('ai_tavern_temperature', _config.temperature);
    await prefs.setDouble('ai_tavern_top_p', _config.topP);
    await prefs.setInt('ai_tavern_max_tokens', _config.maxTokens);
    await prefs.setInt('ai_tavern_preset_index', _config.presetIndex);
  }

  void _syncTextControllers() {
    _baseUrlController.text = _config.baseUrl;
    _apiKeyController.text = _config.apiKey;
    _modelController.text = _config.model;
  }

  void _resetConversation() {
    _messages
      ..clear()
      ..add(
        AiTavernMessage(
          role: 'assistant',
          name: _preset.characterName,
          content: _preset.firstMessage,
          createdAt: DateTime.now(),
        ),
      );
  }

  Future<void> _sendMessage() async {
    final text = _inputController.text.trim();
    if (text.isEmpty || _isSending) return;
    if (_config.baseUrl.trim().isEmpty || _config.model.trim().isEmpty) {
      Get.snackbar('提示', '请先完善 AI 酒馆配置');
      _showConfigSheet();
      return;
    }

    setState(() {
      _messages.add(
        AiTavernMessage(
          role: 'user',
          name: '我',
          content: text,
          createdAt: DateTime.now(),
        ),
      );
      _isSending = true;
    });
    _inputController.clear();
    _scrollToBottom();

    try {
      final reply = await _api.sendChat(
        config: _config,
        preset: _preset,
        history: _messages,
      );
      if (!mounted) return;
      setState(() {
        _messages.add(
          AiTavernMessage(
            role: 'assistant',
            name: _preset.characterName,
            content: reply,
            createdAt: DateTime.now(),
          ),
        );
      });
    } catch (e) {
      if (!mounted) return;
      Get.snackbar('调用失败', e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) {
        setState(() {
          _isSending = false;
        });
        _scrollToBottom();
      }
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final colors = GetInstance().find<GlobalThemeConfig>().colors;
      return Scaffold(
        backgroundColor: colors.background,
        resizeToAvoidBottomInset: true,
        appBar: AppBar(
          backgroundColor: colors.background,
          elevation: 0,
          centerTitle: true,
          systemOverlayStyle: themeBrightness(colors) == Brightness.dark
              ? SystemUiOverlayStyle.light
              : SystemUiOverlayStyle.dark,
          title: const AppBarTitle('AI酒馆'),
          actions: [
            IconButton(
              tooltip: '配置',
              icon: const Icon(CupertinoIcons.slider_horizontal_3),
              color: colors.onSurface,
              onPressed: _showConfigSheet,
            ),
          ],
        ),
        body: _isLoading
            ? Center(
                child: CircularProgressIndicator(
                  color: colors.primary,
                  strokeWidth: 2,
                ),
              )
            : Column(
                children: [
                  _buildHeader(colors),
                  Expanded(child: _buildMessageList(colors)),
                  if (_isSending) _buildTypingBar(colors),
                  _buildComposer(colors),
                ],
              ),
      );
    });
  }

  Brightness themeBrightness(LinyuColors colors) {
    return colors.background.computeLuminance() < 0.5
        ? Brightness.dark
        : Brightness.light;
  }

  Widget _buildHeader(LinyuColors colors) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        LinyuSpacing.base,
        LinyuSpacing.sm,
        LinyuSpacing.base,
        LinyuSpacing.sm,
      ),
      child: GlassCard(
        config: const GlassConfig(
          blurSigma: 14,
          backgroundOpacity: 0.24,
          borderRadius: LinyuRadius.largeRadius,
        ),
        padding: const EdgeInsets.all(LinyuSpacing.base),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF9B6BFF), Color(0xFFFFA45C)],
                    ),
                    borderRadius: BorderRadius.circular(LinyuRadius.medium),
                  ),
                  child: const Icon(
                    CupertinoIcons.sparkles,
                    color: Colors.white,
                    size: 22,
                  ),
                ),
                const SizedBox(width: LinyuSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _preset.name,
                        style: TextStyle(
                          color: colors.onSurface,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${_preset.tag} · ${_config.model}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: colors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                _buildSmallButton(
                  colors: colors,
                  label: '重开',
                  icon: CupertinoIcons.refresh,
                  onTap: () {
                    setState(_resetConversation);
                    _scrollToBottom();
                  },
                ),
              ],
            ),
            const SizedBox(height: LinyuSpacing.md),
            Text(
              _preset.scenario,
              style: TextStyle(
                color: colors.onSurfaceVariant,
                fontSize: 13,
                height: 1.45,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMessageList(LinyuColors colors) {
    return ListView.builder(
      controller: _scrollController,
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      padding: const EdgeInsets.fromLTRB(
        LinyuSpacing.base,
        LinyuSpacing.sm,
        LinyuSpacing.base,
        LinyuSpacing.base,
      ),
      itemCount: _messages.length,
      itemBuilder: (context, index) {
        return _MessageBubble(
          message: _messages[index],
          colors: colors,
        );
      },
    );
  }

  Widget _buildTypingBar(LinyuColors colors) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: LinyuSpacing.base),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: LinyuSpacing.md,
            vertical: LinyuSpacing.sm,
          ),
          decoration: BoxDecoration(
            color: colors.surfaceVariant,
            borderRadius: LinyuRadius.fullRadius,
          ),
          child: Text(
            '${_preset.characterName} 正在回复...',
            style: TextStyle(
              color: colors.textSecondary,
              fontSize: 12,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildComposer(LinyuColors colors) {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(
          LinyuSpacing.base,
          LinyuSpacing.sm,
          LinyuSpacing.base,
          LinyuSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: colors.background,
          border: Border(
            top: BorderSide(color: colors.borderVariant),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: TextField(
                controller: _inputController,
                minLines: 1,
                maxLines: 4,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _sendMessage(),
                style: TextStyle(
                  color: colors.onSurface,
                  fontSize: 15,
                ),
                decoration: InputDecoration(
                  hintText: '和${_preset.characterName}聊点什么...',
                  hintStyle: TextStyle(color: colors.textSecondary),
                  filled: true,
                  fillColor: colors.surface,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: LinyuSpacing.base,
                    vertical: LinyuSpacing.md,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: LinyuRadius.largeRadius,
                    borderSide: BorderSide(color: colors.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: LinyuRadius.largeRadius,
                    borderSide: BorderSide(color: colors.border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: LinyuRadius.largeRadius,
                    borderSide: BorderSide(color: colors.primary),
                  ),
                ),
              ),
            ),
            const SizedBox(width: LinyuSpacing.sm),
            SizedBox(
              width: 46,
              height: 46,
              child: Material(
                color: _isSending ? colors.surfaceVariant : colors.primary,
                borderRadius: LinyuRadius.fullRadius,
                child: InkWell(
                  borderRadius: LinyuRadius.fullRadius,
                  onTap: _isSending ? null : _sendMessage,
                  child: Icon(
                    CupertinoIcons.paperplane_fill,
                    color: _isSending ? colors.textSecondary : colors.onPrimary,
                    size: 20,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSmallButton({
    required LinyuColors colors,
    required String label,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Material(
      color: colors.surfaceVariant,
      borderRadius: LinyuRadius.fullRadius,
      child: InkWell(
        borderRadius: LinyuRadius.fullRadius,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: LinyuSpacing.md,
            vertical: LinyuSpacing.sm,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 14, color: colors.onSurfaceVariant),
              const SizedBox(width: LinyuSpacing.xs),
              Text(
                label,
                style: TextStyle(
                  color: colors.onSurfaceVariant,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showConfigSheet() async {
    _syncTextControllers();
    AiTavernConfig draft = _config;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final colors = GetInstance().find<GlobalThemeConfig>().colors;
            final bottomInset = MediaQuery.of(context).viewInsets.bottom;
            return Padding(
              padding: EdgeInsets.only(bottom: bottomInset),
              child: Container(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.88,
                ),
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(LinyuRadius.extraLarge),
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(height: LinyuSpacing.sm),
                    Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: colors.border,
                        borderRadius: LinyuRadius.fullRadius,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        LinyuSpacing.base,
                        LinyuSpacing.base,
                        LinyuSpacing.base,
                        LinyuSpacing.sm,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              '酒馆配置',
                              style: TextStyle(
                                color: colors.onSurface,
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(CupertinoIcons.xmark),
                            color: colors.onSurface,
                            onPressed: Get.back,
                          ),
                        ],
                      ),
                    ),
                    Flexible(
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(
                          LinyuSpacing.base,
                          0,
                          LinyuSpacing.base,
                          LinyuSpacing.base,
                        ),
                        children: [
                          _buildPresetSelector(
                            colors: colors,
                            draft: draft,
                            onChanged: (index) {
                              setSheetState(() {
                                draft = draft.copyWith(presetIndex: index);
                              });
                            },
                          ),
                          const SizedBox(height: LinyuSpacing.base),
                          _ConfigTextField(
                            colors: colors,
                            label: '接口地址',
                            hintText: '例如: http://127.0.0.1:8000 或 /v1',
                            controller: _baseUrlController,
                          ),
                          const SizedBox(height: LinyuSpacing.md),
                          _ConfigTextField(
                            colors: colors,
                            label: '模型',
                            hintText: '例如: gpt-4o-mini',
                            controller: _modelController,
                          ),
                          const SizedBox(height: LinyuSpacing.md),
                          _ConfigTextField(
                            colors: colors,
                            label: 'API Key',
                            hintText: '可留空，兼容本地或免鉴权网关',
                            controller: _apiKeyController,
                            obscureText: true,
                          ),
                          const SizedBox(height: LinyuSpacing.base),
                          _buildSlider(
                            colors: colors,
                            label: 'Temperature',
                            value: draft.temperature,
                            min: 0,
                            max: 2,
                            divisions: 20,
                            onChanged: (value) {
                              setSheetState(() {
                                draft = draft.copyWith(temperature: value);
                              });
                            },
                          ),
                          _buildSlider(
                            colors: colors,
                            label: 'Top P',
                            value: draft.topP,
                            min: 0.1,
                            max: 1,
                            divisions: 9,
                            onChanged: (value) {
                              setSheetState(() {
                                draft = draft.copyWith(topP: value);
                              });
                            },
                          ),
                          _buildSlider(
                            colors: colors,
                            label: 'Max Tokens',
                            value: draft.maxTokens.toDouble(),
                            min: 256,
                            max: 4096,
                            divisions: 15,
                            formatter: (value) => value.round().toString(),
                            onChanged: (value) {
                              setSheetState(() {
                                draft =
                                    draft.copyWith(maxTokens: value.round());
                              });
                            },
                          ),
                          const SizedBox(height: LinyuSpacing.base),
                          SizedBox(
                            width: double.infinity,
                            height: 48,
                            child: FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: colors.primary,
                                foregroundColor: colors.onPrimary,
                                shape: const RoundedRectangleBorder(
                                  borderRadius: LinyuRadius.largeRadius,
                                ),
                              ),
                              onPressed: () async {
                                final changedPreset =
                                    draft.presetIndex != _config.presetIndex;
                                setState(() {
                                  _config = draft.copyWith(
                                    baseUrl: _baseUrlController.text.trim(),
                                    apiKey: _apiKeyController.text.trim(),
                                    model: _modelController.text.trim(),
                                  );
                                  if (changedPreset) _resetConversation();
                                });
                                await _saveConfig();
                                if (mounted) Get.back();
                                Get.snackbar('已保存', 'AI酒馆配置已更新');
                              },
                              child: const Text('保存配置'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildPresetSelector({
    required LinyuColors colors,
    required AiTavernConfig draft,
    required ValueChanged<int> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '角色卡',
          style: TextStyle(
            color: colors.onSurface,
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: LinyuSpacing.sm),
        Wrap(
          spacing: LinyuSpacing.sm,
          runSpacing: LinyuSpacing.sm,
          children: List.generate(_presets.length, (index) {
            final selected = draft.presetIndex == index;
            return ChoiceChip(
              selected: selected,
              label: Text(_presets[index].name),
              labelStyle: TextStyle(
                color: selected ? colors.onPrimary : colors.onSurfaceVariant,
                fontSize: 13,
              ),
              selectedColor: colors.primary,
              backgroundColor: colors.surfaceVariant,
              side: BorderSide(
                color: selected ? colors.primary : colors.border,
              ),
              onSelected: (_) => onChanged(index),
            );
          }),
        ),
        const SizedBox(height: LinyuSpacing.sm),
        Text(
          _presets[draft.presetIndex].worldBook,
          style: TextStyle(
            color: colors.textSecondary,
            fontSize: 12,
            height: 1.4,
          ),
        ),
      ],
    );
  }

  Widget _buildSlider({
    required LinyuColors colors,
    required String label,
    required double value,
    required double min,
    required double max,
    required int divisions,
    required ValueChanged<double> onChanged,
    String Function(double value)? formatter,
  }) {
    final text = formatter?.call(value) ?? value.toStringAsFixed(1);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  color: colors.onSurface,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Text(
              text,
              style: TextStyle(
                color: colors.textSecondary,
                fontSize: 12,
              ),
            ),
          ],
        ),
        Slider(
          min: min,
          max: max,
          divisions: divisions,
          value: value.clamp(min, max),
          activeColor: colors.primary,
          inactiveColor: colors.border,
          onChanged: onChanged,
        ),
      ],
    );
  }
}

class _MessageBubble extends StatelessWidget {
  final AiTavernMessage message;
  final LinyuColors colors;

  const _MessageBubble({
    required this.message,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    final isUser = message.isUser;
    return Padding(
      padding: const EdgeInsets.only(bottom: LinyuSpacing.md),
      child: Row(
        mainAxisAlignment:
            isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!isUser) _buildAvatar(),
          if (!isUser) const SizedBox(width: LinyuSpacing.sm),
          Flexible(
            child: Column(
              crossAxisAlignment:
                  isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [
                Text(
                  message.name,
                  style: TextStyle(
                    color: colors.textSecondary,
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: LinyuSpacing.base,
                    vertical: LinyuSpacing.md,
                  ),
                  decoration: BoxDecoration(
                    color: isUser ? colors.primary : colors.surface,
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(LinyuRadius.large),
                      topRight: const Radius.circular(LinyuRadius.large),
                      bottomLeft: Radius.circular(
                        isUser ? LinyuRadius.large : LinyuRadius.small,
                      ),
                      bottomRight: Radius.circular(
                        isUser ? LinyuRadius.small : LinyuRadius.large,
                      ),
                    ),
                    border: isUser ? null : Border.all(color: colors.border),
                  ),
                  child: Text(
                    message.content,
                    style: TextStyle(
                      color: isUser ? colors.onPrimary : colors.onSurface,
                      fontSize: 15,
                      height: 1.45,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (isUser) const SizedBox(width: LinyuSpacing.sm),
          if (isUser) _buildUserAvatar(),
        ],
      ),
    );
  }

  Widget _buildAvatar() {
    return Container(
      width: 34,
      height: 34,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF9B6BFF), Color(0xFFFFA45C)],
        ),
        borderRadius: LinyuRadius.fullRadius,
      ),
      child: const Icon(
        CupertinoIcons.sparkles,
        color: Colors.white,
        size: 17,
      ),
    );
  }

  Widget _buildUserAvatar() {
    return Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        color: colors.surfaceVariant,
        borderRadius: LinyuRadius.fullRadius,
      ),
      child: Icon(
        CupertinoIcons.person_fill,
        color: colors.onSurfaceVariant,
        size: 17,
      ),
    );
  }
}

class _ConfigTextField extends StatelessWidget {
  final LinyuColors colors;
  final String label;
  final String hintText;
  final TextEditingController controller;
  final bool obscureText;

  const _ConfigTextField({
    required this.colors,
    required this.label,
    required this.hintText,
    required this.controller,
    this.obscureText = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: colors.onSurface,
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: LinyuSpacing.sm),
        TextField(
          controller: controller,
          obscureText: obscureText,
          style: TextStyle(color: colors.onSurface, fontSize: 14),
          decoration: InputDecoration(
            hintText: hintText,
            hintStyle: TextStyle(color: colors.textSecondary, fontSize: 13),
            filled: true,
            fillColor: colors.surfaceVariant,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: LinyuSpacing.base,
              vertical: LinyuSpacing.md,
            ),
            border: OutlineInputBorder(
              borderRadius: LinyuRadius.mediumRadius,
              borderSide: BorderSide(color: colors.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: LinyuRadius.mediumRadius,
              borderSide: BorderSide(color: colors.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: LinyuRadius.mediumRadius,
              borderSide: BorderSide(color: colors.primary),
            ),
          ),
        ),
      ],
    );
  }
}
