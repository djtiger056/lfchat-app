import 'package:flutter/material.dart';
import 'package:linyu_mobile/components/custom_material_button/index.dart';
import 'package:linyu_mobile/utils/getx_config/config.dart';

class CustomIconButton extends StatelessThemeWidget {
  final double width;
  final double height;
  final Color? color;
  final IconData icon;
  final double iconSize;
  final Color? iconColor;
  final double? radius;
  final Function() onTap;
  final String? text;
  final bool enablePressFeedback;

  const CustomIconButton({
    super.key,
    this.width = 40,
    this.height = 40,
    this.iconSize = 36,
    this.color,
    required this.onTap,
    this.iconColor,
    required this.icon,
    this.text,
    this.radius,
    this.enablePressFeedback = false,
  });

  double get _resolvedRadius => radius ?? (theme.isWechat ? 6 : width / 2);

  Color get _resolvedColor =>
      color ?? (theme.isWechat ? Colors.white : const Color(0xFFE3ECFF));

  Color get _resolvedIconColor =>
      iconColor ?? (theme.isWechat ? const Color(0xFF1F1F1F) : Colors.black38);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        CustomMaterialButton(
          color: _resolvedColor,
          borderRadius: _resolvedRadius,
          onTap: onTap,
          enablePressFeedback: enablePressFeedback || theme.isWechat,
          child: Container(
            width: width,
            height: height,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(_resolvedRadius),
              border: theme.isWechat && _resolvedColor == Colors.white
                  ? Border.all(color: theme.dividerColor, width: 1)
                  : null,
            ),
            child: Icon(
              icon,
              size: iconSize,
              color: _resolvedIconColor,
            ),
          ),
        ),
        if (text != null) ...[
          const SizedBox(height: 4),
          SizedBox(
            width: width + 10,
            child: Center(
              child: Text(
                text!,
                style: TextStyle(
                  fontSize: 12,
                  color: theme.isWechat
                      ? const Color(0xFF1F1F1F)
                      : const Color(0xFF333333),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
