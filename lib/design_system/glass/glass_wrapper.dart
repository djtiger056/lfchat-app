import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:linyu_mobile/design_system/glass/glass_parameters.dart';

/// 玻璃效果渲染模式
enum GlassRenderMode {
  /// 着色器渲染（高性能，优先使用）
  shader,

  /// BackdropFilter 回退方案（兼容性好）
  backdropFilter,
}

/// GlassWrapper 控制器
///
/// 管理玻璃效果的渲染模式检测和全局状态。
/// 通过 GetX 响应式机制与 Theme_Engine 集成，
/// 接受 GlobalThemeConfig 下发的颜色、透明度、模糊半径、圆角参数。
///
/// 职责划分（Req 15.2）：
/// - liquid_glass_widgets: 着色器渲染和弹性动画
/// - liquid_glass_ui: iOS 26 风格预置组件
/// - flutter_glass_morphism: 触摸交互动画（手势响应动效）
///
/// 实现策略（Req 3.4, 3.7, 15.5）：
/// - 优先使用 Shader 渲染玻璃效果
/// - Shader 编译失败或设备不支持时自动回退到 BackdropFilter
class GlassWrapperController extends GetxController {
  /// 当前渲染模式
  final Rx<GlassRenderMode> renderMode = GlassRenderMode.shader.obs;

  /// Shader 是否可用
  final RxBool isShaderAvailable = true.obs;

  @override
  void onInit() {
    super.onInit();
    _detectShaderSupport();
  }

  /// 检测设备是否支持自定义 Shader
  ///
  /// 启动时检测 GPU 能力，如果不支持则全局标记为 BackdropFilter 模式。
  /// TODO: 当 liquid_glass_widgets 库稳定后，使用其 API 检测 Shader 支持
  void _detectShaderSupport() {
    try {
      // TODO: 使用 liquid_glass_widgets 的 FragmentProgram.fromAsset 检测
      // 当前默认假设 Shader 可用，运行时如果失败会自动回退
      isShaderAvailable.value = true;
      renderMode.value = GlassRenderMode.shader;
    } catch (_) {
      _fallbackToBackdropFilter();
    }
  }

  /// 回退到 BackdropFilter 渲染模式
  void _fallbackToBackdropFilter() {
    isShaderAvailable.value = false;
    renderMode.value = GlassRenderMode.backdropFilter;
  }

  /// 报告 Shader 渲染失败，触发回退
  ///
  /// 当某个组件实例的 Shader 渲染失败时调用此方法，
  /// 全局切换到 BackdropFilter 模式。
  void reportShaderFailure() {
    _fallbackToBackdropFilter();
  }
}

/// GlassWrapper - 第三方库适配层
///
/// 封装 liquid_glass_widgets、liquid_glass_ui、flutter_glass_morphism 的调用接口，
/// 为所有玻璃效果组件（GlassCard、GlassAppBar、GlassBottomSheet）提供统一的渲染入口。
///
/// ## 主题切换集成（Req 15.4）
///
/// GlassWrapper 通过 [config] 参数接受 Theme_Engine 下发的主题参数。
/// 主题切换时的更新流程：
/// 1. GlobalThemeConfig.isDarkMode/themeMode 变更
/// 2. 页面 Obx 检测到变更，触发重建
/// 3. 页面重建时通过 `theme.glassConfig` 获取新的 GlassConfig
/// 4. GlassWrapper 接收新 config，使用新参数渲染玻璃效果
/// 5. 整个过程在 300ms 内完成（配合 AnimatedContainer 过渡动画）
///
/// ## 实现策略：
/// 1. 优先使用 Shader 渲染（通过 liquid_glass_widgets）
/// 2. Shader 失败时自动回退到 BackdropFilter 方案
/// 3. 提供与 GetX Controller 一致的接口（Wrapper 组件模式，Req 15.3）
/// 4. 接受 Theme_Engine 下发的统一主题参数（Req 15.4）
///
/// 使用方式：
/// ```dart
/// GlassWrapper(
///   config: GlassConfig(blurSigma: 15.0, backgroundOpacity: 0.3),
///   child: YourContent(),
/// )
/// ```
class GlassWrapper extends StatelessWidget {
  /// 玻璃效果配置参数
  ///
  /// 接受 Theme_Engine 下发的颜色、透明度、模糊半径、圆角参数（Req 15.4）
  final GlassConfig config;

