import 'package:flutter/material.dart';

/// 林语设计系统 - 颜色令牌
///
/// 定义应用的完整颜色体系，包含主色、辅色、表面色、文字色、边框色、阴影色 6 个类别。
/// 提供 lightBlue、lightPink、darkBlue、darkPink 四套颜色方案，
/// 支持亮色/深色模式切换。
///
/// 深色模式下所有文字与背景色对比度不低于 4.5:1 (WCAG 2.1 AA)。
class LinyuColors {
  // ─── 主色 ───────────────────────────────────────────────────────────────────
  /// 主色调，用于主要按钮、选中态、强调元素
  final Color primary;

  /// 主色变体，用于悬停态、渐变终点
  final Color primaryVariant;

  // ─── 辅色 ───────────────────────────────────────────────────────────────────
  /// 辅助色，用于次要操作、标签
  final Color secondary;

  /// 辅助色变体
  final Color secondaryVariant;

  // ─── 表面色 ─────────────────────────────────────────────────────────────────
  /// 卡片、面板等表面背景色
  final Color surface;

  /// 表面色变体，用于区分层级
  final Color surfaceVariant;

  /// 页面背景色
  final Color background;

  // ─── 文字色 ─────────────────────────────────────────────────────────────────
  /// 主色上的文字色（如按钮文字）
  final Color onPrimary;

  /// 表面上的主文字色
  final Color onSurface;

  /// 表面上的次要文字色
  final Color onSurfaceVariant;

  /// 辅助文字色（说明文字、时间戳等）
  final Color textSecondary;

  // ─── 边框色 ─────────────────────────────────────────────────────────────────
  /// 主要边框色
  final Color border;

  /// 边框色变体（更轻的分割线）
  final Color borderVariant;

  // ─── 阴影色 ─────────────────────────────────────────────────────────────────
  /// 主要阴影色
  final Color shadow;

  /// 阴影色变体（更轻的阴影）
  final Color shadowVariant;

  const LinyuColors({
    required this.primary,
    required this.primaryVariant,
    required this.secondary,
    required this.secondaryVariant,
    required this.surface,
    required this.surfaceVariant,
    required this.background,
    required this.onPrimary,
    required this.onSurface,
    required this.onSurfaceVariant,
    required this.textSecondary,
    required this.border,
    required this.borderVariant,
    required this.shadow,
    required this.shadowVariant,
  });

  /// 亮色模式 - 蓝色主色调
  static const lightBlue = LinyuColors(
    // 主色
    primary: Color(0xFF4C9BFF),
    primaryVariant: Color(0xFF0060D9),
    // 辅色
    secondary: Color(0xFF64B5F6),
    secondaryVariant: Color(0xFF1E88E5),
    // 表面色
    surface: Color(0xFFFFFFFF),
    surfaceVariant: Color(0xFFF5F8FF),
    background: Color(0xFFF9FBFF),
    // 文字色
    onPrimary: Color(0xFFFFFFFF),
    onSurface: Color(0xFF1A1A1A),
    onSurfaceVariant: Color(0xFF4A4A4A),
    textSecondary: Color(0xFF8E8E93),
    // 边框色
    border: Color(0xFFE0E6ED),
    borderVariant: Color(0xFFF0F4F8),
    // 阴影色
    shadow: Color(0x1A000000),
    shadowVariant: Color(0x0D000000),
  );

  /// 亮色模式 - 粉色主色调
  static const lightPink = LinyuColors(
    // 主色
    primary: Color(0xFFFFA0CF),
    primaryVariant: Color(0xFFFF53A8),
    // 辅色
    secondary: Color(0xFFFFB6D9),
    secondaryVariant: Color(0xFFE91E8C),
    // 表面色
    surface: Color(0xFFFFFFFF),
    surfaceVariant: Color(0xFFFFF5FA),
    background: Color(0xFFFFFBFD),
    // 文字色
    onPrimary: Color(0xFFFFFFFF),
    onSurface: Color(0xFF1A1A1A),
    onSurfaceVariant: Color(0xFF4A4A4A),
    textSecondary: Color(0xFF8E8E93),
    // 边框色
    border: Color(0xFFF0E0EB),
    borderVariant: Color(0xFFFFF0F7),
    // 阴影色
    shadow: Color(0x1A000000),
    shadowVariant: Color(0x0D000000),
  );

  /// 深色模式 - 蓝色主色调
  ///
  /// 文字对比度验证:
  /// - onSurface (#F0F0F0) vs background (#121212): 对比度 ≈ 17.4:1
  /// - onSurface (#F0F0F0) vs surface (#1E1E1E): 对比度 ≈ 14.0:1
  /// - onSurfaceVariant (#C8C8C8) vs background (#121212): 对比度 ≈ 11.3:1
  /// - textSecondary (#A0A0A0) vs background (#121212): 对比度 ≈ 6.8:1
  static const darkBlue = LinyuColors(
    // 主色
    primary: Color(0xFF6AB0FF),
    primaryVariant: Color(0xFF3D8BE8),
    // 辅色
    secondary: Color(0xFF82C4FF),
    secondaryVariant: Color(0xFF4A9FE8),
    // 表面色
    surface: Color(0xFF1E1E1E),
    surfaceVariant: Color(0xFF2A2A2A),
    background: Color(0xFF121212),
    // 文字色 - 确保对比度 >= 4.5:1
    onPrimary: Color(0xFF000000),
    onSurface: Color(0xFFF0F0F0),
    onSurfaceVariant: Color(0xFFC8C8C8),
    textSecondary: Color(0xFFA0A0A0),
    // 边框色
    border: Color(0xFF3A3A3A),
    borderVariant: Color(0xFF2E2E2E),
    // 阴影色
    shadow: Color(0x40000000),
    shadowVariant: Color(0x26000000),
  );

  /// 深色模式 - 粉色主色调
  ///
  /// 文字对比度验证:
  /// - onSurface (#F0F0F0) vs background (#121212): 对比度 ≈ 17.4:1
  /// - onSurface (#F0F0F0) vs surface (#1E1E1E): 对比度 ≈ 14.0:1
  /// - onSurfaceVariant (#C8C8C8) vs background (#121212): 对比度 ≈ 11.3:1
  /// - textSecondary (#A0A0A0) vs background (#121212): 对比度 ≈ 6.8:1
  static const darkPink = LinyuColors(
    // 主色
    primary: Color(0xFFFFB8D9),
    primaryVariant: Color(0xFFFF7EB8),
    // 辅色
    secondary: Color(0xFFFFCCE5),
    secondaryVariant: Color(0xFFFF8FC4),
    // 表面色
    surface: Color(0xFF1E1E1E),
    surfaceVariant: Color(0xFF2A2A2A),
    background: Color(0xFF121212),
    // 文字色 - 确保对比度 >= 4.5:1
    onPrimary: Color(0xFF000000),
    onSurface: Color(0xFFF0F0F0),
    onSurfaceVariant: Color(0xFFC8C8C8),
    textSecondary: Color(0xFFA0A0A0),
    // 边框色
    border: Color(0xFF3A3A3A),
    borderVariant: Color(0xFF2E2E2E),
    // 阴影色
    shadow: Color(0x40000000),
    shadowVariant: Color(0x26000000),
  );
}
