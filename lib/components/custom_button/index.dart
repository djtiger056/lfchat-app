import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:linyu_mobile/components/custom_material_button/index.dart';
import 'package:linyu_mobile/design_system/animation/press_animator.dart';
import 'package:linyu_mobile/design_system/glass/glass_parameters.dart';
import 'package:linyu_mobile/design_system/glass/glass_wrapper.dart';
import 'package:linyu_mobile/utils/getx_config/global_theme_config.dart';

/// CustomButton - 支持液态玻璃样式变体的按钮组件
///
/// 支持的 type 值：
/// - 'primary': 主色按钮，使用主题色背景 + 玻璃叠层效果
/// - 'minor': 次色按钮，使用浅色/次要色背景 + 玻璃叠层效果
/// - 'ghost': 幽灵按钮，透明背景 + 半透明边框(0.3-0.5) + 模糊效果(blur 10-20)
/// - 'gradient': 渐变按钮（保持原有行为）
///
/// 所有变体集成 PressAnimationMixin（缩放 0.95-0.97，时长 100-150ms）
///
/// Requirements: 12.1, 12.6
class CustomButton extends StatefulWidget {
  final String text;
  final VoidCallback onTap;
  final String type;
  final double? width;
  final double? height;
  final double? textSize;
  final EdgeInsetsGeometry? padding;
  final double? borderRadius;
  final bool enablePressFeedback;

  const CustomButton({
    super.key,
    required this.text,
    this.width = 200,
    this.height = 40,
    this.textSize = 16,
    this.type = 'primary',
    this.padding,
    this.borderRadius,
    this.enablePressFeedback = false,
    required this.onTap,
  });

  @override
  State<CustomButton> createState() => _CustomButtonState();
}

class _CustomButtonState extends State<CustomButton>
    with SingleTickerProviderStateMixin, PressAnimationMixin {
  GlobalThemeConfig get theme => Get.find<GlobalThemeConfig>();

  @override
  void initState() {
    super.initState();
    // 按压缩放 0.95-0.97，使用 0.96 作为中间值
    initPressAnimation(minScale: 0.96);
  }

  @override
  void dispose() {
    disposePressAnimation();
    super.dispose();
  }

  double get _resolvedBorderRadius =>
      widget.borderRadius ?? theme.chatBubbleRadius;

  bool get _isMinorButton => widget.type == 'minor';

  bool get _isGhostButton => widget.type == 'ghost';

  bool get _isGlassVariant =>
      widget.type == 'primary' ||
      widget.type == 'minor' ||
      widget.type == 'ghost';

  Color _getColor(String type) {
    switch (type) {
      case 'primary':
        return theme.primaryColor;
      case 'minor':
        return theme.isWechat ? Colors.white : const Color(0xFFEDF2F9);
      case 'ghost':
        return Colors.transparent;
      default:
        return theme.primaryColor;
    }
  }

  TextStyle _getTextStyle(String type) {
    switch (type) {
      case 'primary':
        return TextStyle(
          color: theme.isWechat ? const Color(0xFF1F1F1F) : Colors.white,
          fontSize: widget.textSize,
          fontWeight: theme.isWechat ? FontWeight.w500 : FontWeight.normal,
        );
      case 'minor':
        return TextStyle(
          color: const Color(0xFF1F1F1F),
          fontSize: widget.textSize,
          fontWeight: theme.isWechat ? FontWeight.w500 : FontWeight.normal,
        );
      case 'ghost':
        return TextStyle(
          color: theme.primaryColor,
          fontSize: widget.textSize,
          fontWeight: FontWeight.w500,
        );
      default:
        return TextStyle(
          color: theme.isWechat ? const Color(0xFF1F1F1F) : Colors.white,
          fontSize: widget.textSize,
          fontWeight: theme.isWechat ? FontWeight.w500 : FontWeight.normal,
        );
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
      case 'ghost':
        // Ghost: 透明背景 + 半透明边框(0.3-0.5)
        return BoxDecoration(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(_resolvedBorderRadius),
          border: Border.all(
            color: theme.primaryColor.withOpacity(0.4),
            width: 1.5,
          ),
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
    // Ghost variant uses GlassWrapper for blur effect
    if (_isGhostButton) {
      return _buildGhostButton();
    }

    // For primary/minor glass variants and gradient, use press animation
    final shouldEnablePressFeedback =
        widget.enablePressFeedback || theme.isWechat;

    final buttonContent = CustomMaterialButton(
      onTap: widget.onTap,
      color: widget.type == 'gradient' ? null : _getColor(widget.type),
      borderRadius: _resolvedBorderRadius,
      enablePressFeedback: shouldEnablePressFeedback,
      child: Container(
        width: widget.width,
        height: widget.height,
        padding: widget.padding,
        decoration: _getBoxDecoration(widget.type),
        child: Align(
          alignment: Alignment.center,
          child: Text(
            widget.text,
            style: _getTextStyle(widget.type),
          ),
        ),
      ),
    );

    // Wrap with press scale animation (Req 12.6)
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTapDown: (_) => onPressDown(),
      onTapUp: (_) => onPressUp(),
      onTapCancel: onPressUp,
      child: AnimatedBuilder(
        animation: scaleAnimation,
        builder: (context, child) => Transform.scale(
          scale: scaleAnimation.value,
          child: child,
        ),
        child: buttonContent,
      ),
    );
  }

  /// 构建 Ghost 风格按钮
  ///
  /// 透明背景 + 半透明边框(0.3-0.5) + 模糊效果(blur 10-20)
  /// 使用 GlassWrapper 实现背景模糊效果
  Widget _buildGhostButton() {
    return GestureDetector(
      onTapDown: (_) => onPressDown(),
      onTapUp: (_) {
        onPressUp();
        widget.onTap();
      },
      onTapCancel: onPressUp,
      child: AnimatedBuilder(
        animation: scaleAnimation,
        builder: (context, child) => Transform.scale(
          scale: scaleAnimation.value,
          child: child,
        ),
        child: GlassWrapper(
          config: GlassConfig(
            blurSigma: 15.0, // blur 10-20, using 15 as middle value
            backgroundOpacity: 0.08, // very subtle background for ghost
            borderWidth: 1.5,
            borderRadius: BorderRadius.circular(_resolvedBorderRadius),
            tintColor: theme.primaryColor,
          ),
          child: Container(
            width: widget.width,
            height: widget.height,
            padding: widget.padding,
            alignment: Alignment.center,
            child: Text(
              widget.text,
              style: _getTextStyle('ghost'),
            ),
          ),
        ),
      ),
    );
  }
}
