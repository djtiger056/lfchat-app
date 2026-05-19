# Design Document: UI Modernization

## Overview

本设计文档描述林语IM移动端应用的全面UI现代化方案，采用液态玻璃（Liquid Glass）设计语言和Telegram风格交互体验。设计基于现有GetX架构，通过引入 `liquid_glass_widgets`、`liquid_glass_ui`、`flutter_glass_morphism` 三个第三方库，为16个页面模块和26个可复用组件提供统一的视觉升级。

### 设计目标

- 建立统一的液态玻璃设计令牌系统，支持亮色/深色模式
- 封装高性能玻璃效果组件层，使用Shader渲染替代BackdropFilter
- 构建弹性动画系统，确保60fps流畅体验
- 逐页面模块化升级，保持现有GetX架构不变
- 自适应性能降级策略，兼容低端设备

### 技术决策

| 决策 | 选择 | 理由 |
|------|------|------|
| 状态管理 | 保持GetX | 现有架构成熟，16个页面已深度集成 |
| 玻璃渲染 | Shader优先，BackdropFilter回退 | Shader性能更优，回退保证兼容性 |
| 动画库 | liquid_glass_widgets弹性动画 | 提供iOS 26风格弹性效果 |
| 主题分发 | GetX Rx响应式 | 与现有GlobalThemeConfig一致 |
| 性能监控 | 扩展现有PerformanceSampler | 已有基础设施，增量扩展 |

## Architecture

### 整体架构图

```mermaid
graph TB
    subgraph "Design System Layer"
        DT[Design Tokens<br/>颜色/排版/间距/圆角/阴影]
        GP[Glass Parameters<br/>模糊/透明度/折射]
        AC[Animation Curves<br/>弹性/缓动/阻尼]
    end

    subgraph "Theme Engine"
        TE[GlobalThemeConfig<br/>扩展版]
        TM[ThemeMode Manager<br/>亮色/深色]
        TP[Theme Persistence<br/>SharedPreferences]
    end

    subgraph "Glass Layer"
        GC[GlassCard]
        GAB[GlassAppBar]
        GBS[GlassBottomSheet]
        GW[GlassWrapper<br/>第三方库适配]
    end

    subgraph "Animation System"
        AM[AnimationManager]
        SA[StaggeredAnimator]
        PA[PressAnimator]
        TA[TransitionAnimator]
    end

    subgraph "Performance Layer"
        PS[PerformanceSampler<br/>扩展版]
        JD[JankDetector]
        AD[AdaptiveDegrader]
    end

    subgraph "Page Modules"
        NV[Navigation Shell]
        LG[Login Page]
        CL[Chat List]
        CF[Chat Frame]
        CT[Contacts]
        DC[Discover]
        MN[Mine]
        VC[Video Chat]
    end

    DT --> TE
    GP --> TE
    AC --> AM
    TE --> GC
    TE --> GAB
    TE --> GBS
    TE --> GW
    AM --> NV
    AM --> LG
    AM --> CL
    AM --> CF
    GC --> NV
    GC --> CL
    GC --> CF
    GAB --> CT
    GBS --> CF
    PS --> JD
    JD --> AD
    AD --> GC
    AD --> GAB
    TM --> TP
```

### 目录结构

```
lib/
├── design_system/
│   ├── tokens/
│   │   ├── colors.dart          # 颜色令牌（亮色/深色）
│   │   ├── typography.dart      # 排版规范
│   │   ├── spacing.dart         # 间距系统
│   │   ├── radius.dart          # 圆角规范
│   │   └── shadows.dart         # 阴影层级
│   ├── glass/
│   │   ├── glass_parameters.dart # 玻璃效果参数
│   │   ├── glass_card.dart       # GlassCard组件
│   │   ├── glass_app_bar.dart    # GlassAppBar组件
│   │   ├── glass_bottom_sheet.dart # GlassBottomSheet组件
│   │   └── glass_wrapper.dart    # 第三方库Wrapper
│   ├── animation/
│   │   ├── curves.dart           # 标准动画曲线
│   │   ├── durations.dart        # 标准动画时长
│   │   ├── staggered_animator.dart # 交错动画
│   │   ├── press_animator.dart   # 按压动画
│   │   └── transition_animator.dart # 页面过渡
│   └── theme/
│       ├── theme_config.dart     # 扩展的GlobalThemeConfig
│       └── theme_persistence.dart # 主题持久化
├── components/                   # 现有组件（升级）
├── pages/                        # 现有页面（升级）
└── utils/
    └── performance/
        ├── performance_sampler.dart # 扩展版
        ├── jank_detector.dart       # 卡顿检测
        └── adaptive_degrader.dart   # 自适应降级
```


