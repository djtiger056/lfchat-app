import 'package:flutter/material.dart';

/// 标准动画时长集合
///
/// 定义应用中使用的所有标准动画时长层级，确保动画节奏一致性。
/// - fast: 快速动画（150ms），用于按压反馈、微交互
/// - standard: 标准动画（250ms），用于页面切换、元素过渡
/// - slow: 慢速动画（400ms），用于复杂过渡、列表入场
/// - emphasis: 强调动画（600ms），用于重要状态变化、引导动画
class LinyuDurations {
  LinyuDurations._();

  /// 快速动画 - 150ms
  /// 用于按压反馈、涟漪扩散、微交互等
  static const Duration fast = Duration(milliseconds: 150);

  /// 标准动画 - 250ms
  /// 用于页面切换、共享元素过渡、滑入淡入等
  static const Duration standard = Duration(milliseconds: 250);

  /// 慢速动画 - 400ms
  /// 用于复杂过渡、交错入场、底部面板弹出等
  static const Duration slow = Duration(milliseconds: 400);

  /// 强调动画 - 600ms
  /// 用于重要状态变化、引导动画、强调效果等
  static const Duration emphasis = Duration(milliseconds: 600);

  /// 根据辅助功能设置解析动画时长
  ///
  /// 当系统辅助功能中"减弱动态效果"已开启时，返回 [Duration.zero]，
  /// 确保所有动画替换为即时状态变更，界面状态转换正确完成但无动画播放。
  ///
  /// [base] 基础动画时长
  /// [context] 当前 BuildContext，用于读取 MediaQuery 辅助功能设置
  ///
  /// 返回：若 disableAnimations 为 true 则返回 Duration.zero，否则返回 [base]
  static Duration resolve(Duration base, BuildContext context) {
    if (MediaQuery.of(context).disableAnimations) {
      return Duration.zero;
    }
    return base;
  }
}
