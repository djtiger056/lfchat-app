import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:linyu_mobile/utils/getx_config/global_theme_config.dart';

class CustomTextField extends StatefulWidget {
  final String? labelText;
  final TextEditingController controller;
  final FocusNode? focusNode;
  final bool obscureText;
  final String hintText;
  final Widget? suffixIcon;
  final Widget? suffix;
  final double vertical;
  final ValueChanged<String>? onChanged;
  final int? inputLimit;
  final bool readOnly;
  final int? maxLines;
  final int? minLines;
  final Color? labelTextColor;
  final Color? hintTextColor;
  final IconData? iconData;
  final VoidCallback? onTap;
  final Color? fillColor;
  final bool? showCursor;
  final Color? borderColor;
  final double borderWidth;
  final double borderRadius;

  const CustomTextField({
    super.key,
    this.labelText,
    required this.controller,
    this.focusNode,
    this.hintText = '请输入内容',
    this.obscureText = false,
    this.suffix,
    this.onChanged,
    this.suffixIcon,
    this.inputLimit,
    this.labelTextColor = const Color(0xFF1F1F1F),
    this.readOnly = false,
    this.maxLines = 1,
    this.minLines,
    this.vertical = 12.0,
    this.hintTextColor = Colors.grey,
    this.iconData,
    this.onTap,
    this.fillColor,
    this.showCursor,
    this.borderColor,
    this.borderWidth = 1,
    this.borderRadius = 10.0,
  });

  @override
  State<CustomTextField> createState() => _CustomTextFieldState();
}

class _CustomTextFieldState extends State<CustomTextField>
    with SingleTickerProviderStateMixin {
  late final FocusNode _focusNode;
  late final AnimationController _animationController;
  late final Animation<double> _glowAnimation;
  bool _isFocused = false;

  GlobalThemeConfig get theme => GetInstance().find<GlobalThemeConfig>();

  @override
  void initState() {
    super.initState();
    _focusNode = widget.focusNode ?? FocusNode();
    _focusNode.addListener(_onFocusChanged);

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );

    _glowAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    );
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onFocusChanged);
    if (widget.focusNode == null) {
      _focusNode.dispose();
    }
    _animationController.dispose();
    super.dispose();
  }

  void _onFocusChanged() {
    final focused = _focusNode.hasFocus;
    if (focused != _isFocused) {
      setState(() {
        _isFocused = focused;
      });
      if (focused) {
        _animationController.forward();
      } else {
        _animationController.reverse();
      }
    }
  }

  double get _resolvedBorderRadius =>
      theme.isWechat && widget.borderRadius == 10.0
          ? 6.0
          : widget.borderRadius;

  Color get _resolvedFillColor =>
      widget.fillColor ??
      (theme.isWechat ? const Color(0xFFFFFFFF) : const Color(0xFFEDF2F9));

  Color get _resolvedBorderColor =>
      widget.borderColor ??
      (theme.isWechat ? theme.dividerColor : Colors.transparent);

  bool get _showWechatBorder => theme.isWechat || widget.borderColor != null;

  @override
  Widget build(BuildContext context) {
    final textColor = theme.isWechat ? const Color(0xFF1F1F1F) : null;
    final resolvedHintColor = theme.isWechat
        ? const Color(0xFF999999)
        : (widget.hintTextColor ?? Colors.grey);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.labelText != null)
          Text(
            widget.labelText ?? '',
            style:
                TextStyle(color: widget.labelTextColor, fontSize: 14.0),
          ),
        if (widget.labelText != null) const SizedBox(height: 5.0),
        AnimatedBuilder(
          animation: _glowAnimation,
          builder: (context, child) {
            final glowValue = _glowAnimation.value;
            final primaryColor = theme.primaryColor;

            // Glow border parameters: spread 1-3, blur 6-10
            final spreadRadius = lerpDouble(0, 2, glowValue)!;
            final blurRadius = lerpDouble(0, 8, glowValue)!;

            return Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(_resolvedBorderRadius),
                boxShadow: glowValue > 0
                    ? [
                        BoxShadow(
                          color: primaryColor.withOpacity(0.4 * glowValue),
                          spreadRadius: spreadRadius,
                          blurRadius: blurRadius,
                        ),
                      ]
                    : null,
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(_resolvedBorderRadius),
                child: BackdropFilter(
                  filter: ImageFilter.blur(
                    sigmaX: 6.0 * glowValue,
                    sigmaY: 6.0 * glowValue,
                  ),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8.0),
                    decoration: BoxDecoration(
                      color: glowValue > 0
                          ? _resolvedFillColor
                              .withOpacity(1.0 - (0.3 * glowValue))
                          : _resolvedFillColor,
                      borderRadius:
                          BorderRadius.circular(_resolvedBorderRadius),
                      border: Border.all(
                        color: glowValue > 0
                            ? Color.lerp(
                                _showWechatBorder
                                    ? _resolvedBorderColor
                                    : Colors.transparent,
                                primaryColor.withOpacity(0.8),
                                glowValue,
                              )!
                            : (_showWechatBorder
                                ? _resolvedBorderColor
                                : Colors.transparent),
                        width: lerpDouble(
                            widget.borderWidth, 1.5, glowValue)!,
                      ),
                    ),
                    child: child,
                  ),
                ),
              ),
            );
          },
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisAlignment: MainAxisAlignment.start,
            children: [
              if (widget.iconData != null)
                Row(
                  children: [
                    Icon(widget.iconData,
                        size: 16.0, color: widget.hintTextColor),
                    const SizedBox(width: 5.0),
                  ],
                ),
              Expanded(
                child: TextField(
                  autofocus: false,
                  controller: widget.controller,
                  focusNode: _focusNode,
                  obscureText: widget.obscureText,
                  onChanged: widget.onChanged,
                  readOnly: widget.readOnly,
                  maxLines: widget.maxLines,
                  minLines: widget.minLines,
                  showCursor: widget.showCursor ?? true,
                  onTap: widget.onTap,
                  cursorColor: theme.primaryColor,
                  style: TextStyle(color: textColor, fontSize: 14),
                  inputFormatters: widget.inputLimit != null
                      ? <TextInputFormatter>[
                          LengthLimitingTextInputFormatter(widget.inputLimit)
                        ]
                      : null,
                  decoration: InputDecoration(
                    hintText: widget.hintText,
                    suffixIcon: widget.suffixIcon,
                    suffix: widget.suffix,
                    hintStyle: TextStyle(
                        color: resolvedHintColor, fontSize: 14.0),
                    filled: true,
                    fillColor: Colors.transparent,
                    isDense: true,
                    border: OutlineInputBorder(
                      borderRadius:
                          BorderRadius.circular(_resolvedBorderRadius),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding:
                        EdgeInsets.symmetric(vertical: widget.vertical),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
