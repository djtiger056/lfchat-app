import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:linyu_mobile/utils/getx_config/global_theme_config.dart';

class CustomMaterialButton extends StatelessWidget {
  final Widget child;
  final VoidCallback onTap;
  final double? borderRadius;
  final Color? color;
  final GestureLongPressCallback? onLongPress;
  final GestureTapCallback? onDoubleTap;
  final bool enablePressFeedback;

  const CustomMaterialButton(
      {required this.child,
      required this.onTap,
      this.color,
      this.onLongPress,
      this.borderRadius,
      this.onDoubleTap,
      this.enablePressFeedback = false,
      super.key});

  @override
  Widget build(BuildContext context) {
    final theme =
        Get.isRegistered<GlobalThemeConfig>() ? Get.find<GlobalThemeConfig>() : null;
    final resolvedBorderRadius = borderRadius ?? (theme?.chatBubbleRadius ?? 10);
    final resolvedPressFeedback = enablePressFeedback || (theme?.isWechat ?? false);
    return Material(
      borderRadius: BorderRadius.circular(resolvedBorderRadius),
      color: color ?? Colors.white,
      child: InkWell(
        borderRadius: BorderRadius.circular(resolvedBorderRadius),
        onTap: onTap,
        onLongPress: onLongPress,
        onDoubleTap: onDoubleTap,
        overlayColor: resolvedPressFeedback
            ? WidgetStateProperty.resolveWith<Color?>(
                (states) => states.contains(WidgetState.pressed)
                    ? Colors.black.withOpacity(0.08)
                    : null,
              )
            : null,
        splashFactory: resolvedPressFeedback
            ? InkRipple.splashFactory
            : InkSplash.splashFactory,
        child: child,
      ),
    );
  }
}
