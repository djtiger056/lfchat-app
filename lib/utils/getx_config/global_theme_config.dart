import 'package:flutter/cupertino.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:linyu_mobile/design_system/tokens/colors.dart';
import 'package:linyu_mobile/design_system/glass/glass_parameters.dart';
import 'package:linyu_mobile/design_system/theme/theme_persistence.dart';

/// 全局主题配置 - 主题引擎核心控制器
///
/// 基于 GetX 响应式机制实现主题切换的端到端集成：
///
/// ## 主题切换全流程（Req 1.7, 2.2, 2.3, 2.5）
///
/// 1. **用户触发** → 调用 [toggleDarkMode] 或 [changeThemeMode]
/// 2. **响应式分发** → [isDarkMode] / [themeMode] 为 Rx 变量，变更后 GetX
///    自动通知所有通过 `Obx()` 监听的页面/组件，分发延迟 <100ms（Req 2.3）
/// 3. **颜色过渡动画** → 各页面使用 `AnimatedContainer(duration: 300ms)` 和
///    `AnimatedDefaultTextStyle(duration: 300ms)` 实现平滑颜色过渡（Req 2.2）
/// 4. **玻璃效果适配** → [glassConfig] getter 根据 isDarkMode 自动返回适配后的
///    GlassConfig，GlassWrapper/GlassCard 组件在重建时获取新配置
/// 5. **持久化** → 每次切换后异步写入 SharedPreferences（Req 2.5），
///    写入失败时保持内存状态，下次切换时重试（Req 2.8）
/// 6. **启动恢复** → [onInit] 中调用 [_loadPreference] 从 SharedPreferences
///    恢复上次保存的主题偏好
///
/// ## 4 种主题组合（Req 2.1）
///
/// | isDarkMode | themeMode | 颜色方案 |
/// |------------|-----------|----------|
/// | false      | blue/wechat | LinyuColors.lightBlue |
/// | false      | pink      | LinyuColors.lightPink |
/// | true       | blue/wechat | LinyuColors.darkBlue |
/// | true       | pink      | LinyuColors.darkPink |
///
/// ## 第三方库集成（Req 15.4）
///
/// GlassWrapper/GlassCard 组件通过 [glassConfig] getter 获取当前玻璃效果参数，
/// 主题切换时页面重建会传入新的 GlassConfig，第三方库组件在 300ms 内完成视觉更新。
///
/// ## 页面集成模式
///
/// 所有 16 个页面模块通过以下方式响应主题变更：
/// - 使用 `Obx(() { theme.isDarkMode.value; ... })` 注册响应式依赖
/// - 使用 `AnimatedContainer(duration: 300ms)` 实现颜色过渡
/// - 通过 `theme.colors` getter 获取当前颜色令牌
class GlobalThemeConfig extends GetxController {
  static const List<String> _supportedThemeModes = [
    'blue',
    'pink',
    'wechat',
  ];

  late RxString themeMode = 'wechat'.obs;

  /// 深色模式开关
  late RxBool isDarkMode = false.obs;

  /// 当前颜色令牌集，根据 isDarkMode 和 themeMode 解析
  LinyuColors get colors => _resolveColors();

  /// 当前玻璃效果配置，深色模式下自动适配
  GlassConfig get glassConfig => _resolveGlassConfig();

  /// 切换深色模式
  Future<void> toggleDarkMode() async {
    isDarkMode.value = !isDarkMode.value;
    await _persistPreference();
    update();
  }

  /// 解析当前颜色令牌
  ///
  /// 'pink' 映射到粉色方案，其他（'blue'、'wechat'）映射到蓝色方案
  LinyuColors _resolveColors() {
    if (isDarkMode.value) {
      return themeMode.value == 'pink'
          ? LinyuColors.darkPink
          : LinyuColors.darkBlue;
    }
    return themeMode.value == 'pink'
        ? LinyuColors.lightPink
        : LinyuColors.lightBlue;
  }

  /// 解析当前玻璃效果配置
  ///
  /// 深色模式下通过 adaptForDarkMode() 调整透明度和模糊参数，
  /// 亮色模式下通过 adaptForLightMode() 增强玻璃材质可见度。
  GlassConfig _resolveGlassConfig() {
    const baseConfig = GlassConfig();
    if (isDarkMode.value) {
      return baseConfig.adaptForDarkMode();
    }
    return baseConfig.adaptForLightMode();
  }

  void changeThemeMode(String mode) {
    final targetMode = _supportedThemeModes.contains(mode) ? mode : 'blue';
    if (themeMode.value == targetMode) return;
    themeMode.value = targetMode;
    _persistPreference();
    update();
  }

