import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'curves.dart';
import 'durations.dart';

/// 页面过渡动画系统
///
/// 提供统一的页面切换动画，支持：
/// - 共享元素过渡动画（Hero-like，时长 250ms）
/// - 滑入+淡入组合动画（时长 250ms）
/// - 动画中断时跳转终态逻辑
///
/// 与 GetX 路由系统兼容，可通过 [LinyuPageTransition.customTransition]
/// 或 [LinyuPageTransition.toGetPageTransition] 集成到 GetPage 路由配置中。
class LinyuPageTransition {
  LinyuPageTransition._();

  /// 共享元素过渡动画的标准时长
  static const Duration sharedElementDuration = LinyuDurations.standard;

  /// 滑入+淡入组合动画的标准时长
  static const Duration slideAndFadeDuration = LinyuDurations.standard;

  /// 创建滑入+淡入组合过渡动画
  ///
  /// 新页面从右侧滑入同时淡入，适用于前后页面不存在共享元素的场景。
  /// 动画时长使用标准时长（250ms），曲线使用 fastOutSlowIn。
  ///
  /// [animation] 路由动画控制器提供的 Animation
  /// [child] 目标页面 Widget
  /// [context] 可选的 BuildContext，用于检测辅助功能设置
  static Widget slideAndFadeTransitionBuilder(
    Animation<double> animation,
    Widget child, {
    BuildContext? context,
  }) {
    // 辅助功能：减弱动态效果时直接显示终态
    if (context != null && MediaQuery.of(context).disableAnimations) {
      return child;
    }

    final curvedAnimation = CurvedAnimation(
      parent: animation,
      curve: LinyuCurves.fastOutSlowIn,
    );

    return FadeTransition(
      opacity: curvedAnimation,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0.3, 0.0),
          end: Offset.zero,
        ).animate(curvedAnimation),
        child: child,
      ),
    );
  }

  /// 创建共享元素过渡动画构建器
  ///
  /// 包裹 Hero 动画的页面过渡效果，使用标准时长（250ms）。
  /// 当前后页面存在相同 Hero tag 的元素时，Flutter 的 Hero 框架
  /// 会自动处理共享元素的飞行动画，此方法提供页面本身的过渡效果。
  ///
  /// [animation] 路由动画控制器提供的 Animation
  /// [child] 目标页面 Widget
  /// [context] 可选的 BuildContext，用于检测辅助功能设置
  static Widget sharedElementTransitionBuilder(
    Animation<double> animation,
    Widget child, {
    BuildContext? context,
  }) {
    // 辅助功能：减弱动态效果时直接显示终态
    if (context != null && MediaQuery.of(context).disableAnimations) {
      return child;
    }

    final curvedAnimation = CurvedAnimation(
      parent: animation,
      curve: LinyuCurves.fastOutSlowIn,
    );

    return FadeTransition(
      opacity: curvedAnimation,
      child: child,
    );
  }

  /// 获取 GetX 兼容的 CustomTransition（滑入+淡入）
  ///
  /// 返回一个 [CustomTransition] 实例，可直接用于 GetPage 的
  /// customTransition 参数。
  static CustomTransition get slideAndFadeCustomTransition =>
      _SlideAndFadeCustomTransition();

  /// 获取 GetX 兼容的 CustomTransition（共享元素）
  ///
  /// 返回一个 [CustomTransition] 实例，可直接用于 GetPage 的
  /// customTransition 参数。配合 Hero widget 使用。
  static CustomTransition get sharedElementCustomTransition =>
      _SharedElementCustomTransition();

  /// 获取 GetX 兼容的过渡时长
  ///
  /// 用于设置 GetPage 的 transitionDuration 参数。
  static Duration get transitionDuration => LinyuDurations.standard;

  /// 创建带有中断处理的 PageRouteBuilder
  ///
  /// 当动画播放过程中用户触发新的交互事件时，立即取消当前动画
  /// 并跳转至动画终态，然后响应新的交互事件。
  ///
  /// [page] 目标页面构建函数
  /// [settings] 路由设置
  /// [useSharedElement] 是否使用共享元素过渡（默认 false，使用滑入+淡入）
  static PageRouteBuilder<T> createRoute<T>({
    required Widget Function() page,
    RouteSettings? settings,
    bool useSharedElement = false,
  }) {
    return PageRouteBuilder<T>(
      settings: settings,
      transitionDuration: LinyuDurations.standard,
      reverseTransitionDuration: LinyuDurations.standard,
      pageBuilder: (context, animation, secondaryAnimation) => page(),
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        if (useSharedElement) {
          return sharedElementTransitionBuilder(
            animation,
            child,
            context: context,
          );
        }
        return slideAndFadeTransitionBuilder(
          animation,
          child,
          context: context,
        );
      },
    );
  }
}

