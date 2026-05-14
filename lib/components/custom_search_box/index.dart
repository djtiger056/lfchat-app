import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:linyu_mobile/utils/getx_config/config.dart';

class CustomSearchBox extends StatelessThemeWidget {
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
  });

  double get _resolvedBorderRadius =>
      theme.isWechat && borderRadius == 10.0 ? 6.0 : borderRadius;

  @override
  Widget build(BuildContext context) {
    final isWechat = theme.isWechat;
    final iconColor = isWechat ? const Color(0xFF999999) : theme.primaryColor;
    final focused = focusNode?.hasFocus ?? false;
    final borderColor = focused && enableFocusAnimation
        ? (theme.isWechat
            ? theme.primaryColor.withOpacity(0.35)
            : theme.primaryColor)
        : theme.dividerColor;
    return AnimatedContainer(
      duration: theme.motionDurationFast,
      curve: theme.motionCurveStandard,
      margin: margin,
      alignment: isCentered ? Alignment.center : Alignment.centerLeft,
      height: height,
      padding: const EdgeInsets.symmetric(horizontal: 10.0),
      decoration: BoxDecoration(
        color: backgroundColor ?? theme.searchBarColor,
        borderRadius: BorderRadius.circular(_resolvedBorderRadius),
        border: showBorder ? Border.all(color: borderColor, width: 1) : null,
        boxShadow: focused && enableFocusAnimation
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
        mainAxisAlignment:
            isCentered ? MainAxisAlignment.center : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          prefix ??
              Icon(
                  isWechat
                      ? CupertinoIcons.search
                      : const IconData(0xe669, fontFamily: 'IconFont'),
                  size: 20,
                  color: iconColor),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              focusNode: focusNode,
              controller: textEditingController,
              onChanged: onChanged,
              textAlign: isCentered ? TextAlign.center : TextAlign.start,
              style: TextStyle(
                  color: const Color(0xFF1F1F1F),
                  fontSize: theme.titleFontSize),
              cursorColor: theme.primaryColor,
              decoration: InputDecoration(
                contentPadding: const EdgeInsets.all(0),
                hintText: hintText,
                hintStyle: TextStyle(
                    color: isWechat ? const Color(0xFF999999) : iconColor,
                    fontSize: theme.titleFontSize,
                    fontWeight: isWechat ? FontWeight.w400 : FontWeight.w700),
                border: const OutlineInputBorder(
                  borderSide: BorderSide(color: Colors.transparent, width: 1),
                ),
                enabledBorder: const OutlineInputBorder(
                  borderSide: BorderSide(color: Colors.transparent, width: 1),
                ),
                focusedBorder: const OutlineInputBorder(
                  borderSide: BorderSide(color: Colors.transparent, width: 1),
                ),
                isDense: true,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
