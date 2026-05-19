import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:linyu_mobile/design_system/animation/curves.dart';
import 'package:linyu_mobile/pages/chat_list/index.dart';
import 'package:linyu_mobile/pages/contacts/index.dart';
import 'package:linyu_mobile/pages/discover/index.dart';
import 'package:linyu_mobile/pages/mine/index.dart';
import 'package:linyu_mobile/pages/navigation/logic.dart';
import 'package:linyu_mobile/utils/getx_config/config.dart';
import 'package:linyu_mobile/utils/getx_config/global_theme_config.dart';
import 'package:linyu_mobile/utils/performance/performance_sampler.dart';
import 'package:linyu_mobile/utils/performance/ticker_mode_wrapper.dart';

class NavigationPage extends CustomWidget<NavigationLogic> {
  NavigationPage({required super.key, List<Widget>? pages})
      : _pages = pages ??
            [
              ChatListPage(key: const Key('chat_list')),
              ContactsPage(key: const Key('contacts')),
              const DiscoverPage(key: Key('discover')),
              MinePage(key: const Key('mine')),
            ];

  final List<Widget> _pages;

  @override
  @override
  Widget buildWidget(BuildContext context) {
    return Obx(
      () {
        // 访问主题响应式变量，确保主题切换时整个导航页面树重建（Req 2.3）
        // GetX Obx 会追踪闭包内访问的所有 .value，当 isDarkMode 或 themeMode
        // 变化时触发重建，从而将主题变更分发到导航栏和所有子页面。
        final _ = theme.isDarkMode.value;
        final __ = theme.themeMode.value;

        return Scaffold(
          extendBody: true,
          body: _FadeIndexedStack(
            index: controller.currentIndex.value,
            duration: theme.motionDurationPanel,
            curve: theme.motionCurveEnter,
            children: _pages,
          ),
          bottomNavigationBar: _GlassNavigationBar(
            currentIndex: controller.currentIndex.value,
            onTabChanged: (index) {
              final fromIndex = controller.currentIndex.value;
              if (fromIndex == index) return;
              PerformanceSampler.startNavigationSwitch(
                  from: fromIndex, to: index);
              controller.currentIndex.value = index;
            },
            chatUnreadCount: globalData.getUnreadCount('chat'),
            friendNotifyUnreadCount: globalData.getUnreadCount('friendNotify'),
          ),
        );
      },
    );
  }
}

/// 液态玻璃底部导航栏
///
/// 使用 GlassWrapper 高模糊背景（≥30px sigma），保持浮动式设计。
/// 实现选中图标弹性缩放动画、指示器滑动过渡动画、未读角标弹性出现动画。
/// 深色模式自适应，页面内容可延伸至导航栏下方透出。
///
/// Requirements: 5.1, 5.2, 5.3, 5.4, 5.5, 5.6
class _GlassNavigationBar extends StatefulWidget {
  final int currentIndex;
  final ValueChanged<int> onTabChanged;
  final int chatUnreadCount;
  final int friendNotifyUnreadCount;

  const _GlassNavigationBar({
    required this.currentIndex,
    required this.onTabChanged,
    required this.chatUnreadCount,
    required this.friendNotifyUnreadCount,
  });

  @override
  State<_GlassNavigationBar> createState() => _GlassNavigationBarState();
}

