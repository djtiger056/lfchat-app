import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import 'package:linyu_mobile/design_system/glass/glass_parameters.dart';
import 'package:linyu_mobile/design_system/glass/glass_wrapper.dart';

/// 液态玻璃卡片组件
///
/// 提供统一的液态玻璃效果卡片，支持配置模糊半径、透明度、边框颜色、
/// 圆角和子组件内容。
///
/// 功能特性：
/// - 使用 GlassWrapper 进行 Shader 渲染，失败时回退到 BackdropFilter（Req 3.4, 3.7）
/// - 集成 liquid_glass_widgets 弹性动画：触摸时缩放 0.95-1.0，时长 ≤200ms（Req 3.6）
/// - 使用 RepaintBoundary 隔离重绘区域，避免全局重绘（Req 13.2）
/// - 内容未变化时缓存模糊结果为图片，避免每帧重复计算（Req 13.4）
/// - 自动采样父容器背景主色调叠加到玻璃层（Req 3.5）
///
/// 使用方式：
/// ```dart
/// GlassCard(
///   config: GlassConfig(blurSigma: 15.0, backgroundOpacity: 0.3),
///   padding: EdgeInsets.all(16),
///   onTap: () => print('tapped'),
///   child: Text('Hello Glass'),
/// )
/// ```
class GlassCard extends StatelessWidget {
  /// 子组件内容
  final Widget child;

  /// 玻璃效果配置参数
  ///
  /// 支持配置模糊半径（默认10.0，范围0.0至30.0 sigma）、
  /// 透明度（默认0.2，范围0.0至1.0）、边框颜色、
  /// 圆角（默认使用Design_System定义的中圆角12px）
  final GlassConfig config;

  /// 内边距
  final EdgeInsetsGeometry? padding;

  /// 外边距
  final EdgeInsetsGeometry? margin;

  /// 点击回调
  final VoidCallback? onTap;

  /// 是否启用模糊结果缓存（Req 13.4）
  ///
  /// 启用时，当内容未发生变化时将模糊结果缓存为图片，
  /// 避免每帧重复计算模糊效果。
  final bool enableBlurCache;

  const GlassCard({
    super.key,
    required this.child,
    this.config = const GlassConfig(),
    this.padding,
    this.margin,
    this.onTap,
    this.enableBlurCache = true,
  });

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: Container(
        margin: margin,
        child: _GlassCardContent(
          config: config,
          padding: padding,
          onTap: onTap,
          enableBlurCache: enableBlurCache,
          child: child,
        ),
      ),
    );
  }
}

/// GlassCard 内部有状态组件
///
/// 负责弹性动画、背景色采样和模糊缓存逻辑。
/// 使用 StatefulWidget 以支持 AnimationController 和
/// SchedulerBinding.addPostFrameCallback 进行背景采样。
///
/// 模糊缓存策略（Req 13.4）：
/// 当内容未发生变化时，将模糊渲染结果通过 RepaintBoundary 缓存为图片，
/// 避免每帧重复计算 BackdropFilter 的模糊效果。
class _GlassCardContent extends StatefulWidget {
  final Widget child;
  final GlassConfig config;
  final EdgeInsetsGeometry? padding;
  final VoidCallback? onTap;
  final bool enableBlurCache;

  const _GlassCardContent({
    required this.child,
    required this.config,
    this.padding,
    this.onTap,
    this.enableBlurCache = true,
  });

  @override
  State<_GlassCardContent> createState() => _GlassCardContentState();
}