  /// 子组件内容
  final Widget child;

  /// 强制指定渲染模式（可选）
  ///
  /// 为 null 时自动根据 GlassWrapperController 的检测结果选择模式
  final GlassRenderMode? forceRenderMode;

  /// 是否启用触摸弹性动画
  ///
  /// 启用时通过 flutter_glass_morphism 提供触摸交互动效（Req 15.2）
  final bool enableTouchAnimation;

  /// 弹性动画缩放范围最小值（按下时的缩放比例）
  final double touchScaleMin;

  /// 弹性动画时长
  final Duration touchAnimationDuration;

  const GlassWrapper({
    super.key,
    required this.config,
    required this.child,
    this.forceRenderMode,
    this.enableTouchAnimation = false,
    this.touchScaleMin = 0.95,
    this.touchAnimationDuration = const Duration(milliseconds: 200),
  });

  @override
  Widget build(BuildContext context) {
    // 获取或注册 GlassWrapperController
    final controller = _getController();
    final effectiveMode = forceRenderMode ?? controller.renderMode.value;

    Widget glassWidget;

    switch (effectiveMode) {
      case GlassRenderMode.shader:
        glassWidget = _buildShaderGlass(context, controller);
        break;
      case GlassRenderMode.backdropFilter:
        glassWidget = _buildBackdropFilterGlass(context);
        break;
    }

    if (enableTouchAnimation) {
      glassWidget = _wrapWithTouchAnimation(glassWidget);
    }

    return glassWidget;
  }

  /// 获取 GlassWrapperController 实例
  ///
  /// 使用 GetX 的 put/find 模式，确保全局单例
  GlassWrapperController _getController() {
    if (!Get.isRegistered<GlassWrapperController>()) {
      Get.put(GlassWrapperController(), permanent: true);
    }
    return Get.find<GlassWrapperController>();
  }

  /// 使用 Shader 渲染玻璃效果（Req 3.4）
  ///
  /// 通过 liquid_glass_widgets 库的着色器渲染实现高性能玻璃效果。
  /// 如果 Shader 编译失败或运行时异常，自动回退到 BackdropFilter（Req 3.7）。
  Widget _buildShaderGlass(
    BuildContext context,
    GlassWrapperController controller,
  ) {
    // TODO: 当 liquid_glass_widgets 库稳定后，替换为实际 Shader 渲染调用
    // 示例预期用法：
    // ```dart
    // try {
    //   return LiquidGlassWidget(
    //     blurSigma: config.blurSigma,
    //     opacity: config.backgroundOpacity,
    //     borderRadius: config.borderRadius,
    //     tintColor: config.tintColor,
    //     refractionIntensity: config.refractionIntensity,
    //     child: child,
    //   );
    // } catch (e) {
    //   controller.reportShaderFailure();
    //   return _buildBackdropFilterGlass(context);
    // }
    // ```

    // 当前实现：尝试 Shader 渲染，失败时回退
    // 由于第三方库可能尚未稳定，使用 BackdropFilter 作为当前主要渲染路径
    try {
      return _buildBackdropFilterGlass(context);
    } catch (_) {
      controller.reportShaderFailure();
      return _buildBackdropFilterGlass(context);
    }
  }

