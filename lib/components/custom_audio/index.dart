import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:just_audio/just_audio.dart';
import 'package:linyu_mobile/components/custom_flutter_toast/index.dart';
import 'package:linyu_mobile/components/custom_sound_icon/index.dart';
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
  final AudioPlayer _audioPlayer = new AudioPlayer();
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
        // await _audioPlayer.setUrl(widget.audioUrl);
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
    final double bubbleWidth = (_globalThemeConfig.voiceBubbleMinWidth +
            widget.time * _globalThemeConfig.voiceBubbleWidthPerSecond)
        .clamp(
            _globalThemeConfig.voiceBubbleMinWidth,
            _globalThemeConfig.voiceBubbleMaxWidth)
        .toDouble();
    return GestureDetector(
      onTap: _playAudio,
      child: Container(
        decoration: BoxDecoration(
          color: isMinor ? Colors.white : _globalThemeConfig.chatBubbleSent,
          borderRadius: widget.isRight
              ? BorderRadius.only(
                  topLeft: radius,
                  bottomLeft: radius,
                  bottomRight: radius,
                )
              : BorderRadius.only(
                  bottomLeft: radius,
                  bottomRight: radius,
                  topRight: radius,
                ),
        ),
        width: bubbleWidth,
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        child: Row(
          children: [
            CustomSoundIcon(
              isStart: _isPlaying,
              barColor: isMinor
                  ? Colors.black
                  : _globalThemeConfig.chatBubbleSentTextColor,
            ),
            const SizedBox(width: 10),
            Text(
              '${widget.time}"',
              style: TextStyle(
                color: isMinor
                    ? Colors.black
                    : _globalThemeConfig.chatBubbleSentTextColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
