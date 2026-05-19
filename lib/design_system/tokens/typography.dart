import 'package:flutter/material.dart';

/// 排版规范 - Typography Tokens
///
/// 定义字体族、字重梯度、字号梯度和行高比例，
/// 确保全应用排版一致性。
class LinyuTypography {
  LinyuTypography._();

  // ============================================================
  // 字体族
  // ============================================================

  /// 默认字体族（跟随系统字体）
  static const String? fontFamily = null;

  // ============================================================
  // 字重梯度
  // ============================================================

  /// 常规字重
  static const FontWeight regular = FontWeight.w400;

  /// 中等字重
  static const FontWeight medium = FontWeight.w500;

  /// 半粗字重
  static const FontWeight semiBold = FontWeight.w600;

  /// 粗体字重
  static const FontWeight bold = FontWeight.w700;

  // ============================================================
  // 字号梯度 (sp)
  // ============================================================

  /// 最小字号 - 用于辅助标签、角标
  static const double fontSize10 = 10;

  /// 小字号 - 用于次要信息、时间戳
  static const double fontSize12 = 12;

  /// 正文字号 - 用于正文内容
  static const double fontSize14 = 14;

  /// 基础字号 - 用于列表项标题
  static const double fontSize16 = 16;

  /// 中等字号 - 用于页面副标题
  static const double fontSize18 = 18;

  /// 大字号 - 用于页面标题
  static const double fontSize20 = 20;

  /// 特大字号 - 用于重要标题
  static const double fontSize24 = 24;

  /// 超大字号 - 用于展示性标题
  static const double fontSize26 = 26;

  // ============================================================
  // 行高比例
  // ============================================================

  /// 紧凑行高 - 用于标题
  static const double lineHeightTight = 1.2;

  /// 标准行高 - 用于正文
  static const double lineHeightNormal = 1.4;

  /// 宽松行高 - 用于多行文本
  static const double lineHeightRelaxed = 1.5;

  /// 松散行高 - 用于大段落文本
  static const double lineHeightLoose = 1.6;

  // ============================================================
  // 预定义文本样式
  // ============================================================

  /// 展示标题 - 26sp, bold, 紧凑行高
  static const TextStyle displayLarge = TextStyle(
    fontFamily: fontFamily,
    fontSize: fontSize26,
    fontWeight: bold,
    height: lineHeightTight,
  );

  /// 页面标题 - 24sp, bold, 紧凑行高
  static const TextStyle headlineLarge = TextStyle(
    fontFamily: fontFamily,
    fontSize: fontSize24,
    fontWeight: bold,
    height: lineHeightTight,
  );

  /// 副标题 - 20sp, semiBold, 标准行高
  static const TextStyle headlineMedium = TextStyle(
    fontFamily: fontFamily,
    fontSize: fontSize20,
    fontWeight: semiBold,
    height: lineHeightNormal,
  );

  /// 小标题 - 18sp, semiBold, 标准行高
  static const TextStyle headlineSmall = TextStyle(
    fontFamily: fontFamily,
    fontSize: fontSize18,
    fontWeight: semiBold,
    height: lineHeightNormal,
  );

  /// 列表项标题 - 16sp, medium, 标准行高
  static const TextStyle titleMedium = TextStyle(
    fontFamily: fontFamily,
    fontSize: fontSize16,
    fontWeight: medium,
    height: lineHeightNormal,
  );

  /// 正文 - 14sp, regular, 宽松行高
  static const TextStyle bodyLarge = TextStyle(
    fontFamily: fontFamily,
    fontSize: fontSize14,
    fontWeight: regular,
    height: lineHeightRelaxed,
  );

  /// 次要正文 - 12sp, regular, 宽松行高
  static const TextStyle bodyMedium = TextStyle(
    fontFamily: fontFamily,
    fontSize: fontSize12,
    fontWeight: regular,
    height: lineHeightRelaxed,
  );

  /// 辅助文本 - 10sp, regular, 松散行高
  static const TextStyle bodySmall = TextStyle(
    fontFamily: fontFamily,
    fontSize: fontSize10,
    fontWeight: regular,
    height: lineHeightLoose,
  );

  /// 按钮文本 - 14sp, semiBold, 标准行高
  static const TextStyle labelLarge = TextStyle(
    fontFamily: fontFamily,
    fontSize: fontSize14,
    fontWeight: semiBold,
    height: lineHeightNormal,
  );

  /// 标签文本 - 12sp, medium, 标准行高
  static const TextStyle labelMedium = TextStyle(
    fontFamily: fontFamily,
    fontSize: fontSize12,
    fontWeight: medium,
    height: lineHeightNormal,
  );

  /// 角标文本 - 10sp, medium, 紧凑行高
  static const TextStyle labelSmall = TextStyle(
    fontFamily: fontFamily,
    fontSize: fontSize10,
    fontWeight: medium,
    height: lineHeightTight,
  );
}
