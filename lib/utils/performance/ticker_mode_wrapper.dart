import 'package:flutter/material.dart';

/// TickerMode 包装器
///
/// 当页面变为不可见状态时，自动使用 TickerMode 暂停该页面所有动画 Ticker，
/// 减少不可见页面的 GPU 和 CPU 开销。
///
/// 使用 [Visibility] 检测（通过 [VisibilityDetector] 或路由感知）来判断页面可见性。
/// 当页面不可见时，将 TickerMode.enabled 设为 false，暂停所有子树中的动画。
///
/// Requirements: 13.8
///
/// 使用方式：
/// ```dart
/// TickerModeWrapper(
///   child: YourPageContent(),
/// )
/// ```
///
/// 或在 IndexedStack 中使用：
/// ```dart
/// IndexedStack(
///   index: currentIndex,
///   children: pages.asMap().entries.map((entry) {
///     return TickerModeWrapper(
///       isActive: entry.key == currentIndex,
///       child: entry.value,
///     );
///   }).toList(),
/// )
/// ```
class TickerModeWrapper extends StatelessWidget {
  /// 子组件（页面内容）
  final Widget child;

  /// 当前页面是否处于活跃/可见状态
  ///
  /// 为 false 时，TickerMode 将暂停所有子树中的动画 Ticker
  final bool isActive;

  const TickerModeWrapper({
    super.key,
    required this.child,
    this.isActive = true,
  });

  @override
  Widget build(BuildContext context) {
    return TickerMode(
      enabled: isActive,
      child: child,
    );
  }
}

/// 路由感知的 TickerMode 包装器
///
/// 自动监听路由变化，当页面被其他路由覆盖时暂停动画，
/// 当页面重新可见时恢复动画。适用于使用 Navigator push/pop 的页面。
///
/// Requirements: 13.8
///
/// 使用方式：
/// ```dart
/// RouteAwareTickerMode(
///   child: YourPageContent(),
/// )
/// ```
class RouteAwareTickerMode extends StatefulWidget {
  /// 子组件（页面内容）
  final Widget child;

  const RouteAwareTickerMode({
    super.key,
    required this.child,
  });

  @override
  State<RouteAwareTickerMode> createState() => _RouteAwareTickerModeState();
}

class _RouteAwareTickerModeState extends State<RouteAwareTickerMode>
    with RouteAware {
  /// 页面是否可见
  bool _isVisible = true;

  /// 路由观察者（需要在 MaterialApp 中注册）
  static final RouteObserver<ModalRoute<void>> routeObserver =
      RouteObserver<ModalRoute<void>>();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route != null) {
      routeObserver.subscribe(this, route);
    }
  }

  @override
  void dispose() {
    routeObserver.unsubscribe(this);
    super.dispose();
  }

  /// 当前路由被 push 到前台时调用
  @override
  void didPush() {
    _setVisible(true);
  }

  /// 当前路由从栈顶 pop 回来时调用（上层路由被 pop）
  @override
  void didPopNext() {
    _setVisible(true);
  }

  /// 当前路由被新路由覆盖时调用
  @override
  void didPushNext() {
    _setVisible(false);
  }

  /// 当前路由被 pop 时调用
  @override
  void didPop() {
    _setVisible(false);
  }

  void _setVisible(bool visible) {
    if (_isVisible != visible) {
      setState(() {
        _isVisible = visible;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return TickerMode(
      enabled: _isVisible,
      child: widget.child,
    );
  }
}