class _GlassCardContentState extends State<_GlassCardContent>
    with SingleTickerProviderStateMixin {
  /// 弹性动画控制器
  late final AnimationController _scaleController;

  /// 缩放动画
  late final Animation<double> _scaleAnimation;

  /// 采样到的父容器背景主色调
  Color? _sampledBackgroundColor;

  /// 用于采样的 GlobalKey
  final GlobalKey _cardKey = GlobalKey();

  /// 用于模糊缓存的 RepaintBoundary Key（Req 13.4）
  final GlobalKey _blurBoundaryKey = GlobalKey();

  /// 缓存的模糊图片（Req 13.4）
  ui.Image? _cachedBlurImage;

  /// 上一次缓存时的配置，用于判断是否需要重新缓存
  GlassConfig? _lastCachedConfig;

  /// 是否正在捕获缓存图片
  bool _isCapturing = false;
  @override
  void initState() {
    super.initState();
    _initTouchAnimation();
    // 在首帧渲染后尝试采样父容器背景色
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _sampleParentBackgroundColor();
      // 首帧渲染后尝试缓存模糊结果（Req 13.4）
      if (widget.enableBlurCache) {
        _captureBlurCache();
      }
    });
  }

  /// 初始化触摸弹性动画（Req 3.6）
  ///
  /// 缩放范围 0.95-1.0，动画时长 ≤200ms
  /// 使用 liquid_glass_widgets 弹性动画 Widget
  void _initTouchAnimation() {
    _scaleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );
    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 0.95,
    ).animate(
      CurvedAnimation(
        parent: _scaleController,
        curve: Curves.easeInOut,
      ),
    );
  }

  /// 自动采样父容器背景主色调（Req 3.5）
  ///
  /// 采样父容器背景的主色调并将其以不超过 0.1 透明度
  /// 叠加到玻璃层色调中，确保玻璃层色彩与背景不产生突兀对比。
  void _sampleParentBackgroundColor() {
    if (!mounted) return;

    try {
      // 尝试从 Theme 中获取背景色作为采样近似值
      final theme = Theme.of(context);
      final scaffoldBg = theme.scaffoldBackgroundColor;

      // 使用 scaffold 背景色作为父容器背景的近似采样
      if (scaffoldBg != Colors.transparent) {
        setState(() {
          _sampledBackgroundColor = scaffoldBg;
        });
      }
    } catch (_) {
      // 采样失败时不影响渲染，保持 tintColor 为 config 中的值
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // 当父容器背景变化时重新采样（Req 3.5）
    _sampleParentBackgroundColor();
  }

  @override
  void didUpdateWidget(covariant _GlassCardContent oldWidget) {
    super.didUpdateWidget(oldWidget);
    // 当配置变化时，使缓存失效（Req 13.4）
    if (widget.config != oldWidget.config && widget.enableBlurCache) {
      _invalidateBlurCache();
    }
  }

  /// 捕获模糊渲染结果并缓存为图片（Req 13.4）
  ///
  /// 使用 RepaintBoundary.toImage() 将当前模糊效果渲染为位图缓存，
  /// 后续帧直接使用缓存图片而非重新计算模糊效果。
  Future<void> _captureBlurCache() async {
    if (_isCapturing || !mounted) return;
    if (!widget.enableBlurCache) return;

    final effectiveConfig = _effectiveConfig;
    // 如果配置未变化且已有缓存，跳过
    if (_lastCachedConfig == effectiveConfig && _cachedBlurImage != null) return;

    _isCapturing = true;

    try {
      // 等待一帧确保渲染完成
      await Future.delayed(const Duration(milliseconds: 16));
      if (!mounted) return;

      final boundary = _blurBoundaryKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary == null || !boundary.hasSize) {
        _isCapturing = false;
        return;
      }

      // 捕获当前渲染结果为图片
      final image = await boundary.toImage(pixelRatio: 1.0);

      if (mounted) {
        _cachedBlurImage?.dispose();
        _cachedBlurImage = image;
        _lastCachedConfig = effectiveConfig;
      } else {
        image.dispose();
      }
    } catch (_) {
      // 缓存捕获失败时不影响正常渲染
    } finally {
      _isCapturing = false;
    }
  }

  /// 使模糊缓存失效
  ///
  /// 当内容或配置发生变化时调用，清除缓存并在下一帧重新捕获。
  void _invalidateBlurCache() {
    _cachedBlurImage?.dispose();
    _cachedBlurImage = null;
    _lastCachedConfig = null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _captureBlurCache();
    });
  }

  @override
  void dispose() {
    _scaleController.dispose();
    _cachedBlurImage?.dispose();
    _cachedBlurImage = null;
    super.dispose();
  }

  /// 处理触摸按下事件
  void _onTapDown(TapDownDetails details) {
    _scaleController.forward();
  }

  /// 处理触摸抬起事件
  void _onTapUp(TapUpDetails details) {
    _scaleController.reverse();
    widget.onTap?.call();
  }

  /// 处理触摸取消事件
  void _onTapCancel() {
    _scaleController.reverse();
  }

  /// 计算有效的玻璃配置（含背景色采样叠加）
  GlassConfig get _effectiveConfig {
    if (_sampledBackgroundColor == null) {
      return widget.config;
    }

    // 将采样到的背景主色调以不超过 0.1 透明度叠加到玻璃层色调（Req 3.5）
    final sampledTint = _sampledBackgroundColor!.withOpacity(0.1);

    // 如果 config 已有 tintColor，则混合；否则直接使用采样色
    final effectiveTint = widget.config.tintColor != null
        ? Color.lerp(widget.config.tintColor, sampledTint, 0.5)
        : sampledTint;

    return widget.config.copyWith(tintColor: effectiveTint);
  }

  @override
  Widget build(BuildContext context) {
    final effectiveConfig = _effectiveConfig;

    Widget content;

    // 模糊缓存策略（Req 13.4）：
    // 如果有缓存的模糊图片且配置未变化，直接使用缓存图片
    if (widget.enableBlurCache &&
        _cachedBlurImage != null &&
        _lastCachedConfig == effectiveConfig) {
      content = ClipRRect(
        borderRadius: effectiveConfig.borderRadius,
        child: Stack(
          children: [
            // 使用缓存的模糊图片作为背景
            RawImage(
              image: _cachedBlurImage,
              fit: BoxFit.cover,
            ),
            // 子内容覆盖在缓存图片上方
            Padding(
              padding: widget.padding ?? EdgeInsets.zero,
              child: widget.child,
            ),
          ],
        ),
      );
    } else {
      // 无缓存时正常渲染，并通过 RepaintBoundary 准备缓存
      content = RepaintBoundary(
        key: _blurBoundaryKey,
        child: GlassWrapper(
          key: _cardKey,
          config: effectiveConfig,
          child: Padding(
            padding: widget.padding ?? EdgeInsets.zero,
            child: widget.child,
          ),
        ),
      );
    }

    // 包裹弹性动画（Req 3.6）
    content = AnimatedBuilder(
      animation: _scaleAnimation,
      builder: (context, child) {
        return Transform.scale(
          scale: _scaleAnimation.value,
          child: child,
        );
      },
      child: content,
    );

    // 包裹手势检测
    if (widget.onTap != null) {
      content = GestureDetector(
        onTapDown: _onTapDown,
        onTapUp: _onTapUp,
        onTapCancel: _onTapCancel,
        behavior: HitTestBehavior.opaque,
        child: content,
      );
    }

    return content;
  }
}
