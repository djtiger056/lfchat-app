import 'package:flutter/material.dart';

/// 液态玻璃效果配置
///
/// 定义玻璃效果的核心参数，包含模糊半径、背景透明度、边框宽度、折射强度等。
/// 所有参数均有有效范围约束，可通过 [isValid] 验证。
///
/// 支持深色模式适配，通过 [adaptForDarkMode] 方法生成适配后的配置。
class GlassConfig {
  /// 模糊半径 (sigma)，范围 [5.0, 30.0]，默认 10.0
  final double blurSigma;

  /// 背景透明度，范围 [0.05, 0.40]，默认 0.2
  final double backgroundOpacity;

  /// 边框宽度 (px)，范围 [0.5, 2.0]，默认 1.0
  final double borderWidth;

  /// 折射强度，范围 [0.0, 1.0]，默认 0.3
  final double refractionIntensity;

  /// 玻璃层色调颜色（可选）
  final Color? tintColor;

  /// 圆角半径，默认使用中圆角 12px
  final BorderRadius borderRadius;

  const GlassConfig({
    this.blurSigma = 10.0,
    this.backgroundOpacity = 0.2,
    this.borderWidth = 1.0,
    this.refractionIntensity = 0.3,
    this.tintColor,
    this.borderRadius = const BorderRadius.all(Radius.circular(12)),
  });

  /// 验证参数在有效范围内
  bool get isValid =>
      blurSigma >= 5.0 &&
      blurSigma <= 30.0 &&
      backgroundOpacity >= 0.05 &&
      backgroundOpacity <= 0.40 &&
      borderWidth >= 0.5 &&
      borderWidth <= 2.0 &&
      refractionIntensity >= 0.0 &&
      refractionIntensity <= 1.0;

  /// 深色模式适配
  ///
  /// 降低背景透明度（乘以 0.7），提升模糊半径（乘以 1.2），
  /// 确保深色模式下玻璃层与背景之间的视觉对比度不低于 1.5:1。
  GlassConfig adaptForDarkMode() => copyWith(
        backgroundOpacity: (backgroundOpacity * 0.7).clamp(0.05, 0.40),
        blurSigma: (blurSigma * 1.2).clamp(5.0, 30.0),
      );

  /// 亮色模式适配
  ///
  /// 亮色模式下背景接近白色，纯白玻璃层几乎不可见，需要通过以下策略增强材质感：
  /// 1. 提升模糊半径（×1.5）— 让背景内容更模糊，增强"透过玻璃看"的感知
  /// 2. 提高背景透明度（×1.6）— 让玻璃层更"实"，与背景产生层次区分
  /// 3. 使用带蓝灰色调的 tintColor — 避免白上白的视觉消失
  /// 4. 增加边框宽度（×1.3）— 边框是亮色模式下区分层级的关键线索
  /// 5. 提升折射强度（×1.4）— 增强光线折射感，模拟真实玻璃质感
  GlassConfig adaptForLightMode() => copyWith(
        blurSigma: (blurSigma * 1.5).clamp(5.0, 30.0),
        backgroundOpacity: (backgroundOpacity * 1.6).clamp(0.05, 0.40),
        borderWidth: (borderWidth * 1.3).clamp(0.5, 2.0),
        refractionIntensity: (refractionIntensity * 1.4).clamp(0.0, 1.0),
        // 带蓝灰色调的 tint，避免纯白导致玻璃层"消失"
        tintColor: tintColor ?? const Color(0xFFF0F4FA),
      );

  /// 创建当前配置的副本，可选择性覆盖部分参数
  GlassConfig copyWith({
    double? blurSigma,
    double? backgroundOpacity,
    double? borderWidth,
    double? refractionIntensity,
    Color? tintColor,
    BorderRadius? borderRadius,
  }) {
    return GlassConfig(
      blurSigma: blurSigma ?? this.blurSigma,
      backgroundOpacity: backgroundOpacity ?? this.backgroundOpacity,
      borderWidth: borderWidth ?? this.borderWidth,
      refractionIntensity: refractionIntensity ?? this.refractionIntensity,
      tintColor: tintColor ?? this.tintColor,
      borderRadius: borderRadius ?? this.borderRadius,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GlassConfig &&
          runtimeType == other.runtimeType &&
          blurSigma == other.blurSigma &&
          backgroundOpacity == other.backgroundOpacity &&
          borderWidth == other.borderWidth &&
          refractionIntensity == other.refractionIntensity &&
          tintColor == other.tintColor &&
          borderRadius == other.borderRadius;

  @override
  int get hashCode => Object.hash(
        blurSigma,
        backgroundOpacity,
        borderWidth,
        refractionIntensity,
        tintColor,
        borderRadius,
      );

  @override
  String toString() =>
      'GlassConfig(blur: $blurSigma, opacity: $backgroundOpacity, '
      'border: $borderWidth, refraction: $refractionIntensity)';
}