/// GetX 滑入+淡入自定义过渡
///
/// 实现 GetX 的 [CustomTransition] 接口，提供从右侧滑入同时淡入的
/// 页面切换效果。支持动画中断时跳转终态。
class _SlideAndFadeCustomTransition extends CustomTransition {
  @override
  Widget buildTransition(
    BuildContext context,
    Curve? curve,
    Alignment? alignment,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    // 动画中断处理：当动画被 dismiss 时（状态为 dismissed），直接显示终态
    if (animation.status == AnimationStatus.dismissed) {
      return child;
    }

    return LinyuPageTransition.slideAndFadeTransitionBuilder(
      animation,
      child,
      context: context,
    );
  }
}

/// GetX 共享元素自定义过渡
///
/// 实现 GetX 的 [CustomTransition] 接口，提供配合 Hero 动画的
/// 页面切换效果。支持动画中断时跳转终态。
class _SharedElementCustomTransition extends CustomTransition {
  @override
  Widget buildTransition(
    BuildContext context,
    Curve? curve,
    Alignment? alignment,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    // 动画中断处理：当动画被 dismiss 时（状态为 dismissed），直接显示终态
    if (animation.status == AnimationStatus.dismissed) {
      return child;
    }

    return LinyuPageTransition.sharedElementTransitionBuilder(
      animation,
      child,
      context: context,
    );
  }
}

/// 可中断的页面过渡动画 Mixin
///
/// 为页面提供动画中断处理能力。当动画播放过程中用户触发新的交互事件时，
/// 立即取消当前动画并跳转至动画终态，然后响应新的交互事件。
///
/// 使用方式：
/// ```dart
/// class MyPageState extends State<MyPage>
///     with SingleTickerProviderStateMixin, InterruptibleTransitionMixin {
///   @override
///   void initState() {
///     super.initState();
///     initTransitionController();
///   }
/// }
/// ```
mixin InterruptibleTransitionMixin<T extends StatefulWidget> on State<T> {
  AnimationController? _transitionController;

  /// 初始化过渡动画控制器
  ///
  /// [duration] 动画时长，默认使用标准时长（250ms）
  /// [vsync] TickerProvider，需要 State 混入 SingleTickerProviderStateMixin
  void initTransitionController({
    Duration duration = const Duration(milliseconds: 250),
    required TickerProvider vsync,
  }) {
    _transitionController = AnimationController(
      vsync: vsync,
      duration: duration,
    );
  }

  /// 获取当前过渡动画控制器
  AnimationController? get transitionController => _transitionController;

  /// 中断当前动画并跳转至终态
  ///
  /// 当用户在动画播放期间触发新的交互事件时调用此方法。
  /// 动画将立即停止并跳转到终态值（1.0），确保界面处于正确的最终状态。
  void interruptTransition() {
    if (_transitionController != null &&
        _transitionController!.isAnimating) {
      _transitionController!.value = 1.0;
      _transitionController!.stop();
    }
  }

  /// 重置动画到初始状态
  void resetTransition() {
    _transitionController?.reset();
  }

  @override
  void dispose() {
    _transitionController?.dispose();
    super.dispose();
  }
}

/// 共享元素过渡包装器
///
/// 包裹需要参与共享元素过渡动画的 Widget，提供统一的 Hero tag 管理
/// 和动画配置。使用标准时长（250ms）和 fastOutSlowIn 曲线。
///
/// 使用方式：
/// ```dart
/// SharedElementWrapper(
///   tag: 'avatar_${user.id}',
///   child: CircleAvatar(backgroundImage: user.avatar),
/// )
/// ```
class SharedElementWrapper extends StatelessWidget {
  /// Hero 动画的唯一标识
  final String tag;

  /// 被包裹的子组件
  final Widget child;

  /// 是否启用共享元素动画（辅助功能可禁用）
  final bool enabled;

  const SharedElementWrapper({
    super.key,
    required this.tag,
    required this.child,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    // 辅助功能：减弱动态效果时禁用 Hero 动画
    if (!enabled || MediaQuery.of(context).disableAnimations) {
      return child;
    }

    return Hero(
      tag: tag,
      flightShuttleBuilder: (
        flightContext,
        animation,
        flightDirection,
        fromHeroContext,
        toHeroContext,
      ) {
        final curvedAnimation = CurvedAnimation(
          parent: animation,
          curve: LinyuCurves.fastOutSlowIn,
        );

        return AnimatedBuilder(
          animation: curvedAnimation,
          builder: (context, _) {
            return toHeroContext.widget;
          },
        );
      },
      child: child,
    );
  }
}
