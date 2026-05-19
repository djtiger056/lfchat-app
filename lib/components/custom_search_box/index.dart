import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:get/get.dart';
import 'package:linyu_mobile/utils/getx_config/global_theme_config.dart';

class CustomSearchBox extends StatefulWidget {
  final bool isCentered;
  final Color? backgroundColor;
  final double borderRadius;
  final ValueChanged<String> onChanged;
  final double? height;
  final String? hintText;
  final Widget? prefix;
  final TextEditingController? textEditingController;
  final FocusNode? focusNode;
  final bool showBorder;
  final EdgeInsetsGeometry? margin;
  final bool enableFocusAnimation;

  /// 焦点时宽度展开比例（0.0-1.0），1.0 表示完整宽度
  /// 未聚焦时使用 [unfocusedWidthFraction] 比例
  final double focusedWidthFraction;

  /// 未聚焦时宽度比例（0.0-1.0），相对于父容器宽度
  final double unfocusedWidthFraction;

  /// 是否启用液态玻璃背景效果
  final bool enableGlassEffect;

  const CustomSearchBox({
    super.key,
    this.isCentered = false,
    this.backgroundColor,
    this.borderRadius = 10.0,
    required this.onChanged,
    this.height = 40,
    this.hintText = "搜索",
    this.prefix,
    this.textEditingController,
    this.focusNode,
    this.showBorder = false,
    this.margin,
    this.enableFocusAnimation = true,
    this.focusedWidthFraction = 1.0,
    this.unfocusedWidthFraction = 0.92,
    this.enableGlassEffect = true,
  });

  @override
  State<CustomSearchBox> createState() => _CustomSearchBoxState();
}

class _CustomSearchBoxState extends State<CustomSearchBox>
    with SingleTickerProviderStateMixin {
  late final FocusNode _focusNode;
  late final AnimationController _expandController;
  late final Animation<double> _expandAnimation;
  bool _isFocused = false;

  GlobalThemeConfig get theme => GetInstance().find<GlobalThemeConfig>();

  @override
  void initState() {
    super.initState();
    _focusNode = widget.focusNode ?? FocusNode();
    _focusNode.addListener(_onFocusChanged);

    // Width expand animation: 200-300ms (using 250ms as middle ground)
    _expandController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 250),
    );

    _expandAnimation = Tween<double>(
      begin: widget.unfocusedWidthFraction,
      end: widget.focusedWidthFraction,
    ).animate(
      CurvedAnimation(
        parent: _expandController,
        curve: Curves.easeInOut,
      ),
    );

    // If already focused on init, set animation to end state
    if (_focusNode.hasFocus) {
      _isFocused = true;
      _expandController.value = 1.0;
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onFocusChanged);
    if (widget.focusNode == null) {
      _focusNode.dispose();
    }
    _expandController.dispose();
    super.dispose();
  }

  void _onFocusChanged() {
    final focused = _focusNode.hasFocus;
    if (focused != _isFocused) {
      setState(() {
        _isFocused = focused;
      });
      if (widget.enableFocusAnimation) {
        if (focused) {
          _expandController.forward();
        } else {
          _expandController.reverse();
        }
      }
    }
  }

  double get _resolvedBorderRadius =>
      theme.isWechat && widget.borderRadius == 10.0
          ? 6.0
          : widget.borderRadius;

  @override
  Widget build(BuildContext context) {
    final isWechat = theme.isWechat;
    final iconColor = isWechat ? const Color(0xFF999999) : theme.primaryColor;
    final borderColor = _isFocused && widget.enableFocusAnimation
        ? (isWechat
            ? theme.primaryColor.withOpacity(0.35)
            : theme.primaryColor)
        : theme.dividerColor;

    return AnimatedBuilder(
      animation: _expandAnimation,
      builder: (context, child) {
        return FractionallySizedBox(
          widthFactor: widget.enableFocusAnimation
              ? _expandAnimation.value
              : 1.0,
          child: child,
        );
      },
      child: _buildSearchBoxContent(
        isWechat: isWechat,
        iconColor: iconColor,
        borderColor: borderColor,
      ),
    );
  }

  Widget _buildSearchBoxContent({
    required bool isWechat,
    required Color iconColor,
    required Color borderColor,
  }) {
    final resolvedRadius = _resolvedBorderRadius;
    final bgColor = widget.backgroundColor ?? theme.searchBarColor;

    // Glass effect parameters
    final glowValue = _isFocused && widget.enableGlassEffect ? 1.0 : 0.0;
    final blurSigma = 8.0 * glowValue;
    final glassOpacity = 0.7; // Semi-transparent (0.6-0.85 range)

    Widget content = Container(
      alignment: widget.isCentered ? Alignment.center : Alignment.centerLeft,
      height: widget.height,
      padding: const EdgeInsets.symmetric(horizontal: 10.0),
      decoration: BoxDecoration(
        color: _isFocused && widget.enableGlassEffect
            ? bgColor.withOpacity(glassOpacity)
            : bgColor,
        borderRadius: BorderRadius.circular(resolvedRadius),
        border: widget.showBorder
            ? Border.all(color: borderColor, width: 1)
            : null,
        boxShadow: _isFocused && widget.enableFocusAnimation
            ? [
                BoxShadow(
                  color: theme.primaryColor.withOpacity(0.08),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                )
              ]
            : null,
      ),
      child: Row(
        mainAxisAlignment: widget.isCentered
            ? MainAxisAlignment.center
            : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          widget.prefix ??
              Icon(
                  isWechat
                      ? CupertinoIcons.search
                      : const IconData(0xe669, fontFamily: 'IconFont'),
                  size: 20,
                  color: iconColor),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              focusNode: _focusNode,
              controller: widget.textEditingController,
              onChanged: widget.onChanged,
              textAlign:
                  widget.isCentered ? TextAlign.center : TextAlign.start,
              style: TextStyle(
                  color: const Color(0xFF1F1F1F),
                  fontSize: theme.titleFontSize),
              cursorColor: theme.primaryColor,
              decoration: InputDecoration(
                contentPadding: const EdgeInsets.all(0),
                hintText: widget.hintText,
                hintStyle: TextStyle(
                    color: isWechat ? const Color(0xFF999999) : iconColor,
                    fontSize: theme.titleFontSize,
                    fontWeight: isWechat ? FontWeight.w400 : FontWeight.w700),
                border: const OutlineInputBorder(
                  borderSide:
                      BorderSide(color: Colors.transparent, width: 1),
                ),
                enabledBorder: const OutlineInputBorder(
                  borderSide:
                      BorderSide(color: Colors.transparent, width: 1),
                ),
                focusedBorder: const OutlineInputBorder(
                  borderSide:
                      BorderSide(color: Colors.transparent, width: 1),
                ),
                isDense: true,
              ),
            ),
          ),
        ],
      ),
    );

    // Apply glass effect (BackdropFilter) when focused
    if (widget.enableGlassEffect) {
      content = AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeInOut,
        margin: widget.margin,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(resolvedRadius),
          child: BackdropFilter(
            filter: ImageFilter.blur(
              sigmaX: _isFocused ? 8.0 : 0.0,
              sigmaY: _isFocused ? 8.0 : 0.0,
            ),
            child: content,
          ),
        ),
      );
    } else {
      content = AnimatedContainer(
        duration: theme.motionDurationFast,
        curve: theme.motionCurveStandard,
        margin: widget.margin,
        child: content,
      );
    }

    return content;
  }
}
