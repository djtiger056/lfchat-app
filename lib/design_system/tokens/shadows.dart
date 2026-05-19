import 'package:flutter/material.dart';

/// 阴影层级 - Shadow Tokens
///
/// 定义 4 个阴影层级（elevation 0, 2, 4, 8），
/// 确保全应用阴影效果一致性。
class LinyuShadows {
  LinyuShadows._();

  // ============================================================
  // 阴影层级
  // ============================================================

  /// 无阴影 - elevation 0
  /// 用于平面元素
  static const List<BoxShadow> none = <BoxShadow>[];

  /// 低阴影 - elevation 2
  /// 用于卡片、列表项悬浮效果
  static const List<BoxShadow> low = <BoxShadow>[
    BoxShadow(
      color: Color(0x1A000000), // black 10%
      blurRadius: 4,
      offset: Offset(0, 2),
    ),
    BoxShadow(
      color: Color(0x0D000000), // black 5%
      blurRadius: 2,
      offset: Offset(0, 1),
    ),
  ];

  /// 中阴影 - elevation 4
  /// 用于浮动按钮、弹出菜单
  static const List<BoxShadow> medium = <BoxShadow>[
    BoxShadow(
      color: Color(0x26000000), // black 15%
      blurRadius: 8,
      offset: Offset(0, 4),
    ),
    BoxShadow(
      color: Color(0x0D000000), // black 5%
      blurRadius: 4,
      offset: Offset(0, 2),
    ),
  ];

  /// 高阴影 - elevation 8
  /// 用于对话框、底部弹窗、导航栏
  static const List<BoxShadow> high = <BoxShadow>[
    BoxShadow(
      color: Color(0x33000000), // black 20%
      blurRadius: 16,
      offset: Offset(0, 8),
    ),
    BoxShadow(
      color: Color(0x1A000000), // black 10%
      blurRadius: 6,
      offset: Offset(0, 4),
    ),
  ];
}
