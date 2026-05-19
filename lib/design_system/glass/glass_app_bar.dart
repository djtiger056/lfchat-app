import 'dart:ui';

import 'package:flutter/material.dart';

import 'package:linyu_mobile/design_system/glass/glass_parameters.dart';
import 'package:linyu_mobile/design_system/glass/glass_wrapper.dart';

/// 液态玻璃 AppBar - 滚动响应式模糊
///
/// 实现 [PreferredSizeWidget] 接口，可直接用作 Scaffold 的 appBar 参数。
/// 根据 [scrollController] 的滚动偏移量，在 [minBlurSigma] 和 [maxBlurSigma]
/// 之间线性插值调整模糊强度，实现滚动时渐进式玻璃效果。
///
/// 使用 [GlassWrapper] 进行渲染，支持 Shader 优先、BackdropFilter 回退策略。
///
/// 示例用法：
/// ```dart
/// final scrollController = ScrollController();
///
/// Scaffold(
///   appBar: GlassAppBar(
///     title: Text('聊天'),
///     scrollController: scrollController,
///   ),
///   body: ListView.builder(
///     controller: scrollController,
///     itemBuilder: (context, index) => ListTile(title: Text('Item $index')),
///   ),
/// )
/// ```
///
/// Requirements: 3.2, 3.4
class GlassAppBar extends StatefulWidget implements PreferredSizeWidget {
  /// AppBar 标题组件
  final Widget? title;

  /// AppBar 右侧操作按钮列表
  final List<Widget>? actions;

  /// AppBar 左侧导航组件（如返回按钮）
  final Widget? leading;

  /// 最小模糊半径（滚动偏移为 0 时的模糊值）
  final double minBlurSigma;

  /// 最大模糊半径（滚动偏移达到 maxScrollOffset 时的模糊值）
  final double maxBlurSigma;

  /// 滚动控制器，用于监听滚动偏移量
  final ScrollController scrollController;

  /// 达到最大模糊时的滚动偏移量
  ///
  /// 当滚动偏移量达到此值时，模糊强度达到 [maxBlurSigma]。
  /// 默认值为 100.0 像素。
  final double maxScrollOffset;

  /// 玻璃效果的背景透明度
  final double backgroundOpacity;

  /// 玻璃效果的边框宽度
  final double borderWidth;

  /// 玻璃效果的色调颜色
  final Color? tintColor;

  /// AppBar 高度
  final double height;

  /// 标题是否居中
  final bool centerTitle;

  /// AppBar 底部组件（如 TabBar）
  final PreferredSizeWidget? bottom;

  /// AppBar 内边距
  final EdgeInsetsGeometry? padding;

  const GlassAppBar({
    super.key,
    this.title,
    this.actions,
    this.leading,
    this.minBlurSigma = 0.0,
    this.maxBlurSigma = 20.0,
    required this.scrollController,
    this.maxScrollOffset = 100.0,
    this.backgroundOpacity = 0.3,
    this.borderWidth = 0.5,
    this.tintColor,
    this.height = kToolbarHeight,
    this.centerTitle = true,
    this.bottom,
    this.padding,
  });

  @override
  Size get preferredSize => Size.fromHeight(
        height + (bottom?.preferredSize.height ?? 0.0),
      );

  @override
  State<GlassAppBar> createState() => _GlassAppBarState();
}

class _GlassAppBarState extends State<GlassAppBar> {
  double _currentBlur = 0.0;

  @override
  void initState() {
    super.initState();
    // 初始化时计算当前模糊值（处理已有滚动偏移的情况）
    if (widget.scrollController.hasClients) {
      _currentBlur = _computeBlur(
        widget.scrollController.offset,
        widget.maxScrollOffset,
      );
    }
    widget.scrollController.addListener(_onScroll);
  }

