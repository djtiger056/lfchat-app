import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:linyu_mobile/design_system/animation/curves.dart';
import 'package:linyu_mobile/design_system/animation/durations.dart';
import 'package:linyu_mobile/design_system/animation/staggered_animator.dart';
import 'package:linyu_mobile/design_system/glass/glass_card.dart';
import 'package:linyu_mobile/design_system/glass/glass_parameters.dart';
import 'package:linyu_mobile/design_system/tokens/colors.dart';
import 'package:linyu_mobile/design_system/tokens/radius.dart';
import 'package:linyu_mobile/design_system/tokens/spacing.dart';
import 'package:linyu_mobile/pages/talk/index.dart';
import 'package:linyu_mobile/utils/getx_config/config.dart';
import 'package:linyu_mobile/utils/getx_config/global_theme_config.dart';

/// 发现页面功能入口数据模型
class DiscoverEntry {
  final String id;
  final IconData icon;
  final List<Color> iconGradient;
  final String title;
  final String route;
  final Map<String, dynamic>? arguments;

  const DiscoverEntry({
    required this.id,
    required this.icon,
    required this.iconGradient,
    required this.title,
    required this.route,
    this.arguments,
  });
}

/// 发现页面 - 液态玻璃卡片网格布局
///
/// Requirements: 10.1, 10.2, 10.3, 10.4, 10.5, 10.6
class DiscoverPage extends StatelessThemeWidget {
  const DiscoverPage({super.key});

  @override
  Widget build(BuildContext context) {
    if (!theme.isWechat) {
      return TalkPage(key: const Key('talk'));
    }

    return const _DiscoverPageContent();
  }
}

class _DiscoverPageContent extends StatefulWidget {
  const _DiscoverPageContent();

  @override
  State<_DiscoverPageContent> createState() => _DiscoverPageContentState();
}

