import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:linyu_mobile/utils/getx_config/global_theme_config.dart';

/// 长按消息上下文菜单项模型
class GlassMenuItemModel {
  final String title;
  final IconData icon;
  final VoidCallback? onTap;

  const GlassMenuItemModel({
    required this.title,
    required this.icon,
    this.onTap,
  });
}

/// 液态玻璃风格的长按上下文菜单
/// 触发条件：长按 >500ms
/// 动画：0.8→1.0 弹性缩放，200-300ms，模糊半透明背景
class GlassContextMenu extends StatefulWidget {
  final Widget child;
  final List<GlassMenuItemModel> menuItems;
  final VoidCallback? onTap;

  const GlassContextMenu({
    super.key,
    required this.child,
    required this.menuItems,
    this.onTap,
  });

  @override
  State<GlassContextMenu> createState() => _GlassContextMenuState();
}

class _GlassContextMenuState extends State<GlassContextMenu> {
  final GlobalThemeConfig _theme = Get.find<GlobalThemeConfig>();

  void _showContextMenu(BuildContext context) {
    final RenderBox renderBox = context.findRenderObject() as RenderBox;
    final Offset offset = renderBox.localToGlobal(Offset.zero);
    final Size size = renderBox.size;

    Navigator.of(context).push(
      _GlassContextMenuRoute(
        targetOffset: offset,
        targetSize: size,
        menuItems: widget.menuItems,
        theme: _theme,
        child: widget.child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      onLongPress: () => _showContextMenu(context),
      child: widget.child,
    );
  }
}

/// 自定义路由实现上下文菜单的弹出动画
class _GlassContextMenuRoute extends PopupRoute<void> {
  final Offset targetOffset;
  final Size targetSize;
  final List<GlassMenuItemModel> menuItems;
  final GlobalThemeConfig theme;
  final Widget child;

  _GlassContextMenuRoute({
    required this.targetOffset,
    required this.targetSize,
    required this.menuItems,
    required this.theme,
    required this.child,
  });

  @override
  Color? get barrierColor => null;

  @override
  bool get barrierDismissible => true;

  @override
  String? get barrierLabel => 'Dismiss';

  @override
  Duration get transitionDuration => const Duration(milliseconds: 250);

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    return _GlassContextMenuOverlay(
      animation: animation,
      targetOffset: targetOffset,
      targetSize: targetSize,
      menuItems: menuItems,
      theme: theme,
      onDismiss: () => Navigator.of(context).pop(),
    );
  }
}

class _GlassContextMenuOverlay extends StatelessWidget {
  final Animation<double> animation;
  final Offset targetOffset;
  final Size targetSize;
  final List<GlassMenuItemModel> menuItems;
  final GlobalThemeConfig theme;
  final VoidCallback onDismiss;

  const _GlassContextMenuOverlay({
    required this.animation,
    required this.targetOffset,
    required this.targetSize,
    required this.menuItems,
    required this.theme,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    final menuWidth = 200.0;
    final menuItemHeight = 44.0;
    final menuHeight = menuItems.length * menuItemHeight + 16;

    // 计算菜单位置：优先显示在消息上方
    double menuTop = targetOffset.dy - menuHeight - 8;
    if (menuTop < MediaQuery.of(context).padding.top + 8) {
      // 如果上方空间不够，显示在下方
      menuTop = targetOffset.dy + targetSize.height + 8;
    }

    // 水平居中于目标
    double menuLeft =
        targetOffset.dx + targetSize.width / 2 - menuWidth / 2;
    menuLeft = menuLeft.clamp(16.0, screenSize.width - menuWidth - 16);

    // 弹性缩放动画：0.8→1.0，easeOutBack
    final scaleAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutBack,
      ),
    );

    final fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: animation,
        curve: Curves.easeOut,
      ),
    );

    return GestureDetector(
      onTap: onDismiss,
      behavior: HitTestBehavior.opaque,
      child: AnimatedBuilder(
        animation: animation,
        builder: (context, child) {
          return Stack(
            children: [
              // 模糊半透明背景
              Positioned.fill(
                child: BackdropFilter(
                  filter: ImageFilter.blur(
                    sigmaX: 6.0 * fadeAnimation.value,
                    sigmaY: 6.0 * fadeAnimation.value,
                  ),
                  child: Container(
                    color: Colors.black
                        .withOpacity(0.3 * fadeAnimation.value),
                  ),
                ),
              ),
              // 菜单
              Positioned(
                left: menuLeft,
                top: menuTop,
                child: FadeTransition(
                  opacity: fadeAnimation,
                  child: ScaleTransition(
                    scale: scaleAnimation,
                    alignment: Alignment.center,
                    child: _buildMenu(context),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildMenu(BuildContext context) {
    final isDark = theme.isDarkMode.value;
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          width: 200,
          decoration: BoxDecoration(
            color: isDark
                ? Colors.black.withOpacity(0.7)
                : Colors.white.withOpacity(0.85),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isDark
                  ? Colors.white.withOpacity(0.15)
                  : Colors.black.withOpacity(0.08),
              width: 0.5,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.15),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: menuItems.map((item) {
              return Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () {
                    onDismiss();
                    item.onTap?.call();
                  },
                  child: Container(
                    height: 44,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        Icon(
                          item.icon,
                          size: 20,
                          color: isDark ? Colors.white70 : Colors.black87,
                        ),
                        const SizedBox(width: 12),
                        Text(
                          item.title,
                          style: TextStyle(
                            fontSize: 15,
                            color: isDark ? Colors.white : Colors.black87,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ),
    );
  }
}
