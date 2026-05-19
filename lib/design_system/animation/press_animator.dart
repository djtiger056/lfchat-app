import 'package:flutter/material.dart';

import 'curves.dart';
import 'durations.dart';

/// 按压动画 Mixin
///
/// 为可交互组件提供统一的按压缩放反馈动画。
/// 当用户按下时组件缩放至 [minScale]（默认 0.97），
/// 释放后恢复至 1.0，动画时长使用 [LinyuDurations.fast]（150ms）。
///
/// 使用方式：
/// ```dart
/// class _MyWidgetState extends State<MyWidget>
///     with SingleTickerProviderStateMixin, PressAnimationMixin {
///   @override
///   void initState() {
///     super.initState();
///     initPressAnimation();
///   }
///
///   @override
///   void dispose() {
///     disposePressAnimation();
///     super.dispose();
///   }
///
///   @override
///   Widget build(BuildContext context) {
///     return GestureDetector(
///       onTapDown: (_) => onPressDown(),
///       onTapUp: (_) => onPressUp(),
///       onTapCancel: onPressUp,
///       child: AnimatedBuilder(
///         animation: scaleAnimation,
///         builder: (context, child) => Transform.scale(
///           scale: scaleAnimation.value,
///           child: child,
///         ),
///         child: ...,
///       ),
///     );
///   }
/// }
/// ```
///
/// Requirements: 4.3, 12.6
mixin PressAnimationMixin<T extends StatefulWidget> on State<T>,
    SingleTickerProviderStateMixin<T> {
  late AnimationController _pressController;
  late Animation<double> _scaleAnimation;

  /// 初始化按压动画
  ///
  /// [minScale] 按压时的最小缩放值，默认 0.97（缩放至 97%）。
  /// 范围建议：0.90 ~ 0.99，值越小按压效果越明显。
  void initPressAnimation({double minScale = 0.97}) {
    _pressController = AnimationController(
      vsync: this,
      duration: LinyuDurations.fast,
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: minScale).animate(
      CurvedAnimation(
        parent: _pressController,
        curve: LinyuCurves.easeInOut,
      ),
    );
  }

  /// 获取缩放动画，用于 Transform.scale 的 scale 参数
  Animation<double> get scaleAnimation => _scaleAnimation;

  /// 按压开始 - 播放缩小动画
  void onPressDown() {
    _pressController.forward();
  }

  /// 按压结束 - 播放恢复动画
  void onPressUp() {
    _pressController.reverse();
  }

  /// 释放按压动画资源
  ///
  /// 必须在 State.dispose() 中调用以避免内存泄漏。
  void disposePressAnimation() {
    _pressController.dispose();
  }
}