  @override
  void didUpdateWidget(covariant GlassAppBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.scrollController != widget.scrollController) {
      oldWidget.scrollController.removeListener(_onScroll);
      widget.scrollController.addListener(_onScroll);
    }
  }

  @override
  void dispose() {
    widget.scrollController.removeListener(_onScroll);
    super.dispose();
  }

  /// 滚动监听回调
  void _onScroll() {
    final newBlur = _computeBlur(
      widget.scrollController.offset,
      widget.maxScrollOffset,
    );
    if (newBlur != _currentBlur) {
      setState(() {
        _currentBlur = newBlur;
      });
    }
  }

  /// 根据滚动偏移量线性插值计算当前模糊值
  ///
  /// 公式: minBlur + (maxBlur - minBlur) * (offset / maxScroll).clamp(0, 1)
  ///
  /// - 当 offset <= 0 时，返回 minBlurSigma
  /// - 当 offset >= maxScroll 时，返回 maxBlurSigma
  /// - 中间值按线性插值计算
  ///
  /// [scrollOffset] 当前滚动偏移量
  /// [maxScroll] 达到最大模糊时的滚动偏移量
  double _computeBlur(double scrollOffset, double maxScroll) {
    if (maxScroll <= 0) return widget.minBlurSigma;
    final t = (scrollOffset / maxScroll).clamp(0.0, 1.0);
    return lerpDouble(widget.minBlurSigma, widget.maxBlurSigma, t)!;
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final topPadding = mediaQuery.padding.top;
    final effectiveTint =
        widget.tintColor ?? Theme.of(context).colorScheme.surface;

    // 构建 GlassConfig，使用当前计算的模糊值
    // 注意：blurSigma 范围在 GlassConfig 中是 [5.0, 30.0]，
    // 但 GlassAppBar 的 minBlurSigma 可以为 0.0，
    // 所以这里直接使用 BackdropFilter 而不经过 GlassConfig 的 isValid 验证
    final glassConfig = GlassConfig(
      blurSigma: _currentBlur.clamp(0.0, 30.0),
      backgroundOpacity: widget.backgroundOpacity,
      borderWidth: widget.borderWidth,
      refractionIntensity: 0.0, // AppBar 不需要折射效果
      tintColor: effectiveTint,
      borderRadius: BorderRadius.zero, // AppBar 无圆角
    );

    return RepaintBoundary(
      child: _buildGlassAppBar(context, topPadding, glassConfig),
    );
  }

  /// 构建玻璃效果 AppBar
  Widget _buildGlassAppBar(
    BuildContext context,
    double topPadding,
    GlassConfig config,
  ) {
    // 当模糊值为 0 时，使用透明背景避免不必要的模糊计算
    if (_currentBlur <= 0.0) {
      return _buildAppBarContent(context, topPadding, transparent: true);
    }

    return GlassWrapper(
      config: config,
      child: _buildAppBarContent(context, topPadding, transparent: false),
    );
  }

  /// 构建 AppBar 内容布局
  Widget _buildAppBarContent(
    BuildContext context,
    double topPadding, {
    required bool transparent,
  }) {
    final theme = Theme.of(context);

    Widget content = Container(
      padding: widget.padding ??
          EdgeInsets.only(
            top: topPadding,
            left: 16.0,
            right: 16.0,
          ),
      height: widget.preferredSize.height + topPadding,
      child: Column(
        children: [
          SizedBox(
            height: widget.height,
            child: NavigationToolbar(
              leading: widget.leading,
              middle: widget.title != null
                  ? DefaultTextStyle(
                      style: theme.textTheme.titleLarge ??
                          const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                          ),
                      child: widget.title!,
                    )
                  : null,
              trailing: widget.actions != null
                  ? Row(
                      mainAxisSize: MainAxisSize.min,
                      children: widget.actions!,
                    )
                  : null,
              centerMiddle: widget.centerTitle,
            ),
          ),
          if (widget.bottom != null) widget.bottom!,
        ],
      ),
    );

    if (transparent) {
      content = Container(
        color: Colors.transparent,
        child: content,
      );
    }

    return content;
  }
}
