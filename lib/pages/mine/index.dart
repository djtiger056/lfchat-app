import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:linyu_mobile/components/custom_portrait/index.dart';
import 'package:linyu_mobile/design_system/design_system.dart';
import 'package:linyu_mobile/utils/getx_config/config.dart';

import 'logic.dart';

/// 个人中心页面 - 液态玻璃设计语言升级
///
/// 实现要求：
/// - Req 11.1: 头像区域圆形头像（≥96dp）+ 液态玻璃背景板
/// - Req 11.2: 设置项列表使用分组 GlassCard 样式（组间距 12-16dp）
/// - Req 11.3: 头像点击放大过渡动画（200-400ms）导航至编辑页
/// - Req 11.4: 主题模式切换入口（浅色/深色）
/// - Req 11.5: 主题切换全局颜色过渡动画（200-400ms）
/// - Req 11.6: 头像区域视差滚动效果（速度 0.5 倍）
/// - Req 11.7: 头像加载失败默认占位头像
class MinePage extends CustomWidget<MineLogic> {
  MinePage({super.key});

  @override
  void init(BuildContext context) {
    super.init(context);
    controller.init();
  }

  @override
  Widget buildWidget(BuildContext context) {
    return Obx(() {
      final colors = theme.colors;
      // Req 11.5: 主题切换全局颜色过渡动画（200-400ms）
      return AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
        color: colors.background,
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: SafeArea(
            bottom: false,
            child: _MinePageBody(
              controller: controller,
              theme: theme,
              globalData: globalData,
            ),
          ),
        ),
      );
    });
  }
}

/// 个人中心页面主体 - 包含视差滚动效果
///
/// Req 11.6: 头像区域视差滚动效果（速度 0.5 倍）
class _MinePageBody extends StatefulWidget {
  final MineLogic controller;
  final dynamic theme;
  final dynamic globalData;

  const _MinePageBody({
    required this.controller,
    required this.theme,
    required this.globalData,
  });

  @override
  State<_MinePageBody> createState() => _MinePageBodyState();
}