class _GlassNavigationBarState extends State<_GlassNavigationBar>
    with SingleTickerProviderStateMixin {
  /// 图标弹性缩放动画控制器（200-300ms）
  late final AnimationController _iconScaleController;

  /// 图标缩放动画
  late Animation<double> _iconScaleAnimation;

  /// 上一次选中的索引
  int _previousIndex = 0;

  static const int _tabCount = 4;

  static const _navNames = ['零风', '通讯录', '发现', '我'];

  static const _outlinedIcons = <IconData>[
    CupertinoIcons.chat_bubble_2,
    CupertinoIcons.person_2,
    CupertinoIcons.compass,
    CupertinoIcons.person,
  ];

  static const _filledIcons = <IconData>[
    CupertinoIcons.chat_bubble_2_fill,
    CupertinoIcons.person_2_fill,
    CupertinoIcons.compass_fill,
    CupertinoIcons.person_fill,
  ];

  @override
  void initState() {
    super.initState();
    _previousIndex = widget.currentIndex;

    // 图标弹性缩放动画：250ms，弹性曲线（Req 5.2）
    _iconScaleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 250),
    );
    _iconScaleAnimation = Tween<double>(
      begin: 1.0,
      end: 1.1,
    ).animate(CurvedAnimation(
      parent: _iconScaleController,
      curve: LinyuCurves.spring,
    ));
    // Start with the current tab scaled
    _iconScaleController.value = 1.0;
  }

  @override
  void didUpdateWidget(covariant _GlassNavigationBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentIndex != widget.currentIndex) {
      _animateToIndex(widget.currentIndex);
    }
  }

  /// 动画切换到目标索引
  void _animateToIndex(int targetIndex) {
    // 图标弹性缩放动画 - 先缩小再弹性放大
    _iconScaleController.forward(from: 0);
    _previousIndex = targetIndex;
  }

  @override
  void dispose() {
    _iconScaleController.dispose();
    super.dispose();
  }

  /// 获取标签的未读数
  int _getUnreadCount(int index) {
    switch (index) {
      case 0:
        return widget.chatUnreadCount;
      case 1:
        return widget.friendNotifyUnreadCount;
      default:
        return 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Get.find<GlobalThemeConfig>().isDarkMode.value;
    final themeConfig = Get.find<GlobalThemeConfig>();

    // 深色模式自适应参数（Req 5.6）
    final glassOpacity = isDark ? 0.7 : 0.65;
    final glassTintColor = isDark
        ? const Color(0xFF1A1A2E)
        : const Color(0xFFF0F4FA); // 带蓝灰色调，避免纯白消失
    final borderColor = isDark
        ? Colors.white.withOpacity(0.15)
        : const Color(0xFFCDD8E8).withOpacity(0.7); // 更有对比度的边框
    final shadowColor = isDark
        ? Colors.black.withOpacity(0.3)
        : const Color(0xFF4A6FA5).withOpacity(0.12); // 带色彩倾向的阴影

    return Container(
      // 浮动式设计：左右边距 20px，底部边距 16px（Req 5.1）
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      child: RepaintBoundary(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(26),
          child: BackdropFilter(
            // 模糊半径 ≥30px（Req 5.1）
            filter: ImageFilter.blur(sigmaX: 40, sigmaY: 40),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              height: 72,
              decoration: BoxDecoration(
                // 背景透明度 0.6-0.85（亮色），0.6-0.8（深色）（Req 5.1, 5.6）
                color: glassTintColor.withOpacity(glassOpacity),
                borderRadius: BorderRadius.circular(26),
                border: Border.all(
                  color: borderColor,
                  width: isDark ? 1.2 : 1.0,
                ),
                boxShadow: [
                  BoxShadow(
                    color: shadowColor,
                    blurRadius: isDark ? 32 : 28,
                    offset: const Offset(0, 8),
                    spreadRadius: isDark ? 0 : -2,
                  ),
                ],
              ),
              child: Stack(
                children: [
                  // 导航项（垂直居中）
                  Center(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: List.generate(_tabCount, (index) {
                        return _buildNavItem(index, themeConfig, isDark);
                      }),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// 构建单个导航项
  Widget _buildNavItem(
    int index,
    GlobalThemeConfig themeConfig,
    bool isDark,
  ) {
    final isSelected = widget.currentIndex == index;
    final unreadCount = _getUnreadCount(index);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => widget.onTabChanged(index),
      child: SizedBox(
        width: 64,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                // 选中图标弹性缩放动画（Req 5.2）
                AnimatedBuilder(
                  animation: _iconScaleAnimation,
                  builder: (context, child) {
                    // 只对当前选中的图标应用弹性缩放
                    final scale = isSelected
                        ? _iconScaleAnimation.value
                        : 1.0;
                    return Transform.scale(
                      scale: scale,
                      child: child,
                    );
                  },
                  child: Icon(
                    isSelected
                        ? _filledIcons[index]
                        : _outlinedIcons[index],
                    size: 24,
                    color: isSelected
                        ? themeConfig.primaryColor
                        : (isDark
                            ? const Color(0xFFB0B8C4)
                            : const Color(0xFF8E99A4)),
                  ),
                ),
                // 未读角标弹性出现动画（Req 5.5）
                if (unreadCount > 0)
                  Positioned(
                    right: -8,
                    top: -8,
                    child: _AnimatedBadge(
                      count: unreadCount,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 200),
              style: TextStyle(
                fontSize: 10,
                fontWeight:
                    isSelected ? FontWeight.w600 : FontWeight.w400,
                color: isSelected
                    ? themeConfig.primaryColor
                    : (isDark
                        ? const Color(0xFFB0B8C4)
                        : const Color(0xFF8E99A4)),
              ),
              child: Text(_navNames[index]),
            ),
          ],
        ),
      ),
    );
  }
}

/// 未读角标弹性出现动画组件（Req 5.5）
///
/// 角标出现时播放持续时间不超过 400ms 的弹性缩放动画。
/// 数值超过 99 时显示 "99+"。
class _AnimatedBadge extends StatefulWidget {
  final int count;

  const _AnimatedBadge({required this.count});

  @override
  State<_AnimatedBadge> createState() => _AnimatedBadgeState();
}

class _AnimatedBadgeState extends State<_AnimatedBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    // 弹性出现动画 ≤400ms（Req 5.5）
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );
    _scaleAnimation = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(begin: 0.0, end: 1.2)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 60,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.2, end: 1.0)
            .chain(CurveTween(curve: LinyuCurves.spring)),
        weight: 40,
      ),
    ]).animate(_controller);
    _controller.forward();
  }

  @override
  void didUpdateWidget(covariant _AnimatedBadge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.count != widget.count) {
      // 数值变化时重新播放弹性动画
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: _scaleAnimation,
      child: Container(
        height: 16,
        padding: const EdgeInsets.symmetric(horizontal: 4),
        decoration: BoxDecoration(
          color: const Color(0xFFFA5151),
          borderRadius: BorderRadius.circular(9),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFFA5151).withOpacity(0.3),
              blurRadius: 4,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        constraints: const BoxConstraints(minWidth: 16),
        alignment: Alignment.center,
        child: Text(
          widget.count > 99 ? '99+' : widget.count.toString(),
          style: const TextStyle(
            color: Colors.white,
            fontSize: 10,
            fontWeight: FontWeight.w500,
          ),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}

/// 页面切换淡入动画
class _FadeIndexedStack extends StatefulWidget {
  final int index;
  final List<Widget> children;
  final Duration duration;
  final Curve curve;

  const _FadeIndexedStack({
    required this.index,
    required this.children,
    required this.duration,
    required this.curve,
  });

  @override
  State<_FadeIndexedStack> createState() => _FadeIndexedStackState();
}

class _FadeIndexedStackState extends State<_FadeIndexedStack>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
    );
    _opacity = CurvedAnimation(parent: _controller, curve: widget.curve);
    _controller.forward();
  }

  @override
  void didUpdateWidget(covariant _FadeIndexedStack oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.duration != widget.duration) {
      _controller.duration = widget.duration;
    }
    if (oldWidget.index != widget.index) {
      _controller.forward(from: 0);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        PerformanceSampler.finishNavigationSwitch(to: widget.index);
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _opacity,
      child: IndexedStack(
        index: widget.index,
        children: widget.children.asMap().entries.map((entry) {
          // 使用 TickerModeWrapper 暂停不可见页面的动画（Req 13.8）
          return TickerModeWrapper(
            isActive: entry.key == widget.index,
            child: entry.value,
          );
        }).toList(),
      ),
    );
  }
}
