import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

/// 全局导航节流工具
///
/// 防止用户快速连续点击导致多次页面跳转，避免路由栈混乱。
/// 类似微信/QQ的点击保护机制。
///
/// 使用方式：
/// ```dart
/// // 替代直接调用 Get.toNamed(...)
/// NavigationThrottle.toNamed('/chat_frame', arguments: {'chatInfo': info});
/// ```
class NavigationThrottle {
  NavigationThrottle._();

  /// 节流保护时间（毫秒）
  static const int _throttleDuration = 500;

  /// 上次导航的时间戳
  static int _lastNavigationTime = 0;

  /// 是否正在导航中（等待页面返回）
  static bool _isNavigating = false;

  /// 判断当前是否可以进行导航
  static bool get canNavigate {
    if (_isNavigating) return false;
    final now = DateTime.now().millisecondsSinceEpoch;
    return (now - _lastNavigationTime) > _throttleDuration;
  }

  /// 节流版 Get.toNamed
  ///
  /// 返回目标页面的返回值（与 Get.toNamed 一致），
  /// 如果被节流拦截则返回 null。
  static Future<T?>? toNamed<T>(
    String page, {
    dynamic arguments,
    int? id,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
  }) {
    if (!canNavigate) {
      if (kDebugMode) {
        print('[NavigationThrottle] 导航被节流拦截: $page');
      }
      return null;
    }

    _lastNavigationTime = DateTime.now().millisecondsSinceEpoch;
    _isNavigating = true;

    final future = Get.toNamed<T>(
      page,
      arguments: arguments,
      id: id,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
    );

    // 导航完成后（页面返回）重置状态
    future?.then((_) {
      _isNavigating = false;
    }).catchError((e) {
      _isNavigating = false;
      if (kDebugMode) print('[NavigationThrottle] 导航异常: $e');
    });

    return future;
  }

  /// 节流版 Get.offNamed（替换当前页面）
  static Future<T?>? offNamed<T>(
    String page, {
    dynamic arguments,
    int? id,
    Map<String, String>? parameters,
  }) {
    if (!canNavigate) {
      if (kDebugMode) {
        print('[NavigationThrottle] 导航被节流拦截: $page');
      }
      return null;
    }

    _lastNavigationTime = DateTime.now().millisecondsSinceEpoch;
    // offNamed 不需要等待返回，因为当前页面会被销毁
    return Get.offNamed<T>(
      page,
      arguments: arguments,
      id: id,
      parameters: parameters,
    );
  }

  /// 节流版 Get.offAllNamed（清空路由栈并跳转）
  static Future<T?>? offAllNamed<T>(
    String page, {
    dynamic arguments,
    int? id,
    Map<String, String>? parameters,
  }) {
    if (!canNavigate) {
      if (kDebugMode) {
        print('[NavigationThrottle] 导航被节流拦截: $page');
      }
      return null;
    }

    _lastNavigationTime = DateTime.now().millisecondsSinceEpoch;
    return Get.offAllNamed<T>(
      page,
      arguments: arguments,
      id: id,
      parameters: parameters,
    );
  }

  /// 手动重置导航状态
  ///
  /// 在某些异常情况下（如导航被中断），可以手动调用此方法重置。
  static void reset() {
    _isNavigating = false;
    _lastNavigationTime = 0;
  }
}
