import 'dart:async';
import 'dart:convert';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:linyu_mobile/components/custom_audio/index.dart';
import 'package:linyu_mobile/utils/getx_config/global_theme_config.dart';
import 'package:linyu_mobile/utils/media_local_cache_service.dart';

class VoiceMessage extends StatefulWidget {
  final dynamic value;
  final bool isRight;

  const VoiceMessage({
    super.key,
    required this.value,
    this.isRight = false,
  });

  @override
  State<VoiceMessage> createState() => _ChatContentVoiceState();
}

class _ChatContentVoiceState extends State<VoiceMessage> {
  final _mediaCacheService = MediaLocalCacheService();
  Future<String>? _voiceFuture;
  String audioUrl = '';
  int audioTime = 0;
  String text = '';
  bool loading = true;
  final GlobalThemeConfig _theme = GetInstance().find<GlobalThemeConfig>();

  @override
  void initState() {
    super.initState();
    _parseValue();
    _voiceFuture = onGetVoice();
  }

  void _parseValue() {
    final content = jsonDecode(widget.value['msgContent']['content']);
    if (content != null)
      setState(() {
        audioTime = content['time'] ?? 0;
        text = content['text'] ?? '';
        loading = false;
      });
    else
      setState(() => loading = true);
  }

  Future<String> onGetVoice() async {
    try {
      final msgId = _mediaCacheService.resolveMediaMsgId(widget.value);
      if (msgId.isEmpty) return '';

      final mediaUrl = await _mediaCacheService.getMediaUrlByMsgId(msgId);
      if (mediaUrl.isEmpty) return '';

      final localPath =
          await _mediaCacheService.cacheMediaFileByMsgId(msgId, mediaUrl: mediaUrl);
      if (localPath.isNotEmpty) return localPath;
      return mediaUrl;
    } catch (e) {
      if (kDebugMode) print('Error fetching voice: $e');
    }
    return '';
  }

  @override
  void didUpdateWidget(covariant oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) {
      _parseValue();
      _voiceFuture = onGetVoice();
    }
  }

  @override
  Widget build(BuildContext context) {
    final alignment =
        widget.isRight ? CrossAxisAlignment.end : CrossAxisAlignment.start;
    final radius = BorderRadius.circular(_theme.chatBubbleRadius);
    final bubbleRadius = widget.isRight
        ? BorderRadius.only(
            topLeft: Radius.circular(_theme.chatBubbleRadius),
            bottomLeft: Radius.circular(_theme.chatBubbleRadius),
            bottomRight: Radius.circular(_theme.chatBubbleRadius),
          )
        : BorderRadius.only(
            bottomLeft: Radius.circular(_theme.chatBubbleRadius),
            bottomRight: Radius.circular(_theme.chatBubbleRadius),
            topRight: Radius.circular(_theme.chatBubbleRadius),
          );

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: alignment,
        children: [
          if (audioTime > 0)
            FutureBuilder<String>(
              future: _voiceFuture,
              builder: (context, snapshot) =>
                  (snapshot.data ?? '').isNotEmpty
                  ? CustomAudio(
                      isRight: widget.isRight,
                      audioUrl: snapshot.data ?? '',
                      time: audioTime,
                      type: widget.isRight ? '' : 'minor',
                      onLoadedMetadata: () {},
                    )
                  : ClipRRect(
                      borderRadius: bubbleRadius,
                      child: BackdropFilter(
                        filter: ImageFilter.blur(
                          sigmaX: widget.isRight ? 15.0 : 12.0,
                          sigmaY: widget.isRight ? 15.0 : 12.0,
                        ),
                        child: Container(
                          width: 120,
                          height: 32,
                          decoration: BoxDecoration(
                            borderRadius: bubbleRadius,
                            color: widget.isRight
                                ? Color.lerp(_theme.chatBubbleSent, Colors.white, 0.15)
                                : (_theme.isDarkMode.value
                                    ? Colors.white.withOpacity(0.12)
                                    : Colors.white.withOpacity(0.75)),
                          ),
                          alignment: Alignment.center,
                          child: SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              color: _theme.isWechat
                                  ? const Color(0xFF888888)
                                  : const Color(0xffffffff),
                              strokeWidth: 2,
                            ),
                          ),
                        ),
                      ),
                    ),
            ),
          if (loading && text.isEmpty)
            const Text(
              "加载中...",
              style: TextStyle(color: Colors.grey),
            ),
          if (text.isNotEmpty)
            ClipRRect(
              borderRadius: bubbleRadius,
              child: BackdropFilter(
                filter: ImageFilter.blur(
                  sigmaX: widget.isRight ? 15.0 : 12.0,
                  sigmaY: widget.isRight ? 15.0 : 12.0,
                ),
                child: Container(
                  margin: const EdgeInsets.only(top: 0.5),
                  decoration: BoxDecoration(
                    color: widget.isRight
                        ? Color.lerp(_theme.chatBubbleSent, Colors.white, 0.15)
                        : (_theme.isDarkMode.value
                            ? Colors.white.withOpacity(0.12)
                            : Colors.white.withOpacity(0.75)),
                    borderRadius: bubbleRadius,
                  ),
                  padding: const EdgeInsets.all(8),
                  constraints: const BoxConstraints(maxWidth: 240),
                  child: Text(
                    text,
                    style: TextStyle(
                      color: widget.isRight ? _theme.chatBubbleSentTextColor : null,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
