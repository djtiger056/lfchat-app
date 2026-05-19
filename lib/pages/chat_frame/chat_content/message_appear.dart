import 'dart:math' as math;

import 'package:flutter/material.dart';

/// 新消息入场动画组件
///
/// 实现从底部滑入的入场动画，使用弹性阻尼曲线（overshoot后回弹至最终位置）。
/// 动画时长 300-400ms，符合 Requirement 8.2 规范。
///
/// 动画效果：
/// - 底部滑入（offset 从 0.2 到 0）
/// - 淡入（opacity 从 0 到 1）
/// - 弹性阻尼曲线（轻微过冲后回弹）
class MessageAppear extends StatefulWidget {
  final Widget child;
  final bool enabled;
  final Duration duration;
  final Curve curve;

  const MessageAppear({
    super.key,
    required this.child,
    this.enabled = true,
    this.duration = const Duration(milliseconds: 350),
    this.curve = const _DampedSpringCurve(),
  });

  @override
  State<MessageAppear> createState() => _MessageAppearState();
}

class _MessageAppearState extends State<MessageAppear>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;
  late final Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
    );

    // 淡入动画 - 使用较快的曲线让内容尽早可见
    _opacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.6, curve: Curves.easeOut),
      ),
    );

    // 底部滑入动画 - 使用弹性阻尼曲线（Req 8.2）
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: widget.curve));

    if (!widget.enabled) {
      _controller.value = 1.0;
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _controller.forward();
        }
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SlideTransition(
      position: _slide,
      child: FadeTransition(
        opacity: _opacity,
        child: widget.child,
      ),
    );
  }
}

/// 弹性阻尼曲线
///
/// 模拟弹性阻尼效果：快速到达目标位置后产生轻微过冲（overshoot），
/// 然后回弹并稳定在最终位置。
/// 使用阻尼振荡公式：1 - e^(-βt) * cos(ωt)
///
/// Requirement 8.2: 动画曲线使用弹性阻尼效果（overshoot后回弹至最终位置）
class _DampedSpringCurve extends Curve {
  const _DampedSpringCurve();

  // 阻尼系数 - 控制振荡衰减速度
  static const double _damping = 6.0;

  // 角频率 - 控制振荡频率（较低频率产生柔和的单次过冲）
  static const double _frequency = 2.5 * math.pi;

  @override
  double transformInternal(double t) {
    // 阻尼振荡公式: 1 - e^(-damping * t) * cos(frequency * t)
    // 产生轻微过冲后回弹的弹性阻尼效果
    return 1.0 - math.exp(-_damping * t) * math.cos(_frequency * t);
  }
}

