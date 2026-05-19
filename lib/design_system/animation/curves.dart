import 'dart:math' as math;

import 'package:flutter/animation.dart';

/// 标准动画曲线集合
///
/// 定义应用中使用的所有标准动画曲线，确保动画效果一致性。
/// - spring: 弹性曲线，带有轻微过冲和回弹效果
/// - easeInOut: 缓入缓出曲线
/// - fastOutSlowIn: 快出慢入曲线
/// - damped: 阻尼曲线，平滑减速无过冲
class LinyuCurves {
  LinyuCurves._();

  /// 弹性曲线 - 模拟弹簧物理效果（轻微过冲 + 回弹）
  static const Curve spring = _SpringCurve();

  /// 缓入缓出曲线
  static const Curve easeInOut = Curves.easeInOut;

  /// 快出慢入曲线
  static const Curve fastOutSlowIn = Curves.fastOutSlowIn;

  /// 阻尼曲线 - 平滑减速，无过冲
  static const Curve damped = _DampedCurve();
}

/// 弹性曲线实现
///
/// 模拟弹簧物理效果：快速到达目标位置后产生轻微过冲，
/// 然后回弹并逐渐稳定在最终位置。
/// 使用阻尼振荡公式：1 - e^(-βt) * cos(ωt)
class _SpringCurve extends Curve {
  const _SpringCurve();

  // 阻尼系数 - 控制振荡衰减速度
  static const double _damping = 7.0;

  // 角频率 - 控制振荡频率
  static const double _frequency = 3.0 * math.pi;

  @override
  double transformInternal(double t) {
    // 阻尼振荡公式: 1 - e^(-damping * t) * cos(frequency * t)
    // 产生过冲后回弹的弹性效果
    return 1.0 - math.exp(-_damping * t) * math.cos(_frequency * t);
  }
}

/// 阻尼曲线实现
///
/// 平滑减速曲线，无过冲效果。
/// 使用指数衰减公式：1 - e^(-βt)
/// 适用于需要平滑停止但不需要弹性效果的动画。
class _DampedCurve extends Curve {
  const _DampedCurve();

  // 阻尼系数 - 控制减速速率
  static const double _damping = 5.0;

  @override
  double transformInternal(double t) {
    // 指数衰减公式: 1 - e^(-damping * t)
    // 快速启动，平滑减速至目标位置，无过冲
    return 1.0 - math.exp(-_damping * t);
  }
}
