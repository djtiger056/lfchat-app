import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:just_audio/just_audio.dart';
import 'package:linyu_mobile/components/custom_flutter_toast/index.dart';
import 'package:linyu_mobile/pages/chat_frame/chat_content/voice_waveform_indicator.dart';
import 'package:linyu_mobile/utils/getx_config/global_theme_config.dart';

class CustomAudio extends StatefulWidget {
  final String audioUrl;
  final int time;
  final String type;
  final VoidCallback? onLoadedMetadata;
  final bool isRight;

  const CustomAudio({
    super.key,
    required this.isRight,
    required this.audioUrl,
    required this.time,
    this.type = '',
    this.onLoadedMetadata,
  });

  @override
  State<CustomAudio> createState() => _CustomAudioWidgetState();
}

class _CustomAudioWidgetState extends State<CustomAudio> {
  final AudioPlayer _audioPlayer = AudioPlayer();
  bool _isPlaying = false;
  final GlobalThemeConfig _globalThemeConfig = Get.find<GlobalThemeConfig>();

  @override
  void initState() {
    super.initState();
    _setupAudioPlayer();
  }

  void _setupAudioPlayer() {
    _audioPlayer.playerStateStream.listen((playerState) async {
      if (playerState.processingState == ProcessingState.completed) {
        setState(() => _isPlaying = false);
        await _audioPlayer.pause();
        _audioPlayer.seek(Duration.zero);
      }
    });

    _audioPlayer.durationStream.listen((duration) {
      widget.onLoadedMetadata?.call();
    });
  }

  @override
  void dispose() {
    _audioPlayer.dispose();
    super.dispose();
  }

  Future<void> _playAudio() async {
    try {
      if (_isPlaying) {
        await _audioPlayer.pause();
        setState(() => _isPlaying = false);
      } else {
        setState(() => _isPlaying = true);
        if (_audioPlayer.duration == null) {
          if (widget.audioUrl.startsWith('http://') ||
              widget.audioUrl.startsWith('https://')) {
            await _audioPlayer
                .setAudioSource(AudioSource.uri(Uri.parse(widget.audioUrl)));
          } else {
            await _audioPlayer.setFilePath(widget.audioUrl);
          }
        }
        await _audioPlayer.play();
      }
    } catch (e) {
      if (kDebugMode) print('Error playing audio: $e');
      CustomFlutterToast.showErrorToast('$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMinor = widget.type == 'minor';
    final radius = Radius.circular(_globalThemeConfig.chatBubbleRadius);
    final bubbleRadius = widget.isRight
        ? BorderRadius.only(
            topLeft: radius,
            bottomLeft: radius,
            bottomRight: radius,
          )
        : BorderRadius.only(
            bottomLeft: radius,
            bottomRight: radius,
            topRight: radius,
          );
    final double bubbleWidth = (_globalThemeConfig.voiceBubbleMinWidth +
            widget.time * _globalThemeConfig.voiceBubbleWidthPerSecond)
        .clamp(
            _globalThemeConfig.voiceBubbleMinWidth,
            _globalThemeConfig.voiceBubbleMaxWidth)
        .toDouble();

    // 计算气泡背景色（玻璃效果）
    final Color bubbleColor;
    if (isMinor) {
      // 接收方：半透明白色背景(75%透明度)
      bubbleColor = _globalThemeConfig.isDarkMode.value
          ? Colors.white.withOpacity(0.12)
          : Colors.white.withOpacity(0.75);
    } else {
      // 发送方：主题色 + 白色半透明叠层混合
      bubbleColor = Color.lerp(
          _globalThemeConfig.chatBubbleSent, Colors.white, 0.15)!;
    }

    final barColor = isMinor
        ? Colors.black
        : _globalThemeConfig.chatBubbleSentTextColor;

    return GestureDetector(
      onTap: _playAudio,
      child: ClipRRect(
        borderRadius: bubbleRadius,
        child: BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: isMinor ? 12.0 : 15.0,
            sigmaY: isMinor ? 12.0 : 15.0,
          ),
          child: Container(
            decoration: BoxDecoration(
              color: bubbleColor,
              borderRadius: bubbleRadius,
            ),
            width: bubbleWidth,
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Row(
              children: [
                // 动态波形指示器：3-5根波形条，与音频时长同步
                // Req 8.5: 播放时交替高度变化动画，停止时恢复静态初始状态
                VoiceWaveformIndicator(
                  isPlaying: _isPlaying,
                  barColor: barColor,
                  barCount: 4,
                  width: 26,
                  height: 16,
                  audioDuration: widget.time,
                ),
                const SizedBox(width: 10),
                Text(
                  '${widget.time}"',
                  style: TextStyle(
                    color: barColor,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
