import 'package:flutter/material.dart';

/// 语音消息动态波形指示器
/// 3-5 根波形条，与音频时长同步
/// 播放时交替高度变化动画，停止时恢复静态初始状态
class VoiceWaveformIndicator extends StatefulWidget {
  /// 是否正在播放
  final bool isPlaying;

  /// 波形条颜色
  final Color barColor;

  /// 波形条数量（3-5）
  final int barCount;

  /// 组件宽度
  final double width;

  /// 组件高度
  final double height;

  /// 音频总时长（秒），用于同步动画节奏
  final int audioDuration;

  const VoiceWaveformIndicator({
    super.key,
    this.isPlaying = false,
    this.barColor = Colors.black,
    this.barCount = 4,
    this.width = 28,
    this.height = 18,
    this.audioDuration = 5,
  }) : assert(barCount >= 3 && barCount <= 5);

  @override
  State<VoiceWaveformIndicator> createState() =>
      _VoiceWaveformIndicatorState();
}

class _VoiceWaveformIndicatorState extends State<VoiceWaveformIndicator>
    with TickerProviderStateMixin {
  late List<AnimationController> _controllers;
  late List<Animation<double>> _animations;

  // 每根波形条的基础高度比例（静态状态）
  static const List<double> _baseHeights = [0.3, 0.6, 1.0, 0.7, 0.4];

  // 每根波形条的动画振幅
  static const List<double> _amplitudes = [0.5, 0.7, 0.4, 0.8, 0.6];

  @override
  void initState() {
    super.initState();
    _initAnimations();
    if (widget.isPlaying) {
      _startAnimations();
    }
  }

  void _initAnimations() {
    // 根据音频时长调整动画速度，使波形节奏与音频同步
    final baseDuration = _calculateBaseDuration();

    _controllers = List.generate(widget.barCount, (index) {
      // 每根条的动画时长略有不同，产生交替效果
      final duration = Duration(
        milliseconds: baseDuration + (index * 80),
      );
      return AnimationController(
        duration: duration,
        vsync: this,
      );
    });

    _animations = List.generate(widget.barCount, (index) {
      return Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(
          parent: _controllers[index],
          curve: Curves.easeInOut,
        ),
      );
    });
  }

  int _calculateBaseDuration() {
    // 短音频（<5s）波形快速跳动，长音频（>10s）波形缓慢
    if (widget.audioDuration <= 3) return 400;
    if (widget.audioDuration <= 8) return 500;
    return 600;
  }

  void _startAnimations() {
    for (int i = 0; i < _controllers.length; i++) {
      // 交错启动，产生波浪效果
      Future.delayed(Duration(milliseconds: i * 100), () {
        if (mounted && widget.isPlaying) {
          _controllers[i].repeat(reverse: true);
        }
      });
    }
  }

  void _stopAnimations() {
    for (final controller in _controllers) {
      controller.stop();
      controller.animateTo(0.0, duration: const Duration(milliseconds: 200));
    }
  }

  @override
  void didUpdateWidget(covariant VoiceWaveformIndicator oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isPlaying != oldWidget.isPlaying) {
      if (widget.isPlaying) {
        _startAnimations();
      } else {
        _stopAnimations();
      }
    }
  }

  @override
  void dispose() {
    for (final controller in _controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: List.generate(widget.barCount, (index) {
          return AnimatedBuilder(
            animation: _animations[index],
            builder: (context, child) {
              final baseHeight = _baseHeights[index] * widget.height;
              final amplitude = _amplitudes[index] * widget.height * 0.4;
              final animatedHeight =
                  baseHeight + (amplitude * _animations[index].value);

              return Container(
                width: 3,
                height: animatedHeight.clamp(3.0, widget.height),
                decoration: BoxDecoration(
                  color: widget.barColor,
                  borderRadius: BorderRadius.circular(1.5),
                ),
              );
            },
          );
        }),
      ),
    );
  }
}
