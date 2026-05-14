import 'package:flutter/material.dart';
import 'package:linyu_mobile/utils/getx_config/config.dart';

class CustomBadge extends StatelessThemeWidget {
  final String text;
  final String type;
  final EdgeInsetsGeometry? padding;
  final double? borderRadius;

  const CustomBadge({
    super.key,
    required this.text,
    this.type = 'primary',
    this.padding,
    this.borderRadius,
  });

  Color _getColor(String type) {
    switch (type) {
      case 'primary':
        return theme.primaryColor;
      case 'gold':
        return const Color(0xFFF3B659);
      default:
        return theme.primaryColor;
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = _getColor(type);
    final resolvedRadius = borderRadius ?? (theme.isWechat ? 2.0 : 4.0);
    return Container(
      padding:
          padding ?? EdgeInsets.symmetric(horizontal: theme.isWechat ? 4 : 2, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(theme.isWechat ? 0.08 : 0.1),
        borderRadius: BorderRadius.all(Radius.circular(resolvedRadius)),
        border: Border.all(color: color, width: 1),
      ),
      child: Center(
        child: Text(
          text,
          style: TextStyle(
            fontSize: 10,
            color: color,
            height: 1.1,
            fontWeight: theme.isWechat ? FontWeight.w500 : FontWeight.normal,
          ),
        ),
      ),
    );
  }
}
