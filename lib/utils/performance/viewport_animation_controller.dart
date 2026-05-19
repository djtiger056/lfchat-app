import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

/// Viewport 动画控制器
///
/// 在列表滚动时暂停当前可视区域（viewport 边界外）的动画计算，
/// 以减少 GPU 负载。通过监听滚动通知，判断子项是否在可视区域内，
/// 对不可见的子项使用 TickerMode 暂停其动画。
///
/// Requirements: 13.3
///
/// 使用方式：
/// ```dart
/// ViewportAnimationList(
///   itemCount: items.length,
///   itemBuilder: (context, index) {
///     return MyAnimatedListItem(data: items[index]);
///   },
/// )
/// ```
class ViewportAnimationList extends StatefulWidget {
  /// 列表项数量
  final int itemCount;

  /// 列表项构建器
  final IndexedWidgetBuilder itemBuilder;

  /// 滚动控制器
  final ScrollController? scrollController;

  /// 滚动物理效果
  final ScrollPhysics? physics;

  /// 列表内边距
  final EdgeInsetsGeometry? padding;

  /// 是否收缩包裹内容
  final bool shrinkWrap;

  const ViewportAnimationList({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.scrollController,
    this.physics,
    this.padding,
    this.shrinkWrap = false,
  });

  @override
  State<ViewportAnimationList> createState() => _ViewportAnimationListState();
}

class _ViewportAnimationListState extends State<ViewportAnimationList> {
  /// 当前是否正在滚动
  bool _isScrolling = false;

  @override
  Widget build(BuildContext context) {
    return NotificationListener<ScrollNotification>(
      onNotification: _handleScrollNotification,
      child: ListView.builder(
        controller: widget.scrollController,
        physics: widget.physics,
        padding: widget.padding,
        shrinkWrap: widget.shrinkWrap,
        itemCount: widget.itemCount,
        itemBuilder: (context, index) {
          return _ViewportAwareItem(
            isScrolling: _isScrolling,
            child: widget.itemBuilder(context, index),
          );
        },
      ),
    );
  }

  bool _handleScrollNotification(ScrollNotification notification) {
    if (notification is ScrollStartNotification) {
      if (!_isScrolling) {
        setState(() {
          _isScrolling = true;
        });
      }
    } else if (notification is ScrollEndNotification) {
      if (_isScrolling) {
        setState(() {
          _isScrolling = false;
        });
      }
    }
    return false;
  }
}

/// Viewport 感知的列表项
///
/// 在滚动期间，检测自身是否在可视区域内。
/// 如果不在可视区域内，使用 TickerMode 暂停动画。
///
/// Requirements: 13.3
class _ViewportAwareItem extends StatefulWidget {
  final Widget child;
  final bool isScrolling;

  const _ViewportAwareItem({
    required this.child,
    required this.isScrolling,
  });

  @override
  State<_ViewportAwareItem> createState() => _ViewportAwareItemState();
}

class _ViewportAwareItemState extends State<_ViewportAwareItem> {
  /// 当前项是否在 viewport 内
  bool _isInViewport = true;

  final GlobalKey _itemKey = GlobalKey();

  @override
  void didUpdateWidget(covariant _ViewportAwareItem oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isScrolling) {
      _checkVisibility();
    } else if (!widget.isScrolling && oldWidget.isScrolling) {
      // 滚动结束时恢复所有动画
      if (!_isInViewport) {
        setState(() {
          _isInViewport = true;
        });
      }
    }
  }

  /// 检查当前项是否在 viewport 可视区域内
  void _checkVisibility() {
    final renderObject = _itemKey.currentContext?.findRenderObject();
    if (renderObject == null || renderObject is! RenderBox) return;

    final viewport = RenderAbstractViewport.maybeOf(renderObject);
    if (viewport == null) return;

    final revealedOffset = viewport.getOffsetToReveal(renderObject, 0.0);
    final viewportDimension = _getViewportDimension(viewport);
    if (viewportDimension == null) return;

    // 获取当前滚动偏移
    final scrollableState = Scrollable.maybeOf(_itemKey.currentContext!);
    if (scrollableState == null) return;

    final scrollOffset = scrollableState.position.pixels;
    final itemOffset = revealedOffset.offset;
    final itemSize = renderObject.size.height;

    // 判断是否在 viewport 内（含一定缓冲区）
    final buffer = viewportDimension * 0.1; // 10% 缓冲区
    final isVisible = (itemOffset + itemSize) > (scrollOffset - buffer) &&
        itemOffset < (scrollOffset + viewportDimension + buffer);

    if (_isInViewport != isVisible) {
      setState(() {
        _isInViewport = isVisible;
      });
    }
  }

  /// 获取 viewport 的可视尺寸
  double? _getViewportDimension(RenderAbstractViewport viewport) {
    // 回退：使用屏幕高度作为近似值
    final context = _itemKey.currentContext;
    if (context == null) return null;
    return MediaQuery.maybeOf(context)?.size.height;
  }

  @override
  Widget build(BuildContext context) {
    return KeyedSubtree(
      key: _itemKey,
      child: TickerMode(
        enabled: _isInViewport,
        child: widget.child,
      ),
    );
  }
}

/// 滚动感知的动画暂停 Mixin
///
/// 为 ScrollController 提供滚动状态监听，
/// 在滚动期间通知子组件暂停 viewport 外的动画。
///
/// Requirements: 13.3
///
/// 使用方式：
/// ```dart
/// NotificationListener<ScrollNotification>(
///   onNotification: (notification) {
///     ScrollAnimationPauser.handleNotification(
///       notification,
///       onScrollStart: () => setState(() => _isScrolling = true),
///       onScrollEnd: () => setState(() => _isScrolling = false),
///     );
///     return false;
///   },
///   child: yourListView,
/// )
/// ```
class ScrollAnimationPauser {
  /// 处理滚动通知
  static void handleNotification(
    ScrollNotification notification, {
    required VoidCallback onScrollStart,
    required VoidCallback onScrollEnd,
  }) {
    if (notification is ScrollStartNotification) {
      onScrollStart();
    } else if (notification is ScrollEndNotification) {
      onScrollEnd();
    }
  }
}