class _MinePageBodyState extends State<_MinePageBody> {
  final ScrollController _scrollController = ScrollController();
  double _scrollOffset = 0.0;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    setState(() {
      _scrollOffset = _scrollController.offset;
    });
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      controller: _scrollController,
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      child: Column(
        children: [
          // 顶部标题
          Padding(
            padding: const EdgeInsets.only(top: 16, bottom: 8),
            child: Obx(() {
              final colors = widget.theme.colors;
              return AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 300),
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  color: colors.onSurface,
                ),
                child: const Text('个人中心'),
              );
            }),
          ),
          // Req 11.6: 头像区域视差滚动效果（速度 0.5 倍）
          Transform.translate(
            offset: Offset(0, -_scrollOffset * 0.5),
            child: _ProfileHeader(
              controller: widget.controller,
              theme: widget.theme,
            ),
          ),
          const SizedBox(height: LinyuSpacing.md),
          // Req 11.2: 设置项列表使用分组 GlassCard 样式
          _buildMainSection(),
          const SizedBox(height: LinyuSpacing.md),
          _buildSettingsSection(),
          const SizedBox(height: LinyuSpacing.base),
          _buildActionButtons(),
          const SizedBox(height: 120),
        ],
      ),
    );
  }

  /// 主要功能区 - 使用 GlassCard 样式（Req 11.2）
  Widget _buildMainSection() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: LinyuSpacing.base),
      child: GlassCard(
        config: GlassConfig(
          blurSigma: 12.0,
          backgroundOpacity: 0.15,
          borderRadius: BorderRadius.circular(16),
        ),
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(
          children: [
            _MenuItem(
              icon: CupertinoIcons.chat_bubble_2,
              title: '我的说说',
              theme: widget.theme,
              onTap: () => Get.toNamed('/talk', arguments: {
                'userId': widget.globalData.currentUserId,
                'title': '我的说说'
              }),
            ),
            _buildDivider(),
            _MenuItem(
              icon: CupertinoIcons.bell,
              title: '系统通知',
              theme: widget.theme,
              onTap: () => Get.toNamed('/system_notify'),
            ),
            _buildDivider(),
            _MenuItem(
              icon: CupertinoIcons.money_dollar_circle,
              title: '账户余额',
              theme: widget.theme,
              onTap: () => Get.toNamed('/wallet'),
            ),
          ],
        ),
      ),
    );
  }

  /// 设置功能区 - 使用 GlassCard 样式（Req 11.2）
  Widget _buildSettingsSection() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: LinyuSpacing.base),
      child: GlassCard(
        config: GlassConfig(
          blurSigma: 12.0,
          backgroundOpacity: 0.15,
          borderRadius: BorderRadius.circular(16),
        ),
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(
          children: [
            // Req 11.4: 主题模式切换入口（浅色/深色）
            _ThemeToggleItem(theme: widget.theme),
            _buildDivider(),
            _MenuItem(
              icon: CupertinoIcons.lock_shield,
              title: '修改密码',
              theme: widget.theme,
              onTap: () => Get.toNamed('/update_password'),
            ),
            _buildDivider(),
            _MenuItem(
              icon: CupertinoIcons.info_circle,
              title: '关于我们',
              theme: widget.theme,
              onTap: () => Get.toNamed('/about'),
            ),
            _buildDivider(),
            _MenuItem(
              icon: CupertinoIcons.settings,
              title: '设置',
              theme: widget.theme,
              onTap: () => Get.toNamed('/network_config'),
            ),
          ],
        ),
      ),
    );
  }

  /// 分割线
  Widget _buildDivider() {
    return Obx(() {
      final colors = widget.theme.colors;
      return Padding(
        padding: const EdgeInsets.only(left: 56, right: 20),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          height: 0.5,
          color: colors.borderVariant,
        ),
      );
    });
  }

  /// 底部操作按钮
  Widget _buildActionButtons() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: LinyuSpacing.base),
      child: GlassCard(
        config: GlassConfig(
          blurSigma: 10.0,
          backgroundOpacity: 0.12,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Expanded(
              child: _ActionButton(
                title: '切换账号',
                color: widget.theme.primaryColor,
                onTap: widget.controller.handlerSwitchAccount,
              ),
            ),
            Obx(() {
              final colors = widget.theme.colors;
              return AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                width: 0.5,
                height: 44,
                color: colors.borderVariant,
              );
            }),
            Expanded(
              child: _ActionButton(
                title: '退出登录',
                color: const Color(0xFFFF6B6B),
                onTap: widget.controller.handlerLogout,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 个人信息头部区域 - 液态玻璃背景板 + 圆形头像
///
/// Req 11.1: 头像区域圆形头像（≥96dp）+ 液态玻璃背景板
/// Req 11.3: 头像点击放大过渡动画（200-400ms）导航至编辑页
/// Req 11.7: 头像加载失败默认占位头像
class _ProfileHeader extends StatefulWidget {
  final MineLogic controller;
  final dynamic theme;

  const _ProfileHeader({
    required this.controller,
    required this.theme,
  });

  @override
  State<_ProfileHeader> createState() => _ProfileHeaderState();
}

class _ProfileHeaderState extends State<_ProfileHeader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _avatarScaleController;
  late final Animation<double> _avatarScaleAnimation;

  @override
  void initState() {
    super.initState();
    // Req 11.3: 头像点击放大过渡动画（200-400ms）
    _avatarScaleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _avatarScaleAnimation = Tween<double>(begin: 1.0, end: 1.15).animate(
      CurvedAnimation(
        parent: _avatarScaleController,
        curve: Curves.easeOutBack,
      ),
    );
  }

  @override
  void dispose() {
    _avatarScaleController.dispose();
    super.dispose();
  }

  /// Req 11.3: 头像点击放大过渡动画 → 导航至编辑页
  void _onAvatarTap() async {
    await _avatarScaleController.forward();
    await Future.delayed(const Duration(milliseconds: 50));
    Get.toNamed('/edit_mine');
    // 导航后恢复缩放
    Future.delayed(const Duration(milliseconds: 400), () {
      if (mounted) {
        _avatarScaleController.reverse();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: LinyuSpacing.base),
      child: Obx(() {
        final colors = widget.theme.colors;
        // Req 11.1: 液态玻璃背景板
        return GlassCard(
          config: GlassConfig(
            blurSigma: 15.0,
            backgroundOpacity: 0.2,
            borderRadius: BorderRadius.circular(20),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: Row(
            children: [
              // Req 11.1: 圆形头像（≥96dp）
              // Req 11.3: 点击放大过渡动画
              GestureDetector(
                onTap: _onAvatarTap,
                child: AnimatedBuilder(
                  animation: _avatarScaleAnimation,
                  builder: (context, child) {
                    return Transform.scale(
                      scale: _avatarScaleAnimation.value,
                      child: child,
                    );
                  },
                  child: Container(
                    width: 96,
                    height: 96,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: colors.primary.withOpacity(0.3),
                        width: 2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: colors.primary.withOpacity(0.15),
                          blurRadius: 12,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    child: ClipOval(
                      // Req 11.7: 头像加载失败默认占位头像
                      // CustomPortrait 已内置 errorWidget 显示默认头像
                      child: CustomPortrait(
                        url: widget.controller.currentUserInfo['portrait'] ?? '',
                        size: 96,
                        radius: 48, // 圆形
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: LinyuSpacing.base),
              // 用户信息
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AnimatedDefaultTextStyle(
                      duration: const Duration(milliseconds: 300),
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                        color: colors.onSurface,
                      ),
                      child: Text(
                        widget.controller.currentUserInfo['name'] ?? '',
                      ),
                    ),
                    const SizedBox(height: 8),
                    AnimatedDefaultTextStyle(
                      duration: const Duration(milliseconds: 300),
                      style: TextStyle(
                        fontSize: 13,
                        color: colors.textSecondary,
                      ),
                      child: Text(
                        '账号：${widget.controller.currentUserInfo['account'] ?? ''}',
                      ),
                    ),
                  ],
                ),
              ),
              // 二维码按钮
              GestureDetector(
                onTap: () => Get.toNamed('/mine_qr_code'),
                child: Column(
                  children: [
                    Icon(
                      CupertinoIcons.qrcode_viewfinder,
                      size: 24,
                      color: colors.primary,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '二维码',
                      style: TextStyle(
                        fontSize: 10,
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      }),
    );
  }
}

/// 主题切换菜单项（Req 11.4）
///
/// 提供浅色/深色模式切换入口
class _ThemeToggleItem extends StatelessWidget {
  final dynamic theme;

  const _ThemeToggleItem({required this.theme});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final colors = theme.colors;
      final isDark = theme.isDarkMode.value;
      return Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => theme.toggleDarkMode(),
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Row(
              children: [
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  transitionBuilder: (child, animation) {
                    return RotationTransition(
                      turns: animation,
                      child: FadeTransition(
                        opacity: animation,
                        child: child,
                      ),
                    );
                  },
                  child: Icon(
                    isDark
                        ? CupertinoIcons.moon_fill
                        : CupertinoIcons.sun_max_fill,
                    key: ValueKey(isDark),
                    size: 22,
                    color: isDark
                        ? const Color(0xFFFFD700)
                        : const Color(0xFFFF9500),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: AnimatedDefaultTextStyle(
                    duration: const Duration(milliseconds: 300),
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w400,
                      color: colors.onSurface,
                    ),
                    child: const Text('主题模式'),
                  ),
                ),
                // 深色/浅色标签
                AnimatedDefaultTextStyle(
                  duration: const Duration(milliseconds: 300),
                  style: TextStyle(
                    fontSize: 13,
                    color: colors.textSecondary,
                  ),
                  child: Text(isDark ? '深色' : '浅色'),
                ),
                const SizedBox(width: 8),
                // 切换开关
                AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeInOut,
                  child: CupertinoSwitch(
                    value: isDark,
                    activeColor: colors.primary,
                    onChanged: (_) => theme.toggleDarkMode(),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    });
  }
}

/// 菜单项组件
class _MenuItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final dynamic theme;

  const _MenuItem({
    required this.icon,
    required this.title,
    required this.onTap,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final colors = theme.colors;
      return Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Row(
              children: [
                Icon(
                  icon,
                  size: 22,
                  color: colors.onSurfaceVariant,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: AnimatedDefaultTextStyle(
                    duration: const Duration(milliseconds: 300),
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w400,
                      color: colors.onSurface,
                    ),
                    child: Text(title),
                  ),
                ),
                Icon(
                  CupertinoIcons.chevron_right,
                  size: 14,
                  color: colors.textSecondary,
                ),
              ],
            ),
          ),
        ),
      );
    });
  }
}

/// 操作按钮组件
class _ActionButton extends StatelessWidget {
  final String title;
  final Color color;
  final VoidCallback onTap;

  const _ActionButton({
    required this.title,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          height: 50,
          alignment: Alignment.center,
          child: Text(
            title,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: color,
            ),
          ),
        ),
      ),
    );
  }
}
