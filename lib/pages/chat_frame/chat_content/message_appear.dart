import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:linyu_mobile/utils/getx_config/global_theme_config.dart';

class MessageAppear extends StatefulWidget {
  final Widget child;
  final bool enabled;
  final Duration duration;
  final Curve curve;

  const MessageAppear({
    super.key,
    required this.child,
    this.enabled = true,
    this.duration = const Duration(milliseconds: 250),
    this.curve = Curves.easeOutCubic,
  });

  @override
  State<MessageAppear> createState() => _MessageAppearState();
}

class _MessageAppearState extends State<MessageAppear>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;
  late final Animation<double> _scale;
  late final Animation<Offset> _slide;
  late final bool _useSlide;

  @override
  void initState() {
    super.initState();

    bool isWechat = false;
    try {
      isWechat = Get.find<GlobalThemeConfig>().isWechat;
    } catch (_) {}
    _useSlide = isWechat;

    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
    );

    _opacity = CurvedAnimation(parent: _controller, curve: widget.curve);
    _scale = Tween<double>(begin: 0.96, end: 1.0)
        .animate(CurvedAnimation(parent: _controller, curve: widget.curve));
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.15),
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
    if (_useSlide) {
      return SlideTransition(
        position: _slide,
        child: FadeTransition(
          opacity: _opacity,
          child: widget.child,
        ),
      );
    }
    return ScaleTransition(
      scale: _scale,
      child: FadeTransition(
        opacity: _opacity,
        child: widget.child,
      ),
    );
  }
}
