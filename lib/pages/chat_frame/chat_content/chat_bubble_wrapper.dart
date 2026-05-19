import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:linyu_mobile/utils/getx_config/global_theme_config.dart';

/// 聊天气泡玻璃效果包装器
///
/// 为聊天气泡提供液态玻璃视觉效果：
/// - 发送方气泡：主题色背景 + 高斯模糊(10-20dp) + 白色半透明叠层(10%-20%)
/// - 接收方气泡：半透明背景(70%-80%) + 高斯模糊效果
/// - 圆角矩形设计（12-16dp）
///
/// Requirements: 8.1
class ChatBubbleWrapper extends StatelessWidget {
  /// 子组件内容
  final Widget child;

  /// 是否为发送方气泡（右侧）
  final bool isRight;

  /// 内边距
  final EdgeInsetsGeometry? padding;

  /// 最大宽度约束
  final double? maxWidth;

  /// 固定宽度（可选）
  final double? width;

  /// 固定高度（可选）
  final double? height;

  const ChatBubbleWrapper({
    super.key,
    required this.child,
    required this.isRight,
    this.padding,
    this.maxWidth,
    this.width,
    this.height,
  });

  @override
  Widget build(BuildContext context) {
    final theme = GetInstance().find<GlobalThemeConfig>();
    final radius = _buildBorderRadius(theme.chatBubbleRadius);

    return ClipRRect(
      borderRadius: radius,
      child: BackdropFilter(
        filter: ImageFilter.blur(
          sigmaX: isRight ? 15.0 : 12.0,
          sigmaY: isRight ? 15.0 : 12.0,
        ),
        child: Container(
          width: width,
          height: height,
          padding: padding,
          constraints: maxWidth != null
              ? BoxConstraints(maxWidth: maxWidth!)
              : null,
          decoration: BoxDecoration(
            borderRadius: radius,
            color: _buildBackgroundColor(theme),
          ),
          child: child,
        ),
      ),
    );
  }

  /// 构建气泡圆角
  ///
  /// 发送方气泡：右上角无圆角（尖角效果）
  /// 接收方气泡：左上角无圆角（尖角效果）
  BorderRadius _buildBorderRadius(double radiusValue) {
    final radius = Radius.circular(radiusValue);
    if (isRight) {
      return BorderRadius.only(
        topLeft: radius,
        bottomLeft: radius,
        bottomRight: radius,
      );
    } else {
      return BorderRadius.only(
        bottomLeft: radius,
        bottomRight: radius,
        topRight: radius,
      );
    }
  }

  /// 构建气泡背景色
  ///
  /// 发送方：主题色背景 + 白色半透明叠层(15%透明度)实现玻璃质感
  /// 接收方：半透明白色背景(75%透明度) + 高斯模糊效果
  Color _buildBackgroundColor(GlobalThemeConfig theme) {
    if (isRight) {
      // 发送方：主题色 + 白色半透明叠层混合
      final baseColor = theme.chatBubbleSent;
      // 叠加15%白色实现玻璃质感
      return Color.lerp(baseColor, Colors.white, 0.15)!;
    } else {
      // 接收方：半透明白色背景(75%透明度)
      if (theme.isDarkMode.value) {
        return Colors.white.withOpacity(0.12);
      }
      return Colors.white.withOpacity(0.75);
    }
  }
}
