import 'package:flutter/animation.dart';

import 'curves.dart';

/// 交错入场动画控制器
///
/// 用于计算列表项交错入场动画的延迟时间，支持最多 20 项的交错动画。
/// 每项按照固定延迟间隔（30-50ms）依次入场，营造流畅的列表加载视觉效果。
///
/// 使用示例：
/// ```dart
/// final animator = StaggeredAnimator(
///   itemCount: 15,
///   itemDelay: Duration(milliseconds: 40),
///   itemDuration: Duration(milliseconds: 300),
/// );
///
/// // 获取第 3 项的延迟
/// final delay = animator.delayFor(3); // 120ms
///
/// // 获取总动画时长
/// final total = animator.totalDuration; // 860ms (14*40 + 300)
/// ```
class StaggeredAnimator {
  /// 创建交错入场动画控制器
  ///
  /// [itemCount] 列表项数量，会被 clamp 到 [1, 20] 范围内
  /// [itemDelay] 每项之间的延迟间隔，应在 30-50ms 范围内
  /// [itemDuration] 单项动画时长
  /// [curve] 动画曲线，默认使用 [LinyuCurves.fastOutSlowIn]
  StaggeredAnimator({
    required int itemCount,
    required this.itemDelay,
    required this.itemDuration,
    this.curve = LinyuCurves.fastOutSlowIn,
  }) : itemCount = itemCount.clamp(1, maxItems);

  /// 最大支持的交错动画项数
  static const int maxItems = 20;

  /// 列表项数量（已 clamp 到 [1, 20]）
  final int itemCount;

  /// 每项之间的延迟间隔（推荐 30-50ms）
  final Duration itemDelay;

  /// 单项动画时长
  final Duration itemDuration;

  /// 动画曲线
  final Curve curve;

  /// 计算第 [index] 项的延迟时间
  ///
  /// 返回 `itemDelay * index`，即第 0 项无延迟，第 1 项延迟 itemDelay，
  /// 第 2 项延迟 2 * itemDelay，以此类推。
  ///
  /// [index] 会被 clamp 到 [0, itemCount - 1] 范围内。
  Duration delayFor(int index) {
    final clampedIndex = index.clamp(0, itemCount - 1);
    return itemDelay * clampedIndex;
  }

  /// 总动画时长
  ///
  /// 等于最后一项的延迟加上单项动画时长：
  /// `(itemCount - 1) * itemDelay + itemDuration`
  Duration get totalDuration {
    return delayFor(itemCount - 1) + itemDuration;
  }
}