## Components and Interfaces

### 1. Design Tokens（设计令牌）

```dart
/// 颜色令牌 - 支持亮色/深色模式
class LinyuColors {
  // 主色
  final Color primary;
  final Color primaryVariant;
  // 辅色
  final Color secondary;
  final Color secondaryVariant;
  // 表面色
  final Color surface;
  final Color surfaceVariant;
  final Color background;
  // 文字色
  final Color onPrimary;
  final Color onSurface;
  final Color onSurfaceVariant;
  final Color textSecondary;
  // 边框色
  final Color border;
  final Color borderVariant;
  // 阴影色
  final Color shadow;
  final Color shadowVariant;

  const LinyuColors({...});

  /// 亮色模式 - 蓝色主色调
  static const lightBlue = LinyuColors(...);
  /// 亮色模式 - 粉色主色调
  static const lightPink = LinyuColors(...);
  /// 深色模式 - 蓝色主色调
  static const darkBlue = LinyuColors(...);
  /// 深色模式 - 粉色主色调
  static const darkPink = LinyuColors(...);
}

/// 间距系统 - 4px基础单位
class LinyuSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double base = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double xxl = 32;
  static const double xxxl = 40;
  static const double huge = 48;
}

/// 圆角规范
class LinyuRadius {
  static const double small = 8;
  static const double medium = 12;
  static const double large = 16;
  static const double extraLarge = 24;
  static const double full = 9999;
}

/// 阴影层级
class LinyuShadows {
  static const none = <BoxShadow>[];       // elevation 0
  static const low = [...];                 // elevation 2
  static const medium = [...];              // elevation 4
  static const high = [...];                // elevation 8
}
```

### 2. Glass Parameters（玻璃效果参数）

```dart
/// 液态玻璃效果配置
class GlassConfig {
  final double blurSigma;       // 5.0 - 30.0, 默认 10.0
  final double backgroundOpacity; // 0.05 - 0.40, 默认 0.2
  final double borderWidth;     // 0.5 - 2.0, 默认 1.0
  final double refractionIntensity; // 0.0 - 1.0, 默认 0.3
  final Color? tintColor;
  final BorderRadius borderRadius;

  const GlassConfig({
    this.blurSigma = 10.0,
    this.backgroundOpacity = 0.2,
    this.borderWidth = 1.0,
    this.refractionIntensity = 0.3,
    this.tintColor,
    this.borderRadius = const BorderRadius.all(Radius.circular(12)),
  });

  /// 验证参数在有效范围内
  bool get isValid =>
      blurSigma >= 5.0 && blurSigma <= 30.0 &&
      backgroundOpacity >= 0.05 && backgroundOpacity <= 0.40 &&
      borderWidth >= 0.5 && borderWidth <= 2.0 &&
      refractionIntensity >= 0.0 && refractionIntensity <= 1.0;

  /// 深色模式适配
  GlassConfig adaptForDarkMode() => copyWith(
    backgroundOpacity: (backgroundOpacity * 0.7).clamp(0.05, 0.40),
    blurSigma: (blurSigma * 1.2).clamp(5.0, 30.0),
  );
}
```

### 3. GlassCard 组件

```dart
/// 液态玻璃卡片组件
class GlassCard extends StatelessWidget {
  final Widget child;
  final GlassConfig config;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final VoidCallback? onTap;

  const GlassCard({
    required this.child,
    this.config = const GlassConfig(),
    this.padding,
    this.margin,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    // 1. 尝试使用 Shader 渲染
    // 2. 失败时回退到 BackdropFilter
    // 3. 触摸时通过 liquid_glass_widgets 播放弹性动画
  }
}
```

### 4. GlassAppBar 组件