  /// 持久化主题偏好（themeMode + isDarkMode）
  ///
  /// 写入失败时保持内存状态不变，下次切换时重试（Req 2.8）
  Future<void> _persistPreference() async {
    try {
      // 优先使用 GetX 已注册的 SharedPreferences 实例
      final SharedPreferences prefs;
      if (Get.isRegistered<SharedPreferences>()) {
        prefs = Get.find<SharedPreferences>();
      } else {
        prefs = await SharedPreferences.getInstance();
      }
      final preference = ThemePreference(
        themeMode: themeMode.value,
        isDarkMode: isDarkMode.value,
      );
      await preference.persist(prefs);
    } catch (_) {
      // 写入失败时保持内存状态，下次切换时重试
    }
  }

  /// 加载主题偏好（themeMode + isDarkMode）
  ///
  /// 如果 SharedPreferences 中无已保存值，使用默认偏好（亮色 + wechat）
  /// 如果 themeMode 不在支持列表中，回退到默认值
  Future<void> _loadPreference() async {
    try {
      // 优先使用 GetX 已注册的 SharedPreferences 实例（在 main() 中初始化），
      // 避免额外的异步等待，确保主题偏好在首帧前尽快加载
      final SharedPreferences prefs;
      if (Get.isRegistered<SharedPreferences>()) {
        prefs = Get.find<SharedPreferences>();
      } else {
        prefs = await SharedPreferences.getInstance();
      }
      final preference = ThemePreference.load(prefs);
      // 验证 themeMode 在支持列表中
      if (_supportedThemeModes.contains(preference.themeMode)) {
        themeMode.value = preference.themeMode;
      }
      isDarkMode.value = preference.isDarkMode;
      update();
    } catch (_) {
      // 读取失败时使用默认值（已在字段初始化中设置）
    }
  }

  @override
  void onInit() {
    super.onInit();
    _loadPreference();
  }

  bool get isWechat => themeMode.value == 'wechat';

  String get assetThemeMode => themeMode.value;

  //主题色
  Color get primaryColor {
    switch (themeMode.value) {
      case 'blue':
        return const Color(0xFF4C9BFF);
      case 'pink':
        return const Color(0xFFFFA0CF);
      case 'wechat':
        return const Color(0xFF4C9BFF);
      default:
        return const Color(0xFF4C9BFF);
    }
  }

  Color get boldColor {
    switch (themeMode.value) {
      case 'blue':
        return const Color(0xFF0060D9);
      case 'pink':
        return const Color(0xFFFF53A8);
      case 'wechat':
        return const Color(0xFF2B7DE9);
      default:
        return const Color(0xFF0060D9);
    }
  }

  Color get minorColor {
    switch (themeMode.value) {
      case 'blue':
        return const Color(0xFFDFF4FF);
      case 'pink':
        return const Color(0xFFFBEBFF);
      case 'wechat':
        return const Color(0xFFE8F2FF);
      default:
        return const Color(0xFFDFF4FF);
    }
  }

  Color get qrColor {
    switch (themeMode.value) {
      case 'blue':
        return const Color(0xFFA0D9F6);
      case 'pink':
        return const Color(0xFFF5CFFF);
      case 'wechat':
        return const Color(0xFF7FBFFF);
      default:
        return const Color(0xFFA0D9F6);
    }
  }

  //搜索框背景色
  Color get searchBarColor {
    if (isDarkMode.value) {
      return const Color(0xFF2A2A2A);
    }
    switch (themeMode.value) {
      case 'blue':
        return const Color(0xFFE3ECFF);
      case 'pink':
        return const Color(0xFFFBEDFF);
      case 'wechat':
        return const Color(0xFFF0F4F8);
      default:
        return const Color(0xFFE3ECFF);
    }
  }

  Color get backgroundColor {
    if (isDarkMode.value) {
      return const Color(0xFF121212);
    }
    switch (themeMode.value) {
      case 'wechat':
        return const Color(0xFFF5F7FA);
      default:
        return const Color(0xFFF9FBFF);
    }
  }

  Color get panelBackgroundColor {
    if (isDarkMode.value) {
      return const Color(0xFF1E1E1E);
    }
    switch (themeMode.value) {
      case 'wechat':
        return const Color(0xFFF5F7FA);
      default:
        return const Color(0xFFEDF2F9);
    }
  }

  Color get navigationBarColor {
    if (isDarkMode.value) {
      return const Color(0xFF1E1E1E);
    }
    switch (themeMode.value) {
      case 'wechat':
        return const Color(0xFFF5F7FA);
      default:
        return const Color(0xFFEDF2F9);
    }
  }

