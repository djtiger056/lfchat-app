import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:linyu_mobile/utils/getx_config/config.dart';

class CustomTextField extends StatelessThemeWidget {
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

  double get _resolvedBorderRadius =>
      theme.isWechat && borderRadius == 10.0 ? 6.0 : borderRadius;

  Color get _resolvedFillColor =>
      fillColor ??
      (theme.isWechat ? const Color(0xFFFFFFFF) : const Color(0xFFEDF2F9));

  Color get _resolvedBorderColor =>
      borderColor ?? (theme.isWechat ? theme.dividerColor : Colors.transparent);

  bool get _showWechatBorder => theme.isWechat || borderColor != null;

  @override
  Widget build(BuildContext context) {
    final textColor = theme.isWechat ? const Color(0xFF1F1F1F) : null;
    final resolvedHintColor =
        theme.isWechat ? const Color(0xFF999999) : (hintTextColor ?? Colors.grey);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (labelText != null)
          Text(
            labelText ?? '',
            style: TextStyle(color: labelTextColor, fontSize: 14.0),
          ),
        if (labelText != null) const SizedBox(height: 5.0),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8.0),
          decoration: BoxDecoration(
            color: _resolvedFillColor,
            borderRadius: BorderRadius.circular(_resolvedBorderRadius),
            border: _showWechatBorder
                ? Border.all(color: _resolvedBorderColor, width: borderWidth)
                : null,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisAlignment: MainAxisAlignment.start,
            children: [
              if (iconData != null)
                Row(
                  children: [
                    Icon(iconData, size: 16.0, color: hintTextColor),
                    const SizedBox(width: 5.0),
                  ],
                ),
              Expanded(
                child: TextField(
                  autofocus: false,
                  controller: controller,
                  focusNode: focusNode,
                  obscureText: obscureText,
                  onChanged: onChanged,
                  readOnly: readOnly,
                  maxLines: maxLines,
                  minLines: minLines,
                  showCursor: showCursor ?? true,
                  onTap: onTap,
                  cursorColor: theme.primaryColor,
                  style: TextStyle(color: textColor, fontSize: 14),
                  // 使用maxLines参数
                  inputFormatters: inputLimit != null
                      ? <TextInputFormatter>[
                          LengthLimitingTextInputFormatter(inputLimit)
                        ]
                      : null,
                  decoration: InputDecoration(
                    hintText: hintText,
                    suffixIcon: suffixIcon,
                    suffix: suffix,
                    hintStyle:
                        TextStyle(color: resolvedHintColor, fontSize: 14.0),
                    filled: true,
                    fillColor: _resolvedFillColor,
                    isDense: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(_resolvedBorderRadius),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: EdgeInsets.symmetric(vertical: vertical),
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