```dart
/// 液态玻璃AppBar - 滚动响应式模糊
class GlassAppBar extends StatelessWidget implements PreferredSizeWidget {
  final Widget? title;
  final List<Widget>? actions;
  final double minBlurSigma; // 0.0
  final double maxBlurSigma; // 20.0
  final ScrollController scrollController;

  /// 根据滚动偏移量线性插值计算当前模糊值
  double _computeBlur(double scrollOffset, double maxScroll) {
    final t = (scrollOffset / maxScroll).clamp(0.0, 1.0);
    return lerpDouble(minBlurSigma, maxBlurSigma, t)!;
  }
}
```

### 5. Theme Engine（主题引擎扩展）

```dart
/// 扩展的全局主题配置
class GlobalThemeConfig extends GetxController {
  // 现有字段保持不变
  late RxString themeMode = 'wechat'.obs;

  // 新增：亮色/深色模式
  late RxBool isDarkMode = false.obs;

  // 新增：当前颜色令牌集
  LinyuColors get colors => _resolveColors();

  // 新增：当前玻璃配置
  GlassConfig get glassConfig => _resolveGlassConfig();

  /// 切换深色模式
  Future<void> toggleDarkMode() async {
    isDarkMode.value = !isDarkMode.value;
    await _persistPreference();
    update();
  }

  /// 持久化主题偏好
  Future<void> _persistPreference() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('isDarkMode', isDarkMode.value);
      await prefs.setString('themeMode', themeMode.value);
    } catch (_) {
      // 写入失败时保持内存状态，下次切换时重试
    }
  }

  /// 加载主题偏好
  Future<void> _loadPreference() async {
    final prefs = await SharedPreferences.getInstance();
    isDarkMode.value = prefs.getBool('isDarkMode') ?? false;
    themeMode.value = prefs.getString('themeMode') ?? 'wechat';
  }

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
}
```

### 6. Animation System（动画系统）

```dart
/// 标准动画曲线
class LinyuCurves {
  static const Curve spring = _SpringCurve();
  static const Curve easeInOut = Curves.easeInOut;
  static const Curve fastOutSlowIn = Curves.fastOutSlowIn;
  static const Curve damped = _DampedCurve();
}

/// 标准动画时长
class LinyuDurations {
  static const Duration fast = Duration(milliseconds: 150);
  static const Duration standard = Duration(milliseconds: 250);
  static const Duration slow = Duration(milliseconds: 400);
  static const Duration emphasis = Duration(milliseconds: 600);

  /// 辅助功能：减弱动态效果时返回零时长
  static Duration resolve(Duration base, BuildContext context) {
    if (MediaQuery.of(context).disableAnimations) {
      return Duration.zero;
    }
    return base;
  }
}

/// 交错入场动画控制器
class StaggeredAnimator {
  final int itemCount;
  final Duration itemDelay; // 30-50ms
  final Duration itemDuration;
  final Curve curve;

  /// 计算第n项的延迟
  Duration delayFor(int index) => itemDelay * index;
}

/// 按压动画Mixin
mixin PressAnimationMixin<T extends StatefulWidget> on State<T>,
    SingleTickerProviderStateMixin<T> {
  late AnimationController _pressController;
  late Animation<double> _scaleAnimation;

  void initPressAnimation({double minScale = 0.97}) {
    _pressController = AnimationController(
      vsync: this,
      duration: LinyuDurations.fast,
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: minScale)
        .animate(CurvedAnimation(
          parent: _pressController,
          curve: LinyuCurves.easeInOut,
        ));
  }
}
```

### 7. Performance Layer（性能层）

```dart
/// 卡顿检测器
class JankDetector {
  static const int _jankThresholdMs = 18;
  static const int _consecutiveJankThreshold = 5;
  static const Duration _recoveryWindow = Duration(seconds: 3);

  int _consecutiveJankFrames = 0;
  DateTime? _lastJankTime;
  bool _isDegraded = false;

  /// 报告帧渲染时间
  void reportFrameTime(Duration frameTime) {
    if (frameTime.inMilliseconds > _jankThresholdMs) {
      _consecutiveJankFrames++;
      _lastJankTime = DateTime.now();
      if (_consecutiveJankFrames >= _consecutiveJankThreshold && !_isDegraded) {
        _triggerDegradation();
      }
    } else {
      _consecutiveJankFrames = 0;
      _checkRecovery();
    }
  }

  void _triggerDegradation() { ... }
  void _checkRecovery() { ... }
}

/// 自适应降级器
class AdaptiveDegrader extends GetxController {
  final RxBool isDegraded = false.obs;

  /// 降级：模糊半径减半，关闭动态模糊动画
  GlassConfig degrade(GlassConfig config) => config.copyWith(
    blurSigma: config.blurSigma * 0.5,
    refractionIntensity: 0.0,
  );
}
```

