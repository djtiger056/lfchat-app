import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get_state_manager/src/rx_flutter/rx_obx_widget.dart';
import 'package:linyu_mobile/components/custom_tip/index.dart';
import 'package:linyu_mobile/pages/chat_list/index.dart';
import 'package:linyu_mobile/pages/contacts/index.dart';
import 'package:linyu_mobile/pages/discover/index.dart';
import 'package:linyu_mobile/pages/mine/index.dart';
import 'package:linyu_mobile/pages/navigation/logic.dart';
import 'package:linyu_mobile/utils/getx_config/config.dart';
import 'package:linyu_mobile/utils/performance/performance_sampler.dart';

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

  /// 底部导航图标 - 简洁风格，选中/未选中切换
  Widget _buildNavIcon(int index, bool selected) {
    final outlinedIcons = <IconData>[
      CupertinoIcons.chat_bubble_2,
      CupertinoIcons.person_2,
      CupertinoIcons.compass,
      CupertinoIcons.person,
    ];
    final filledIcons = <IconData>[
      CupertinoIcons.chat_bubble_2_fill,
      CupertinoIcons.person_2_fill,
      CupertinoIcons.compass_fill,
      CupertinoIcons.person_fill,
    ];

    return Icon(
      selected ? filledIcons[index] : outlinedIcons[index],
      size: 24,
      color: selected ? const Color(0xFF4C9BFF) : const Color(0xFF8E99A4),
    );
  }

  @override
  Widget buildWidget(BuildContext context) {
    final navNames = const ['零风', '通讯录', '发现', '我'];
    return Obx(
      () => Scaffold(
        extendBody: true,
        body: _FadeIndexedStack(
          index: controller.currentIndex.value,
          duration: theme.motionDurationPanel,
          curve: theme.motionCurveEnter,
          children: _pages,
        ),
        bottomNavigationBar: Container(
          margin: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(26),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 40, sigmaY: 40),
              child: Container(
                height: 72,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.75),
                  borderRadius: BorderRadius.circular(26),
                  border: Border.all(
                    color: Colors.white.withOpacity(0.5),
                    width: 1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.08),
                      blurRadius: 24,
                      offset: const Offset(0, 8),
                      spreadRadius: -4,
                    ),
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: List.generate(4, (index) {
                    final isSelected = controller.currentIndex.value == index;
                    return GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        final fromIndex = controller.currentIndex.value;
                        if (fromIndex == index) return;
                        PerformanceSampler.startNavigationSwitch(
                            from: fromIndex, to: index);
                        controller.currentIndex.value = index;
                      },
                      child: SizedBox(
                        width: 64,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            // 选中背景 pill
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 250),
                              curve: Curves.easeOutCubic,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? const Color(0xFF4C9BFF).withOpacity(0.12)
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  AnimatedScale(
                                    scale: isSelected ? 1.08 : 1.0,
                                    duration: const Duration(milliseconds: 200),
                                    curve: Curves.easeOut,
                                    child: _buildNavIcon(index, isSelected),
                                  ),
                                  if (controller.selectedIcons[index] ==
                                          'chat' &&
                                      globalData.getUnreadCount('chat') > 0)
                                    Positioned(
                                      right: -6,
                                      top: -6,
                                      child: CustomTip(
                                        globalData.getUnreadCount('chat'),
                                        height: 16,
                                        minWidth: 16,
                                      ),
                                    ),
                                  if (controller.selectedIcons[index] ==
                                          'user' &&
                                      globalData
                                              .getUnreadCount('friendNotify') >
                                          0)
                                    Positioned(
                                      right: -6,
                                      top: -6,
                                      child: CustomTip(
                                        globalData
                                            .getUnreadCount('friendNotify'),
                                        height: 16,
                                        minWidth: 16,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 2),
                            AnimatedDefaultTextStyle(
                              duration: const Duration(milliseconds: 200),
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: isSelected
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                                color: isSelected
                                    ? const Color(0xFF4C9BFF)
                                    : const Color(0xFF8E99A4),
                              ),
                              child: Text(navNames[index]),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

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
        children: widget.children,
      ),
    );
  }
}