  Color get dividerColor {
    if (isDarkMode.value) {
      return const Color(0xFF3A3A3A);
    }
    switch (themeMode.value) {
      case 'wechat':
        return const Color(0xFFF0F2F5);
      default:
        return const Color(0xFFE5EAF0);
    }
  }

  Color get chatBubbleSent {
    switch (themeMode.value) {
      case 'wechat':
        return const Color(0xFF4C9BFF);
      default:
        return primaryColor;
    }
  }

  Color get chatBubbleReceived {
    if (isDarkMode.value) {
      return const Color(0xFF2A2A2A);
    }
    return const Color(0xFFFFFFFF);
  }

  Color get chatBubbleSentTextColor {
    switch (themeMode.value) {
      case 'wechat':
        return const Color(0xFFFFFFFF);
      default:
        return const Color(0xFFFFFFFF);
    }
  }

  double get chatBubbleRadius {
    switch (themeMode.value) {
      case 'wechat':
        return 16;
      default:
        return 14;
    }
  }

  double get toolButtonRadius {
    switch (themeMode.value) {
      case 'wechat':
        return 12;
      default:
        return 15;
    }
  }

  double get searchBoxRadius {
    switch (themeMode.value) {
      case 'wechat':
        return 12;
      default:
        return 10;
    }
  }

  double get popupMenuRadius {
    switch (themeMode.value) {
      case 'wechat':
        return 12;
      default:
        return 5;
    }
  }

  double get pageHorizontalPadding {
    switch (themeMode.value) {
      case 'wechat':
        return 16;
      default:
        return 16;
    }
  }

  double get pageVerticalPadding {
    switch (themeMode.value) {
      case 'wechat':
        return 6;
      default:
        return 8;
    }
  }

  double get listItemHorizontalPadding {
    switch (themeMode.value) {
      case 'wechat':
        return 16;
      default:
        return 12;
    }
  }

  double get listItemVerticalPadding {
    switch (themeMode.value) {
      case 'wechat':
        return 12;
      default:
        return 10;
    }
  }

  double get sectionTitleFontSize {
    switch (themeMode.value) {
      case 'wechat':
        return 12;
      default:
        return 12;
    }
  }

  double get titleLargeFontSize {
    switch (themeMode.value) {
      case 'wechat':
        return 17;
      default:
        return 20;
    }
  }

  double get titleFontSize {
    switch (themeMode.value) {
      case 'wechat':
        return 16;
      default:
        return 16;
    }
  }

  double get bodyFontSize {
    switch (themeMode.value) {
      case 'wechat':
        return 14;
      default:
        return 14;
    }
  }

  double get secondaryFontSize {
    switch (themeMode.value) {
      case 'wechat':
        return 13;
      default:
        return 13;
    }
  }

  double get captionFontSize {
    switch (themeMode.value) {
      case 'wechat':
        return 12;
      default:
        return 12;
    }
  }

  double get tinyFontSize {
    switch (themeMode.value) {
      case 'wechat':
        return 10;
      default:
        return 10;
    }
  }

  Duration get motionDurationFast {
    switch (themeMode.value) {
      case 'wechat':
        return const Duration(milliseconds: 160);
      default:
        return const Duration(milliseconds: 180);
    }
  }

  Duration get motionDurationMedium {
    switch (themeMode.value) {
      case 'wechat':
        return const Duration(milliseconds: 220);
      default:
        return const Duration(milliseconds: 240);
    }
  }

  Duration get motionDurationPanel {
    switch (themeMode.value) {
      case 'wechat':
        return const Duration(milliseconds: 200);
      default:
        return const Duration(milliseconds: 220);
    }
  }

  Curve get motionCurveEnter {
    return Curves.easeOutCubic;
  }

  Curve get motionCurveExit {
    return Curves.easeInCubic;
  }

  Curve get motionCurveStandard {
    return Curves.easeOut;
  }

  Color get errorColor {
    return const Color(0xFFFF4C4C);
  }

  // 卡片圆角
  double get cardRadius {
    switch (themeMode.value) {
      case 'wechat':
        return 16;
      default:
        return 10;
    }
  }

  // 头像圆角（统一使用圆角矩形）
  double avatarRadiusFor(double size) {
    switch (themeMode.value) {
      case 'wechat':
        return (size * 0.25).clamp(6.0, 16.0);
      default:
        return size / 2;
    }
  }

  // 语音气泡最小宽度
  double get voiceBubbleMinWidth {
    return 80;
  }

  // 语音气泡最大宽度
  double get voiceBubbleMaxWidth {
    return 200;
  }

  // 语音气泡每秒增加宽度
  double get voiceBubbleWidthPerSecond {
    return 4;
  }
}