### 8. Navigation Shell（导航栏）

```dart
/// 现代化底部导航栏
class NavigationShell extends StatelessWidget {
  // 保持现有浮动式设计
  // 升级点：
  // - 使用GlassCard替代手动BackdropFilter
  // - 添加选中指示器滑动动画
  // - 弹性缩放选中图标
  // - 深色模式自适应
  // - 未读角标弹性出现动画
}
```


## Data Models

### 主题偏好数据模型

```dart
/// 持久化到SharedPreferences的主题偏好
class ThemePreference {
  final String themeMode;   // 'blue' | 'pink' | 'wechat'
  final bool isDarkMode;    // true = 深色模式

  const ThemePreference({
    required this.themeMode,
    required this.isDarkMode,
  });

  /// 默认偏好（首次启动）
  static const defaultPreference = ThemePreference(
    themeMode: 'wechat',
    isDarkMode: false,
  );

  /// 序列化到SharedPreferences
  Future<bool> persist(SharedPreferences prefs) async {
    final r1 = await prefs.setString('themeMode', themeMode);
    final r2 = await prefs.setBool('isDarkMode', isDarkMode);
    return r1 && r2;
  }

  /// 从SharedPreferences反序列化
  static ThemePreference load(SharedPreferences prefs) {
    return ThemePreference(
      themeMode: prefs.getString('themeMode') ?? 'wechat',
      isDarkMode: prefs.getBool('isDarkMode') ?? false,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is ThemePreference &&
      other.themeMode == themeMode &&
      other.isDarkMode == isDarkMode;

  @override
  int get hashCode => Object.hash(themeMode, isDarkMode);
}
```

### 玻璃效果状态模型

```dart
/// 玻璃效果运行时状态
class GlassState {
  final GlassConfig config;
  final bool isShaderAvailable;
  final bool isDegraded;
  final double currentBlurSigma; // 实际渲染的模糊值（可能被降级）

  const GlassState({
    required this.config,
    this.isShaderAvailable = true,
    this.isDegraded = false,
    required this.currentBlurSigma,
  });

  /// 计算实际渲染参数
  double get effectiveBlur => isDegraded
      ? config.blurSigma * 0.5
      : config.blurSigma;
}
```

### 动画状态模型

```dart
/// 动画系统全局状态
class AnimationState {
  final bool reduceMotionEnabled;  // 系统辅助功能
  final bool isAnimating;          // 当前是否有动画播放中

  Duration resolveDuration(Duration base) =>
      reduceMotionEnabled ? Duration.zero : base;

  Curve resolveCurve(Curve base) =>
      reduceMotionEnabled ? Curves.linear : base;
}
```

### 性能监控数据模型

```dart
/// 性能采样数据
class PerformanceMetrics {
  final List<Duration> frameTimes;  // 最近N帧的渲染时间
  final int jankFrameCount;         // 卡顿帧计数
  final bool isDegraded;            // 是否已降级
  final DateTime? lastJankTime;     // 最后一次卡顿时间

  /// 计算平均帧率
  double get averageFps {
    if (frameTimes.isEmpty) return 60.0;
    final avgMs = frameTimes.map((d) => d.inMicroseconds)
        .reduce((a, b) => a + b) / frameTimes.length / 1000;
    return 1000 / avgMs;
  }

  /// 卡顿帧占比
  double get jankRatio => frameTimes.isEmpty
      ? 0.0
      : frameTimes.where((d) => d.inMilliseconds > 18).length / frameTimes.length;
}
```

## Correctness Properties

*A property is a characteristic or behavior that should hold true across all valid executions of a system — essentially, a formal statement about what the system should do. Properties serve as the bridge between human-readable specifications and machine-verifiable correctness guarantees.*

### Property 1: Spacing system base unit invariant

*For any* spacing value defined in the LinyuSpacing system, the value SHALL be a positive multiple of 4 (the base unit), ensuring consistent visual rhythm across all components.

**Validates: Requirements 1.3**

### Property 2: Glass parameters range validity

*For any* GlassConfig instance created through the design system's factory methods, all parameters SHALL fall within their specified valid ranges: blurSigma in [5.0, 30.0], backgroundOpacity in [0.05, 0.40], borderWidth in [0.5, 2.0], and refractionIntensity in [0.0, 1.0].

