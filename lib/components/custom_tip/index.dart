import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:linyu_mobile/utils/getx_config/global_theme_config.dart';

class CustomTip extends StatefulWidget {
  final int count;
  final double right;
  final double top;
  final double height;
  final double minWidth;
  final double fontSize;
  final Color? backgroundColor;
  final Color? textColor;

  const CustomTip(this.count,
      {super.key,
      this.right = -10,
      this.top = -5,
      this.height = 16,
      this.minWidth = 16,
      this.fontSize = 10,
      this.backgroundColor,
      this.textColor});

  @override
  State<CustomTip> createState() => _CustomTipState();
}

class _CustomTipState extends State<CustomTip>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;
  GlobalThemeConfig? _theme;

  @override
  void initState() {
    super.initState();
    if (Get.isRegistered<GlobalThemeConfig>()) {
      _theme = Get.find<GlobalThemeConfig>();
    }
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _scale = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(begin: 0.5, end: 1.2)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 60,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.2, end: 1.0)
            .chain(CurveTween(curve: Curves.easeInOut)),
        weight: 40,
      ),
    ]).animate(_controller);
    _controller.forward();
  }

  @override
  void didUpdateWidget(covariant CustomTip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.count != widget.count) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isWechat = _theme?.isWechat ?? false;
    final backgroundColor = widget.backgroundColor ??
        (isWechat ? const Color(0xFFFA5151) : Colors.red);
    final textColor = widget.textColor ?? Colors.white;
    return Positioned(
      right: widget.right,
      top: widget.top,
      child: ScaleTransition(
        scale: _scale,
        child: Container(
          height: widget.height,
          padding: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: BorderRadius.circular(isWechat ? 9 : 10),
          ),
          constraints: BoxConstraints(
            minWidth: widget.minWidth,
          ),
          child: Text(
            widget.count > 99 ? '99+' : widget.count.toString(),
            style: TextStyle(
              color: textColor,
              fontSize: widget.fontSize,
              fontWeight: isWechat ? FontWeight.w500 : FontWeight.normal,
            ),
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
