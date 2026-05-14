import 'package:flutter/material.dart';
import 'package:linyu_mobile/components/custom_material_button/index.dart';
import 'package:linyu_mobile/utils/getx_config/config.dart';

class CustomButton extends StatelessThemeWidget {
  final String text;
  final VoidCallback onTap;
  final String type;
  final double? width;
  final double? height;
  final double? textSize;
  final EdgeInsetsGeometry? padding;
  final double? borderRadius;
  final bool enablePressFeedback;

  const CustomButton(
      {super.key,
      required this.text,
      this.width = 200,
      this.height = 40,
      this.textSize = 16,
      this.type = 'primary',
      this.padding,
      this.borderRadius,
      this.enablePressFeedback = false,
      required this.onTap});

  double get _resolvedBorderRadius => borderRadius ?? theme.chatBubbleRadius;

  bool get _isMinorButton => type == 'minor';

  Color _getColor(String type) {
    switch (type) {
      case 'primary':
        return theme.primaryColor;
      case 'minor':
        return theme.isWechat ? Colors.white : const Color(0xFFEDF2F9);
      default:
        return theme.primaryColor;
    }
  }

  TextStyle _getTextStyle(String type) {
    switch (type) {
      case 'primary':
        return TextStyle(
            color:
                theme.isWechat ? const Color(0xFF1F1F1F) : Colors.white,
            fontSize: textSize,
            fontWeight: theme.isWechat ? FontWeight.w500 : FontWeight.normal);
      case 'minor':
        return TextStyle(
            color: const Color(0xFF1F1F1F),
            fontSize: textSize,
            fontWeight: theme.isWechat ? FontWeight.w500 : FontWeight.normal);
      default:
        return TextStyle(
            color:
                theme.isWechat ? const Color(0xFF1F1F1F) : Colors.white,
            fontSize: textSize,
            fontWeight: theme.isWechat ? FontWeight.w500 : FontWeight.normal);
    }
  }

  BoxDecoration _getBoxDecoration(String type) {
    switch (type) {
      case 'gradient':
        return BoxDecoration(
          gradient: LinearGradient(
            colors: [theme.primaryColor, theme.boldColor],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(_resolvedBorderRadius),
        );
      default:
        return BoxDecoration(
          color: _getColor(type),
          borderRadius: BorderRadius.circular(_resolvedBorderRadius),
          border: _isMinorButton
              ? Border.all(color: theme.dividerColor, width: 1)
              : null,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final shouldEnablePressFeedback = enablePressFeedback || theme.isWechat;
    return CustomMaterialButton(
      onTap: onTap,
      color: type == 'gradient' ? null : _getColor(type),
      borderRadius: _resolvedBorderRadius,
      enablePressFeedback: shouldEnablePressFeedback,
      child: Container(
        width: width,
        height: height,
        padding: padding,
        decoration: _getBoxDecoration(type),
        child: Align(
          alignment: Alignment.center,
          child: Text(
            text,
            style: _getTextStyle(type),
          ),
        ),
      ),
    );
  }
}