**Validates: Requirements 1.5**

### Property 3: Theme switch token resolution completeness

*For any* valid theme mode transition (between light-blue, light-pink, dark-blue, dark-pink), after the switch completes, every color token in the design system SHALL resolve to a non-null Color value belonging to the target mode, and no token SHALL retain the previous mode's value.

**Validates: Requirements 1.7, 2.1**

### Property 4: Dark mode text contrast ratio

*For any* text color and background color pair defined in the dark mode color scheme, the WCAG 2.1 contrast ratio (computed as (L1 + 0.05) / (L2 + 0.05) where L1 is the lighter relative luminance) SHALL be at least 4.5:1.

**Validates: Requirements 2.4**

### Property 5: Theme preference persistence round-trip

*For any* valid ThemePreference (themeMode ∈ {'blue', 'pink', 'wechat'} and isDarkMode ∈ {true, false}), persisting the preference to SharedPreferences and then loading it back SHALL produce an identical ThemePreference object.

**Validates: Requirements 2.5**

### Property 6: Glass layer dark mode contrast

*For any* GlassConfig applied in dark mode, the effective visual contrast between the glass layer (computed from backgroundOpacity and tintColor) and the underlying dark background SHALL be at least 1.5:1.

**Validates: Requirements 2.6**

### Property 7: GlassAppBar blur linear interpolation

*For any* scroll offset value in [0, maxScroll], the GlassAppBar's computed blur sigma SHALL equal the linear interpolation `minBlurSigma + (maxBlurSigma - minBlurSigma) * (offset / maxScroll)`, clamped to [minBlurSigma, maxBlurSigma].

**Validates: Requirements 3.2**

### Property 8: Reduce-motion accessibility compliance

*For any* animation in the system, when the platform's "reduce motion" accessibility setting is enabled, the resolved animation duration SHALL be Duration.zero (0ms), and the widget SHALL immediately reach its final state without intermediate frames.

**Validates: Requirements 4.7, 4.10**

### Property 9: Glass components theme mode rendering

*For any* glass component (GlassCard, GlassAppBar, GlassBottomSheet) and *for any* supported theme mode (wechat, blue, pink in both light and dark variants), the component SHALL render without throwing exceptions and SHALL apply color values from the corresponding theme mode's token set.

**Validates: Requirements 12.7**

## Error Handling

### 着色器编译失败

| 场景 | 检测方式 | 处理策略 |
|------|----------|----------|
| Shader编译失败 | try-catch包裹FragmentProgram.fromAsset | 回退到BackdropFilter方案 |
| 设备不支持自定义Shader | 启动时检测GPU能力 | 全局标记，所有Glass组件使用BackdropFilter |
| Shader运行时异常 | ErrorWidget.builder捕获 | 该组件实例回退，不影响其他组件 |

### 主题持久化失败

| 场景 | 检测方式 | 处理策略 |
|------|----------|----------|
| SharedPreferences写入失败 | await返回false或抛异常 | 保持内存状态，下次切换时重试 |
| SharedPreferences读取失败 | try-catch | 使用默认偏好（亮色+蓝色） |
| 数据格式损坏 | 值不在合法枚举范围内 | 忽略损坏数据，使用默认值 |

### 性能降级与恢复

```mermaid
stateDiagram-v2
    [*] --> Normal
    Normal --> Degraded: 连续5帧Jank
    Degraded --> Normal: 连续3秒无Jank
    Degraded --> Degraded: 仍有Jank

    state Normal {
        [*] --> FullGlass
        FullGlass: 完整玻璃效果
        FullGlass: blur=config.blurSigma
        FullGlass: refraction=config.refractionIntensity
    }

    state Degraded {
        [*] --> ReducedGlass
        ReducedGlass: 降级玻璃效果
        ReducedGlass: blur=config.blurSigma*0.5
        ReducedGlass: refraction=0.0
        ReducedGlass: 关闭动态模糊动画
    }
```

### 第三方库兼容性

| 场景 | 检测方式 | 处理策略 |
|------|----------|----------|
| 库与GetX冲突 | 编译错误/运行时异常 | Wrapper组件模式适配 |
| 库在目标Flutter SDK下编译失败 | CI构建检测 | 回退到本地BackdropFilter实现 |
| 库API变更（版本升级） | 精确版本锁定 | 升级前全量回归测试 |