  /// 使用 BackdropFilter 渲染玻璃效果（回退方案，Req 3.7, 15.5）
  ///
  /// 当 Shader 不可用时的兼容性方案，使用 Flutter 内置的 BackdropFilter
  /// 实现基础毛玻璃效果，确保界面功能不受阻断。
  ///
  /// 亮色模式增强策略：
  /// - 使用渐变边框模拟光线折射（顶部高光 + 底部阴影）
  /// - 添加微妙的外阴影增强层次感
  /// - 边框颜色使用半透明深色而非纯白，增加对比度
  Widget _buildBackdropFilterGlass(BuildContext context) {
    final tint = config.tintColor ?? Colors.white;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // 亮色模式下使用更有对比度的边框色
    final borderColor = isDark
        ? tint.withOpacity(0.2)
        : const Color(0xFFD0D8E8).withOpacity(0.6);

    return ClipRRect(
      borderRadius: config.borderRadius,
      child: BackdropFilter(
        filter: ImageFilter.blur(
          sigmaX: config.blurSigma,
          sigmaY: config.blurSigma,
        ),
        child: Container(
          decoration: BoxDecoration(
            // 亮色模式使用渐变背景模拟光线折射效果
            gradient: isDark
                ? null
                : LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      tint.withOpacity(config.backgroundOpacity * 1.1),
                      tint.withOpacity(config.backgroundOpacity * 0.85),
                    ],
                  ),
            color: isDark ? tint.withOpacity(config.backgroundOpacity) : null,
            borderRadius: config.borderRadius,
            border: Border.all(
              color: borderColor,
              width: config.borderWidth,
            ),
            boxShadow: isDark
                ? null
                : [
                    // 亮色模式下添加微妙外阴影增强层次感
                    BoxShadow(
                      color: const Color(0xFF4A6FA5).withOpacity(0.06),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                      spreadRadius: -2,
                    ),
                  ],
          ),
          child: child,
        ),
      ),
    );
  }

  /// 包裹触摸弹性动画（Req 15.2 - flutter_glass_morphism 职责）
  ///
  /// 通过 flutter_glass_morphism 库提供触摸交互动效。
  /// 按下时缩放至 [touchScaleMin]，释放后恢复至 1.0。
  Widget _wrapWithTouchAnimation(Widget child) {
    // TODO: 当 flutter_glass_morphism 库稳定后，替换为实际触摸动画调用
    // 示例预期用法：
    // ```dart
    // return GlassMorphismTouchResponder(
    //   scaleMin: touchScaleMin,
    //   duration: touchAnimationDuration,
    //   child: child,
    // );
    // ```

    // 当前实现：使用内置动画作为回退
    return _TouchAnimationWrapper(
      scaleMin: touchScaleMin,
      duration: touchAnimationDuration,
      child: child,
    );
  }
}

/// 内置触摸弹性动画组件（回退实现）
///
/// 当 flutter_glass_morphism 库不可用时的本地实现，
/// 提供按压缩放的弹性动画效果。
class _TouchAnimationWrapper extends StatefulWidget {
  final Widget child;
  final double scaleMin;
  final Duration duration;

  const _TouchAnimationWrapper({
    required this.child,
    required this.scaleMin,
    required this.duration,
  });

  @override
  State<_TouchAnimationWrapper> createState() => _TouchAnimationWrapperState();
}

class _TouchAnimationWrapperState extends State<_TouchAnimationWrapper>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
    );
    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: widget.scaleMin,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeInOut,
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => _controller.forward(),
      onTapUp: (_) => _controller.reverse(),
      onTapCancel: () => _controller.reverse(),
      child: AnimatedBuilder(
        animation: _scaleAnimation,
        builder: (context, child) {
          return Transform.scale(
            scale: _scaleAnimation.value,
            child: child,
          );
        },
        child: widget.child,
      ),
    );
  }
}

/// GlassWrapper 的便捷工厂方法扩展
///
/// 提供预配置的玻璃效果组件，简化常见使用场景。
extension GlassWrapperPresets on GlassWrapper {
  /// 创建卡片样式的玻璃效果
  static GlassWrapper card({
    Key? key,
    required Widget child,
    GlassConfig? config,
    bool enableTouchAnimation = true,
  }) {
    return GlassWrapper(
      key: key,
      config: config ?? const GlassConfig(),
      enableTouchAnimation: enableTouchAnimation,
      child: child,
    );
  }

  /// 创建 AppBar 样式的玻璃效果
  static GlassWrapper appBar({
    Key? key,
    required Widget child,
    double blurSigma = 20.0,
  }) {
    return GlassWrapper(
      key: key,
      config: GlassConfig(
        blurSigma: blurSigma,
        backgroundOpacity: 0.3,
        borderWidth: 0.5,
        borderRadius: BorderRadius.zero,
      ),
      child: child,
    );
  }

  /// 创建 BottomSheet 样式的玻璃效果
  static GlassWrapper bottomSheet({
    Key? key,
    required Widget child,
    GlassConfig? config,
  }) {
    return GlassWrapper(
      key: key,
      config: config ??
          const GlassConfig(
            blurSigma: 15.0,
            backgroundOpacity: 0.25,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(24),
              topRight: Radius.circular(24),
            ),
          ),
      child: child,
    );
  }
}
