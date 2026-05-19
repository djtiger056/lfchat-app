/// 间距系统 - Spacing Tokens
///
/// 使用 4px 为基础单位的倍数递增，确保全应用间距一致性。
/// 所有值均为 4 的正整数倍（Property 1: Spacing system base unit invariant）。
class LinyuSpacing {
  LinyuSpacing._();

  /// 基础单位
  static const double baseUnit = 4;

  /// 超小间距 - 4px (1x)
  /// 用于紧凑元素间距、图标与文字间距
  static const double xs = 4;

  /// 小间距 - 8px (2x)
  /// 用于相关元素间距、列表项内部间距
  static const double sm = 8;

  /// 中间距 - 12px (3x)
  /// 用于卡片内边距、分组间距
  static const double md = 12;

  /// 基础间距 - 16px (4x)
  /// 用于页面边距、卡片间距
  static const double base = 16;

  /// 大间距 - 20px (5x)
  /// 用于区块间距
  static const double lg = 20;

  /// 超大间距 - 24px (6x)
  /// 用于页面区域分隔
  static const double xl = 24;

  /// 特大间距 - 32px (8x)
  /// 用于大区块分隔
  static const double xxl = 32;

  /// 巨大间距 - 40px (10x)
  /// 用于页面顶部/底部留白
  static const double xxxl = 40;

  /// 超巨大间距 - 48px (12x)
  /// 用于特殊布局留白
  static const double huge = 48;

  /// 所有间距值列表（用于验证）
  static const List<double> allValues = [
    xs,
    sm,
    md,
    base,
    lg,
    xl,
    xxl,
    xxxl,
    huge,
  ];
}