### 图片/文件加载失败

| 场景 | 检测方式 | 处理策略 |
|------|----------|----------|
| 用户头像加载失败 | CachedNetworkImage errorWidget | 显示默认占位头像 |
| 朋友圈缩略图加载失败 | Image.network onError | 显示默认占位图 |
| 文件上传失败 | Dio异常捕获 | 显示失败图标+重试入口 |

## Testing Strategy

### 测试分层

```
┌─────────────────────────────────────────┐
│  Integration Tests (集成测试)            │
│  - 完整页面渲染验证                       │
│  - 主题切换端到端流程                     │
│  - 性能基准测试                          │
├─────────────────────────────────────────┤
│  Widget Tests (组件测试)                  │
│  - GlassCard/GlassAppBar渲染             │
│  - 动画播放验证                          │
│  - 深色模式适配                          │
│  - 交互反馈（按压、滑动）                 │
├─────────────────────────────────────────┤
│  Property-Based Tests (属性测试)          │
│  - 设计令牌约束验证                       │
│  - 主题偏好持久化round-trip              │
│  - 对比度计算验证                        │
│  - 线性插值正确性                        │
├─────────────────────────────────────────┤
│  Unit Tests (单元测试)                    │
│  - 颜色令牌值正确性                       │
│  - 动画曲线/时长定义                      │
│  - JankDetector状态机逻辑                │
│  - AdaptiveDegrader降级/恢复逻辑         │
└─────────────────────────────────────────┘
```

### Property-Based Testing 配置

- **库选择**: `dart_quickcheck`（Dart生态PBT库）或 `glados`
- **最小迭代次数**: 100次/属性
- **标签格式**: `Feature: ui-modernization, Property {N}: {property_text}`

每个正确性属性对应一个独立的property-based test：

| Property | 测试策略 | 生成器 |
|----------|----------|--------|
| P1: Spacing base unit | 枚举所有spacing值，验证 % 4 == 0 | 枚举（有限集） |
| P2: Glass params range | 随机GlassConfig，验证isValid | 自定义GlassConfig生成器 |
| P3: Theme token resolution | 随机主题组合，验证所有token非null | 枚举4种组合 × 所有token |
| P4: Dark mode contrast | 随机取深色模式下的文字/背景对，计算对比度 | 从darkBlue/darkPink中随机取对 |
| P5: Theme persistence round-trip | 随机ThemePreference，persist→load | themeMode + isDarkMode生成器 |
| P6: Glass dark mode contrast | 随机GlassConfig + 深色背景，计算对比度 | GlassConfig × 深色背景色生成器 |
| P7: Blur interpolation | 随机scrollOffset/maxScroll，验证lerp | double生成器 [0, maxScroll] |
| P8: Reduce-motion | 随机动画配置 + reduceMotion=true，验证duration=0 | 动画配置生成器 |
| P9: Glass theme rendering | 随机组件类型 × 随机主题模式，验证无异常 | 枚举组件 × 枚举主题 |

### Unit Tests 重点

- 默认主题偏好为亮色+蓝色（Req 2.7）
- 持久化失败时内存状态保持（Req 2.8）
- Shader失败回退到BackdropFilter（Req 3.7）
- 动画中断跳转终态（Req 4.9）
- JankDetector连续5帧触发降级（Req 13.5）
- JankDetector连续3秒无Jank恢复（Req 13.6）
- 空列表显示占位视图（Req 7.9, 8.9, 9.7, 9.8）

### Widget Tests 重点

- 各Glass组件在亮色/深色模式下渲染正确
- 按压动画缩放值在0.95-0.97范围
- 交错入场动画延迟间隔30-50ms
- 导航栏未读角标弹性动画
- 聊天气泡入场动画方向和曲线
- 输入框焦点发光边框效果

### Integration Tests 重点

- 冷启动到首帧渲染 < 3秒
- 滚动期间平均帧率 >= 55fps
- 主题切换全流程（选择→动画→持久化→恢复）
- 性能降级→恢复完整流程

### Performance Benchmarks

- GlassCard Shader渲染 vs BackdropFilter渲染时间对比
- 20项交错动画同时播放时的帧率
- 聊天列表快速滚动时的帧率
- 页面切换动画期间的帧率
