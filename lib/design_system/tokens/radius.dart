import 'package:flutter/material.dart';

/// 圆角规范 - Radius Tokens
///
/// 定义 5 个圆角层级，从小圆角到全圆角（胶囊形状），
/// 确保全应用圆角一致性。
class LinyuRadius {
  LinyuRadius._();

  // ============================================================
  // 圆角数值
  // ============================================================

  /// 小圆角 - 8px
  /// 用于按钮、输入框、小卡片
  static const double small = 8;

  /// 中圆角 - 12px
  /// 用于标准卡片、对话框
  static const double medium = 12;

  /// 大圆角 - 16px
  /// 用于大卡片、底部弹窗
  static const double large = 16;

  /// 超大圆角 - 24px
  /// 用于浮动面板、导航栏
  static const double extraLarge = 24;

  /// 全圆角 - 9999px
  /// 用于胶囊形状按钮、圆形头像容器
  static const double full = 9999;

  // ============================================================
  // 预定义 BorderRadius
  // ============================================================

  /// 小圆角 BorderRadius
  static const BorderRadius smallRadius = BorderRadius.all(
    Radius.circular(small),
  );

  /// 中圆角 BorderRadius
  static const BorderRadius mediumRadius = BorderRadius.all(
    Radius.circular(medium),
  );

  /// 大圆角 BorderRadius
  static const BorderRadius largeRadius = BorderRadius.all(
    Radius.circular(large),
  );

  /// 超大圆角 BorderRadius
  static const BorderRadius extraLargeRadius = BorderRadius.all(
    Radius.circular(extraLarge),
  );

  /// 全圆角 BorderRadius
  static const BorderRadius fullRadius = BorderRadius.all(
    Radius.circular(full),
  );

  /// 所有圆角数值列表（用于验证）
  static const List<double> allValues = [
    small,
    medium,
    large,
    extraLarge,
    full,
  ];
}
