import 'package:flutter/material.dart';

import 'package:linyu_mobile/design_system/animation/curves.dart';
import 'package:linyu_mobile/design_system/animation/durations.dart';
import 'package:linyu_mobile/design_system/glass/glass_parameters.dart';
import 'package:linyu_mobile/design_system/glass/glass_wrapper.dart';

/// 液态玻璃底部弹出面板组件
///
/// 实现底部弹出面板的液态玻璃效果，弹出时播放从底部滑入的动画（时长 ≤300ms）。
/// 使用 [GlassWrapper] 渲染玻璃背景，支持配置 [GlassConfig]、子组件内容和最大高度。
///
/// 使用方式：
/// ```dart
/// GlassBottomSheet.show(
///   context: context,
///   child: YourContent(),
/// );
/// ```
///
/// Requirements: 3.3
class GlassBottomSheet extends StatelessWidget {
  /// 面板内容
  final Widget child;

  /// 玻璃效果配置
  final GlassConfig config;

  /// 面板最大高度（相对于屏幕高度的比例，0.0-1.0）
  final double maxHeightFactor;

  /// 面板内边距
  final EdgeInsetsGeometry? padding;

  const GlassBottomSheet({
    super.key,
    required this.child,
    GlassConfig? config,
    this.maxHeightFactor = 0.85,
    this.padding,
  }) : config = config ??
            const GlassConfig(
              blurSigma: 15.0,
              backgroundOpacity: 0.25,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(24),
                topRight: Radius.circular(24),
              ),
            );

  /// 弹出动画时长（≤300ms，满足 Req 3.3）
  static const Duration _animationDuration = Duration(milliseconds: 300);

  /// 显示液态玻璃底部弹出面板
  ///
  /// 使用 [showModalBottomSheet] 配合自定义动画实现从底部滑入效果。
  /// 动画时长 ≤300ms，使用 [LinyuCurves.fastOutSlowIn] 曲线。
  ///
  /// [context] 当前 BuildContext
  /// [child] 面板内容
  /// [config] 玻璃效果配置（可选）
  /// [maxHeightFactor] 面板最大高度比例，默认 0.85
  /// [padding] 面板内边距（可选）
  /// [isDismissible] 是否可通过点击外部关闭，默认 true
  /// [enableDrag] 是否可拖拽关闭，默认 true
  static Future<T?> show<T>({
    required BuildContext context,
    required Widget child,
    GlassConfig? config,
    double maxHeightFactor = 0.85,
    EdgeInsetsGeometry? padding,
    bool isDismissible = true,
    bool enableDrag = true,
  }) {
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      isDismissible: isDismissible,
      enableDrag: enableDrag,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withOpacity(0.3),
      transitionAnimationController: AnimationController(
        vsync: Navigator.of(context),
        duration: LinyuDurations.resolve(_animationDuration, context),
      ),
      builder: (context) => GlassBottomSheet(
        config: config,
        maxHeightFactor: maxHeightFactor,
        padding: padding,
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final maxHeight = screenHeight * maxHeightFactor;

    return AnimatedBuilder(
      animation: ModalRoute.of(context)?.animation ?? const AlwaysStoppedAnimation(1.0),
      builder: (context, child) {
        final animation = ModalRoute.of(context)?.animation;
        final slideValue = animation != null
            ? Tween<Offset>(
                begin: const Offset(0, 1),
                end: Offset.zero,
              )
                .animate(CurvedAnimation(
                  parent: animation,
                  curve: LinyuCurves.fastOutSlowIn,
                ))
                .value
            : Offset.zero;

        return FractionalTranslation(
          translation: slideValue,
          child: child,
        );
      },
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: GlassWrapper(
          config: config,
          child: SafeArea(
            top: false,
            child: Padding(
              padding: padding ?? const EdgeInsets.all(16),
              child: this.child,
            ),
          ),
        ),
      ),
    );
  }
}