class _DiscoverPageContentState extends State<_DiscoverPageContent>
    with TickerProviderStateMixin {
  /// 功能入口列表（最多 12 个）- Req 10.1
  List<DiscoverEntry> _entries = [];

  /// 朋友圈预览缩略图 URL 列表（最多 3 张）- Req 10.3
  List<String> _momentThumbnails = [];

  /// 数据加载状态
  bool _isLoading = true;

  /// 数据加载失败标志 - Req 10.6
  bool _hasError = false;

  /// 交错入场动画控制器列表 - Req 10.4
  final List<AnimationController> _entryAnimControllers = [];
  final List<Animation<double>> _entryAnimations = [];

  /// 交错动画配置
  late final StaggeredAnimator _staggeredAnimator;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    for (final controller in _entryAnimControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  /// 加载发现页面数据
  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _hasError = false;
    });

    try {
      // 模拟数据加载（实际项目中替换为 API 调用）
      await Future.delayed(const Duration(milliseconds: 300));

      final entries = _getDefaultEntries();
      final thumbnails = _getDefaultThumbnails();

      if (!mounted) return;

      setState(() {
        _entries = entries.take(12).toList(); // 最多 12 个卡片 - Req 10.1
        _momentThumbnails = thumbnails.take(3).toList(); // 最多 3 张 - Req 10.3
        _isLoading = false;
        _hasError = false;
      });

      _initStaggeredAnimation();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _hasError = true;
      });
    }
  }

  /// 初始化交错缩放入场动画 - Req 10.4
  /// 从 0.8 缩放至 1.0，单卡片 300ms，间隔 80ms
  void _initStaggeredAnimation() {
    // 清理旧的动画控制器
    for (final controller in _entryAnimControllers) {
      controller.dispose();
    }
    _entryAnimControllers.clear();
    _entryAnimations.clear();

    _staggeredAnimator = StaggeredAnimator(
      itemCount: _entries.length,
      itemDelay: const Duration(milliseconds: 80),
      itemDuration: const Duration(milliseconds: 300),
      curve: LinyuCurves.fastOutSlowIn,
    );

    for (int i = 0; i < _entries.length; i++) {
      final controller = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 300),
      );

      final animation = Tween<double>(begin: 0.8, end: 1.0).animate(
        CurvedAnimation(
          parent: controller,
          curve: LinyuCurves.fastOutSlowIn,
        ),
      );

      _entryAnimControllers.add(controller);
      _entryAnimations.add(animation);

      // 按交错延迟启动动画
      final delay = _staggeredAnimator.delayFor(i);
      Future.delayed(delay, () {
        if (mounted) {
          controller.forward();
        }
      });
    }
  }

  /// 默认功能入口列表
  List<DiscoverEntry> _getDefaultEntries() {
    return const [
      DiscoverEntry(
        id: 'moments',
        icon: CupertinoIcons.photo_on_rectangle,
        iconGradient: [Color(0xFF6C63FF), Color(0xFF4ECDC4)],
        title: '朋友圈',
        route: '/talk',
        arguments: {'title': '朋友圈'},
      ),
      DiscoverEntry(
        id: 'scan',
        icon: CupertinoIcons.qrcode_viewfinder,
        iconGradient: [Color(0xFF4C9BFF), Color(0xFF667EEA)],
        title: '扫一扫',
        route: '/qr_code_scan',
      ),
      DiscoverEntry(
        id: 'shake',
        icon: CupertinoIcons.device_phone_portrait,
        iconGradient: [Color(0xFFFF6B6B), Color(0xFFFF8E53)],
        title: '摇一摇',
        route: '/talk',
      ),
      DiscoverEntry(
        id: 'nearby',
        icon: CupertinoIcons.location,
        iconGradient: [Color(0xFF4ECDC4), Color(0xFF44B09E)],
        title: '附近的人',
        route: '/talk',
      ),
      DiscoverEntry(
        id: 'shop',
        icon: CupertinoIcons.bag,
        iconGradient: [Color(0xFFFF9A9E), Color(0xFFFAD0C4)],
        title: '购物',
        route: '/talk',
      ),
      DiscoverEntry(
        id: 'game',
        icon: CupertinoIcons.game_controller,
        iconGradient: [Color(0xFFA18CD1), Color(0xFFFBC2EB)],
        title: '游戏',
        route: '/talk',
      ),
    ];
  }

  /// 默认朋友圈预览缩略图
  List<String> _getDefaultThumbnails() {
    return const [
      'https://picsum.photos/200/200?random=1',
      'https://picsum.photos/200/200?random=2',
      'https://picsum.photos/200/200?random=3',
    ];
  }

  @override
  Widget build(BuildContext context) {
    // 使用 Obx 包裹以响应主题切换（Req 2.3）
    // 当 isDarkMode 或 themeMode 变化时，GetX 会触发重建，
    // 确保颜色令牌在 100ms 内分发到发现页面所有组件。
    return Obx(() {
      final colors = GetInstance().find<GlobalThemeConfig>().colors;

      return Scaffold(
        backgroundColor: colors.background,
        body: SafeArea(
          bottom: false,
          child: _buildBody(colors),
        ),
      );
    });
  }

  Widget _buildBody(LinyuColors colors) {
    if (_isLoading) {
      return Center(
        child: CircularProgressIndicator(
          color: colors.primary,
          strokeWidth: 2,
        ),
      );
    }

    // Req 10.6: 数据加载失败 → 错误提示 + 重试入口
    if (_hasError) {
      return _buildErrorState(colors);
    }

    return CustomScrollView(
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      slivers: [
        // 顶部标题区域
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              LinyuSpacing.xl,
              LinyuSpacing.lg,
              LinyuSpacing.xl,
              LinyuSpacing.sm,
            ),
            child: Text(
              '发现',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w700,
                color: colors.onSurface,
                letterSpacing: -0.5,
              ),
            ),
          ),
        ),

        // 朋友圈入口 - Req 10.3
        if (_momentThumbnails.isNotEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                LinyuSpacing.lg,
                LinyuSpacing.sm,
                LinyuSpacing.lg,
                LinyuSpacing.base,
              ),
              child: _MomentPreviewCard(
                thumbnails: _momentThumbnails,
                onTap: () =>
                    Get.toNamed('/talk', arguments: {'title': '朋友圈'}),
              ),
            ),
          ),

        // 功能卡片网格 - Req 10.1: 2 列网格布局
        SliverPadding(
          padding: const EdgeInsets.symmetric(
            horizontal: LinyuSpacing.lg,
          ),
          sliver: SliverGrid(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: LinyuSpacing.md,
              crossAxisSpacing: LinyuSpacing.md,
              childAspectRatio: 1.1,
            ),
            delegate: SliverChildBuilderDelegate(
              (context, index) {
                if (index >= _entries.length) return null;

                // Req 10.4: 交错缩放入场动画
                return AnimatedBuilder(
                  animation: _entryAnimations[index],
                  builder: (context, child) {
                    return Transform.scale(
                      scale: _entryAnimations[index].value,
                      child: Opacity(
                        opacity: _entryAnimations[index].value
                            .clamp(0.0, 1.0),
                        child: child,
                      ),
                    );
                  },
                  child: _DiscoverGridCard(
                    entry: _entries[index],
                  ),
                );
              },
              childCount: _entries.length,
            ),
          ),
        ),

        // 底部留白
        const SliverToBoxAdapter(
          child: SizedBox(height: 120),
        ),
      ],
    );
  }

  /// 错误状态视图 - Req 10.6
  Widget _buildErrorState(LinyuColors colors) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(LinyuSpacing.xxl),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              CupertinoIcons.exclamationmark_circle,
              size: 56,
              color: colors.textSecondary,
            ),
            const SizedBox(height: LinyuSpacing.base),
            Text(
              '数据加载失败',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: colors.onSurface,
              ),
            ),
            const SizedBox(height: LinyuSpacing.sm),
            Text(
              '请检查网络连接后重试',
              style: TextStyle(
                fontSize: 14,
                color: colors.textSecondary,
              ),
            ),
            const SizedBox(height: LinyuSpacing.xl),
            GestureDetector(
              onTap: _loadData,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: LinyuSpacing.xl,
                  vertical: LinyuSpacing.md,
                ),
                decoration: BoxDecoration(
                  color: colors.primary,
                  borderRadius: LinyuRadius.smallRadius,
                ),
                child: Text(
                  '重试',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: colors.onPrimary,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 朋友圈预览卡片 - Req 10.3
///
/// 展示最多 3 张最新动态预览缩略图 + 液态玻璃覆盖层效果
class _MomentPreviewCard extends StatefulWidget {
  final List<String> thumbnails;
  final VoidCallback onTap;

  const _MomentPreviewCard({
    required this.thumbnails,
    required this.onTap,
  });

  @override
  State<_MomentPreviewCard> createState() => _MomentPreviewCardState();
}

class _MomentPreviewCardState extends State<_MomentPreviewCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pressController;
  late final Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    // Req 10.2: 按压缩放动画 0.95, 150ms
    _pressController = AnimationController(
      vsync: this,
      duration: LinyuDurations.fast,
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.95).animate(
      CurvedAnimation(
        parent: _pressController,
        curve: LinyuCurves.easeInOut,
      ),
    );
  }

  @override
  void dispose() {
    _pressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = GetInstance().find<GlobalThemeConfig>().colors;

    return GestureDetector(
      onTapDown: (_) => _pressController.forward(),
      onTapUp: (_) {
        _pressController.reverse();
        widget.onTap();
      },
      onTapCancel: () => _pressController.reverse(),
      child: AnimatedBuilder(
        animation: _scaleAnimation,
        builder: (context, child) {
          return Transform.scale(
            scale: _scaleAnimation.value,
            child: child,
          );
        },
        child: GlassCard(
          config: const GlassConfig(
            blurSigma: 15.0,
            backgroundOpacity: 0.25,
            borderRadius: LinyuRadius.largeRadius,
          ),
          padding: const EdgeInsets.all(LinyuSpacing.base),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 标题行
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF6C63FF), Color(0xFF4ECDC4)],
                      ),
                      borderRadius: BorderRadius.circular(LinyuRadius.medium),
                    ),
                    child: const Icon(
                      CupertinoIcons.photo_on_rectangle,
                      size: 20,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: LinyuSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '朋友圈',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: colors.onSurface,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '看看朋友们的动态',
                          style: TextStyle(
                            fontSize: 12,
                            color: colors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    CupertinoIcons.chevron_right,
                    size: 16,
                    color: colors.textSecondary,
                  ),
                ],
              ),
              const SizedBox(height: LinyuSpacing.md),
              // 预览缩略图行 - 最多 3 张 + 液态玻璃覆盖层
              SizedBox(
                height: 72,
                child: Row(
                  children: List.generate(
                    widget.thumbnails.length.clamp(0, 3),
                    (index) => Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(
                          right: index < widget.thumbnails.length - 1
                              ? LinyuSpacing.sm
                              : 0,
                        ),
                        child: _ThumbnailWithOverlay(
                          url: widget.thumbnails[index],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 缩略图 + 液态玻璃覆盖层 - Req 10.3, 10.5
class _ThumbnailWithOverlay extends StatelessWidget {
  final String url;

  const _ThumbnailWithOverlay({required this.url});

  @override
  Widget build(BuildContext context) {
    final colors = GetInstance().find<GlobalThemeConfig>().colors;

    return ClipRRect(
      borderRadius: BorderRadius.circular(LinyuRadius.small),
      child: Stack(
        fit: StackFit.expand,
        children: [
          // 缩略图 - Req 10.5: 加载失败显示默认占位图
          Image.network(
            url,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) {
              // Req 10.5: 缩略图加载失败 → 默认占位图
              return Container(
                color: colors.surfaceVariant,
                child: Icon(
                  CupertinoIcons.photo,
                  size: 24,
                  color: colors.textSecondary,
                ),
              );
            },
            loadingBuilder: (context, child, loadingProgress) {
              if (loadingProgress == null) return child;
              return Container(
                color: colors.surfaceVariant,
                child: Center(
                  child: SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 1.5,
                      color: colors.primary,
                      value: loadingProgress.expectedTotalBytes != null
                          ? loadingProgress.cumulativeBytesLoaded /
                              loadingProgress.expectedTotalBytes!
                          : null,
                    ),
                  ),
                ),
              );
            },
          ),
          // 液态玻璃覆盖层 - Req 10.3
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              height: 24,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    colors.surface.withOpacity(0.6),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 发现页网格卡片 - Req 10.1, 10.2
///
/// 使用液态玻璃卡片样式，带有图标和标题
/// 按压时播放缩放动画（0.95, 150ms）+ 涟漪效果
class _DiscoverGridCard extends StatefulWidget {
  final DiscoverEntry entry;

  const _DiscoverGridCard({required this.entry});

  @override
  State<_DiscoverGridCard> createState() => _DiscoverGridCardState();
}

class _DiscoverGridCardState extends State<_DiscoverGridCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pressController;
  late final Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    // Req 10.2: 按压缩放动画 0.95, 150ms
    _pressController = AnimationController(
      vsync: this,
      duration: LinyuDurations.fast, // 150ms
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.95).animate(
      CurvedAnimation(
        parent: _pressController,
        curve: LinyuCurves.easeInOut,
      ),
    );
  }

  @override
  void dispose() {
    _pressController.dispose();
    super.dispose();
  }

  void _onTap() {
    if (widget.entry.arguments != null) {
      Get.toNamed(widget.entry.route, arguments: widget.entry.arguments);
    } else {
      Get.toNamed(widget.entry.route);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = GetInstance().find<GlobalThemeConfig>().colors;

    return GestureDetector(
      onTapDown: (_) => _pressController.forward(),
      onTapUp: (_) {
        _pressController.reverse();
        _onTap();
      },
      onTapCancel: () => _pressController.reverse(),
      child: AnimatedBuilder(
        animation: _scaleAnimation,
        builder: (context, child) {
          return Transform.scale(
            scale: _scaleAnimation.value,
            child: child,
          );
        },
        child: GlassCard(
          config: const GlassConfig(
            blurSigma: 12.0,
            backgroundOpacity: 0.2,
            borderRadius: LinyuRadius.largeRadius,
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              // Req 10.2: 涟漪效果
              onTap: () {}, // 实际导航由 GestureDetector 处理
              borderRadius: LinyuRadius.largeRadius,
              splashColor: widget.entry.iconGradient[0].withOpacity(0.12),
              highlightColor: widget.entry.iconGradient[0].withOpacity(0.06),
              child: Padding(
                padding: const EdgeInsets.all(LinyuSpacing.base),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // 渐变图标容器
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: widget.entry.iconGradient,
                        ),
                        borderRadius:
                            BorderRadius.circular(LinyuRadius.medium),
                        boxShadow: [
                          BoxShadow(
                            color:
                                widget.entry.iconGradient[0].withOpacity(0.25),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Icon(
                        widget.entry.icon,
                        size: 22,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: LinyuSpacing.md),
                    // 标题
                    Text(
                      widget.entry.title,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: colors.onSurface,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
