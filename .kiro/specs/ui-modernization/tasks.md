# Implementation Plan: UI Modernization (液态玻璃设计语言升级)

## Overview

本实现计划将林语IM移动端应用从当前UI升级为液态玻璃（Liquid Glass）设计语言，采用模块化、增量式的实施策略。从设计系统基础设施开始，逐步构建玻璃效果组件层、动画系统、性能监控层，最后逐页面升级。所有实现基于现有GetX架构，通过引入 `liquid_glass_widgets`、`liquid_glass_ui`、`flutter_glass_morphism` 三个第三方库实现核心视觉效果。

## Tasks

- [x] 1. 设计系统基础设施与第三方库集成
  - [x] 1.1 配置第三方库依赖并创建目录结构
    - 在 pubspec.yaml 中以精确版本号添加 liquid_glass_widgets、liquid_glass_ui、flutter_glass_morphism 依赖
    - 创建 `lib/design_system/tokens/`、`lib/design_system/glass/`、`lib/design_system/animation/`、`lib/design_system/theme/` 目录结构
    - 创建 `lib/utils/performance/` 目录结构
    - _Requirements: 15.1, 15.2_

  - [x] 1.2 实现颜色令牌系统 (colors.dart)
    - 创建 `lib/design_system/tokens/colors.dart`
    - 定义 LinyuColors 类，包含主色、辅色、表面色、文字色、边框色、阴影色 6 个类别
    - 实现 lightBlue、lightPink、darkBlue、darkPink 四套颜色方案
    - 确保深色模式文字与背景对比度不低于 4.5:1
    - _Requirements: 1.1, 2.1, 2.4_

  - [x] 1.3 实现排版、间距、圆角、阴影令牌
    - 创建 `lib/design_system/tokens/typography.dart`：定义字体族、字重梯度(w400-w700)、字号梯度(10sp-26sp)、行高比例(1.2-1.6)
    - 创建 `lib/design_system/tokens/spacing.dart`：定义 LinyuSpacing 类，4px 基础单位倍数递增(4,8,12,16,20,24,32,40,48)
    - 创建 `lib/design_system/tokens/radius.dart`：定义 LinyuRadius 类，5 个层级(8,12,16,24,9999)
    - 创建 `lib/design_system/tokens/shadows.dart`：定义 LinyuShadows 类，4 个阴影层级(0,2,4,8)
    - _Requirements: 1.2, 1.3, 1.4, 1.6_

  - [ ]* 1.4 编写设计令牌属性测试
    - **Property 1: Spacing system base unit invariant**
    - 验证 LinyuSpacing 中所有间距值均为 4 的正整数倍
    - **Validates: Requirements 1.3**

  - [x] 1.5 实现液态玻璃效果参数 (glass_parameters.dart)
    - 创建 `lib/design_system/glass/glass_parameters.dart`
    - 定义 GlassConfig 类，包含 blurSigma、backgroundOpacity、borderWidth、refractionIntensity、tintColor、borderRadius
    - 实现参数范围验证 (isValid getter)
    - 实现 adaptForDarkMode() 深色模式适配方法
    - 实现 copyWith 方法
    - _Requirements: 1.5, 2.6_

  - [ ]* 1.6 编写玻璃参数范围属性测试
    - **Property 2: Glass parameters range validity**
    - 使用随机 GlassConfig 生成器验证工厂方法产出的参数均在有效范围内
    - **Validates: Requirements 1.5**


- [x] 2. 主题引擎与深色模式支持
  - [x] 2.1 扩展 GlobalThemeConfig 支持深色模式
    - 修改现有 `GlobalThemeConfig` (GetxController)，新增 `isDarkMode` RxBool 字段
    - 实现 `colors` getter，根据 isDarkMode 和 themeMode 解析为对应 LinyuColors 实例
    - 实现 `glassConfig` getter，根据当前模式返回适配的 GlassConfig
    - 实现 `toggleDarkMode()` 方法
    - _Requirements: 2.1, 2.3, 2.4_

  - [x] 2.2 实现主题偏好持久化
    - 创建 `lib/design_system/theme/theme_persistence.dart`
    - 定义 ThemePreference 数据模型，包含 themeMode 和 isDarkMode
    - 实现 persist() 方法写入 SharedPreferences
    - 实现 load() 静态方法从 SharedPreferences 读取
    - 实现默认偏好（亮色+蓝色）回退逻辑
    - 在 GlobalThemeConfig 中集成 _persistPreference() 和 _loadPreference()
    - _Requirements: 2.5, 2.7, 2.8_

  - [ ]* 2.3 编写主题令牌解析完整性属性测试
    - **Property 3: Theme switch token resolution completeness**
    - 遍历 4 种主题组合，验证切换后所有颜色令牌非 null 且属于目标模式
    - **Validates: Requirements 1.7, 2.1**

  - [ ]* 2.4 编写深色模式文字对比度属性测试
    - **Property 4: Dark mode text contrast ratio**
    - 从 darkBlue/darkPink 中随机取文字/背景色对，计算 WCAG 2.1 对比度 >= 4.5:1
    - **Validates: Requirements 2.4**

  - [ ]* 2.5 编写主题偏好持久化 round-trip 属性测试
    - **Property 5: Theme preference persistence round-trip**
    - 随机生成 ThemePreference (themeMode ∈ {blue, pink, wechat}, isDarkMode ∈ {true, false})，验证 persist→load 一致性
    - **Validates: Requirements 2.5**

- [x] 3. Checkpoint - 确保设计系统基础设施测试通过
  - Ensure all tests pass, ask the user if questions arise.


- [x] 4. 液态玻璃效果组件层
  - [x] 4.1 实现 GlassWrapper 第三方库适配层
    - 创建 `lib/design_system/glass/glass_wrapper.dart`
    - 封装 liquid_glass_widgets、liquid_glass_ui、flutter_glass_morphism 的调用接口
    - 实现 Shader 渲染优先、BackdropFilter 回退的策略
    - 实现与 GetX Controller 一致的接口（Wrapper 组件模式）
    - 实现统一的主题参数注入接口，接受 Theme_Engine 下发的颜色、透明度、模糊半径、圆角参数
    - _Requirements: 15.2, 15.3, 15.4, 15.5, 3.4, 3.7_

  - [x] 4.2 实现 GlassCard 组件
    - 创建 `lib/design_system/glass/glass_card.dart`
    - 实现 GlassCard StatelessWidget，支持 GlassConfig、padding、margin、onTap 参数
    - 使用 GlassWrapper 进行 Shader 渲染，失败时回退到 BackdropFilter
    - 集成 liquid_glass_widgets 弹性动画（触摸时缩放 0.95-1.0，时长 ≤200ms）
    - 使用 RepaintBoundary 隔离重绘区域
    - 实现自动采样父容器背景主色调叠加到玻璃层
    - _Requirements: 3.1, 3.4, 3.5, 3.6, 3.7, 13.2_

  - [x] 4.3 实现 GlassAppBar 组件
    - 创建 `lib/design_system/glass/glass_app_bar.dart`
    - 实现 GlassAppBar，实现 PreferredSizeWidget 接口
    - 实现滚动响应式模糊：根据 scrollOffset 在 minBlurSigma(0.0) 和 maxBlurSigma(20.0) 之间线性插值
    - 实现 `_computeBlur` 方法：`minBlur + (maxBlur - minBlur) * (offset / maxScroll).clamp(0,1)`
    - _Requirements: 3.2, 3.4_

  - [ ]* 4.4 编写 GlassAppBar 模糊线性插值属性测试
    - **Property 7: GlassAppBar blur linear interpolation**
    - 随机生成 scrollOffset 和 maxScroll，验证计算结果等于线性插值公式且 clamp 在 [min, max]
    - **Validates: Requirements 3.2**

  - [x] 4.5 实现 GlassBottomSheet 组件
    - 创建 `lib/design_system/glass/glass_bottom_sheet.dart`
    - 实现底部弹出面板的液态玻璃效果
    - 弹出时播放从底部滑入动画（时长 ≤300ms）
    - 使用 GlassWrapper 渲染玻璃背景
    - _Requirements: 3.3_

  - [ ]* 4.6 编写玻璃层深色模式对比度属性测试
    - **Property 6: Glass layer dark mode contrast**
    - 随机 GlassConfig + 深色背景，验证玻璃层与背景对比度 >= 1.5:1
    - **Validates: Requirements 2.6**

  - [ ]* 4.7 编写玻璃组件主题模式渲染属性测试
    - **Property 9: Glass components theme mode rendering**
    - 枚举 GlassCard/GlassAppBar/GlassBottomSheet × 6 种主题模式，验证渲染无异常且使用正确令牌
    - **Validates: Requirements 12.7**


- [x] 5. 动画系统
  - [x] 5.1 实现动画曲线与时长定义
    - 创建 `lib/design_system/animation/curves.dart`：定义 LinyuCurves 类（spring、easeInOut、fastOutSlowIn、damped）
    - 创建 `lib/design_system/animation/durations.dart`：定义 LinyuDurations 类（fast=150ms、standard=250ms、slow=400ms、emphasis=600ms）
    - 实现 `LinyuDurations.resolve()` 方法，辅助功能减弱动态效果时返回 Duration.zero
    - _Requirements: 4.1, 4.2, 4.7, 4.10_

  - [x] 5.2 实现交错入场动画控制器
    - 创建 `lib/design_system/animation/staggered_animator.dart`
    - 实现 StaggeredAnimator 类，支持 itemCount、itemDelay(30-50ms)、itemDuration、curve 参数
    - 实现 delayFor(index) 方法计算每项延迟
    - 支持最多 20 项的交错动画
    - _Requirements: 4.6_

  - [x] 5.3 实现按压动画 Mixin
    - 创建 `lib/design_system/animation/press_animator.dart`
    - 实现 PressAnimationMixin，提供 initPressAnimation(minScale=0.97)
    - 使用 AnimationController + CurvedAnimation 实现按压缩放
    - 时长使用 LinyuDurations.fast (150ms)
    - _Requirements: 4.3, 12.6_

  - [x] 5.4 实现页面过渡动画
    - 创建 `lib/design_system/animation/transition_animator.dart`
    - 实现共享元素过渡动画（时长 250ms）
    - 实现滑入+淡入组合动画（时长 250ms）
    - 实现动画中断时跳转终态逻辑
    - _Requirements: 4.4, 4.5, 4.9_

  - [ ]* 5.5 编写减弱动态效果辅助功能属性测试
    - **Property 8: Reduce-motion accessibility compliance**
    - 随机动画配置 + reduceMotion=true，验证 resolved duration = Duration.zero
    - **Validates: Requirements 4.7, 4.10**

- [x] 6. 性能监控层
  - [x] 6.1 实现卡顿检测器
    - 创建 `lib/utils/performance/jank_detector.dart`
    - 实现 JankDetector 类，阈值 18ms，连续 5 帧 Jank 触发降级
    - 实现 reportFrameTime() 方法
    - 实现恢复窗口逻辑：连续 3 秒无 Jank 恢复
    - _Requirements: 13.1, 13.5, 13.6_

  - [x] 6.2 实现自适应降级器
    - 创建 `lib/utils/performance/adaptive_degrader.dart`
    - 实现 AdaptiveDegrader (GetxController)，包含 isDegraded RxBool
    - 实现 degrade() 方法：模糊半径降至 50%，折射强度归零
    - 与 JankDetector 集成，监听降级/恢复事件
    - 扩展现有 PerformanceSampler，集成帧时间上报
    - _Requirements: 13.5, 13.6, 13.2, 13.4_

  - [ ]* 6.3 编写卡顿检测与降级单元测试
    - 测试连续 5 帧 Jank 触发降级
    - 测试连续 3 秒无 Jank 恢复
    - 测试降级后 GlassConfig 参数正确减半
    - _Requirements: 13.5, 13.6_

- [x] 7. Checkpoint - 确保核心组件层和动画系统测试通过
  - Ensure all tests pass, ask the user if questions arise.


- [x] 8. 组件库现代化升级
  - [x] 8.1 升级 CustomButton 组件
    - 修改现有 CustomButton，添加液态玻璃样式变体（primary、minor、ghost）
    - ghost 风格：透明背景 + 半透明边框(0.3-0.5) + 模糊效果(blur 10-20)
    - 所有变体集成 PressAnimationMixin（缩放 0.95-0.97，时长 100-150ms）
    - _Requirements: 12.1, 12.6_

  - [x] 8.2 升级 CustomTextField 组件
    - 修改现有 CustomTextField，焦点时显示发光边框（主题色 + spread 1-3, blur 6-10）
    - 焦点时背景应用液态玻璃效果（透明度 0.6-0.85 + 背景模糊）
    - 过渡动画时长 300ms
    - _Requirements: 12.2_

  - [x] 8.3 升级 CustomPortrait 头像组件
    - 修改现有 CustomPortrait，添加在线状态指示器（圆形，头像尺寸 20%-25%，右下角）
    - 在线绿色(#4CAF50)，离线灰色
    - 头像边框应用液态玻璃效果
    - _Requirements: 12.3_

  - [x] 8.4 升级 CustomDialog 组件
    - 修改现有 CustomDialog，背景改为液态玻璃效果（半透明 + 背景模糊）
    - 出现动画：缩放 0.8→1.0，时长 200-300ms，弹性曲线(easeOutBack)
    - 消失动画：缩放 1.0→0.8，时长 200-300ms
    - _Requirements: 12.4_

  - [x] 8.5 升级 CustomSearchBox 组件
    - 修改现有 CustomSearchBox，焦点时播放宽度展开动画（200-300ms）
    - 背景应用液态玻璃效果（半透明 + 背景模糊）
    - _Requirements: 12.5_

  - [ ]* 8.6 编写组件库 Widget 测试
    - 测试 CustomButton 三种变体在亮色/深色模式下渲染正确
    - 测试 CustomTextField 焦点发光边框效果
    - 测试 CustomDialog 弹性动画缩放值
    - 测试按压动画缩放范围 0.95-0.97
    - _Requirements: 12.1, 12.2, 12.4, 12.6, 12.7_


- [x] 9. 导航栏现代化
  - [x] 9.1 升级 Navigation Shell 底部导航栏
    - 修改现有导航栏组件，背景替换为 GlassCard（模糊半径 ≥30px，透明度 0.6-0.85）
    - 保持浮动式设计（左右边距 ≥16px，底部边距 ≥12px，圆角 ≥20px）
    - 实现选中图标弹性缩放动画（1.0→1.05~1.15，200-300ms，弹性曲线）
    - 实现指示器滑动过渡动画（250-350ms）
    - 实现未读角标弹性出现动画（≤400ms）
    - 深色模式自适应（背景透明度 0.6-0.8，边框/阴影可见）
    - 确保页面内容可延伸至导航栏下方透出
    - _Requirements: 5.1, 5.2, 5.3, 5.4, 5.5, 5.6_

  - [ ]* 9.2 编写导航栏 Widget 测试
    - 测试玻璃效果背景渲染
    - 测试选中指示器滑动动画
    - 测试未读角标弹性动画
    - 测试深色模式适配
    - _Requirements: 5.1, 5.2, 5.5, 5.6_

- [x] 10. 登录页面现代化
  - [x] 10.1 升级登录页面 UI
    - 修改登录页面，使用渐变背景 + 液态玻璃卡片（模糊 8-12px，透明度 50%-70%）作为表单容器
    - 实现交错入场动画（Logo→标题→表单，总时长 ≤1200ms，间隔 100-150ms）
    - 实现输入框焦点发光边框 + 液态玻璃背景（300ms 过渡）
    - 实现登录按钮加载状态动画（缩放 90% + 旋转指示器，超时 15s）
    - 实现登录失败抖动动画（幅度 4-6px，时长 300-400ms）
    - 深色模式适配（深色渐变背景，玻璃卡片透明度 30%-50%，模糊 12-16px）
    - _Requirements: 6.1, 6.2, 6.3, 6.4, 6.5, 6.6_

  - [ ]* 10.2 编写登录页面 Widget 测试
    - 测试交错入场动画序列
    - 测试登录失败抖动动画
    - 测试深色模式渐变背景切换
    - _Requirements: 6.2, 6.5, 6.6_


- [x] 11. 聊天列表页面现代化
  - [x] 11.1 升级聊天列表页面 UI
    - 修改聊天列表页面，列表项使用 GlassCard 样式（阴影 4-8dp，圆角 12-16dp）
    - 实现左滑操作按钮（删除、置顶）弹性展开动画（>25% 屏幕宽度触发，300ms）
    - 实现右滑标记已读/未读操作按钮（>25% 屏幕宽度触发，300ms）
    - 实现置顶聊天项视觉区分（背景色差异 + 左侧指示条）
    - 实现新消息高亮闪烁动画（500-800ms）
    - 实现搜索框液态玻璃背景（展开/收起 200-300ms）
    - 实现交错入场动画（前 20 项，每项 30-50ms，总时长 ≤800ms）
    - 实现未读角标弹性出现动画（200-300ms）和数字翻转动画（150-250ms）
    - 实现空列表占位视图
    - _Requirements: 7.1, 7.2, 7.3, 7.4, 7.5, 7.6, 7.7, 7.8, 7.9_

  - [ ]* 11.2 编写聊天列表页面 Widget 测试
    - 测试滑动操作按钮展开
    - 测试置顶项视觉区分
    - 测试空列表占位视图显示
    - 测试交错入场动画
    - _Requirements: 7.2, 7.3, 7.6, 7.9_

- [x] 12. 聊天框架页面现代化
  - [x] 12.1 升级聊天气泡组件
    - 修改 Chat_Bubble 组件，使用圆角矩形设计（12-16dp）
    - 发送方气泡：主题色背景 + 高斯模糊(10-20dp) + 白色半透明叠层(10%-20%)
    - 接收方气泡：半透明背景(70%-80%) + 高斯模糊效果
    - 实现新消息入场动画（底部滑入，300-400ms，弹性阻尼曲线）
    - _Requirements: 8.1, 8.2_

  - [x] 12.2 升级聊天输入区域与交互
    - 修改聊天输入区域，应用高斯模糊背景（15-25dp，透明度 60%-80%）
    - 输入区域背景延伸至底部安全区域，无分割线
    - 实现长按消息上下文菜单（>500ms 触发，0.8→1.0 弹性动画，200-300ms，模糊半透明背景）
    - 实现语音消息动态波形指示器（3-5 根波形条，与音频时长同步）
    - 实现图片/文件上传环形进度指示器（实时百分比，更新间隔 ≤500ms）
    - 实现上传失败状态图标 + 重试入口
    - _Requirements: 8.3, 8.4, 8.5, 8.6, 8.7_

  - [x] 12.3 升级聊天背景与滚动行为
    - 实现聊天背景渐变/纹理效果（渐变角度固定，色差 ≤10% 明度偏移）
    - 深色模式自动切换背景配色
    - 实现新消息自动滚动逻辑（底部时自动滚动，非底部时显示提示标识）
    - _Requirements: 8.8, 8.9_

  - [ ]* 12.4 编写聊天框架页面 Widget 测试
    - 测试气泡入场动画方向和曲线
    - 测试长按菜单弹性动画
    - 测试新消息滚动行为
    - _Requirements: 8.1, 8.2, 8.4, 8.9_


- [x] 13. Checkpoint - 确保核心页面升级测试通过
  - Ensure all tests pass, ask the user if questions arise.

- [x] 14. 通讯录页面现代化
  - [x] 14.1 升级通讯录页面 UI
    - 修改通讯录页面，联系人列表项使用 GlassCard 样式（头像 elevation 2 + 1px 半透明边框）
    - 实现字母索引侧边栏液态玻璃背景
    - 实现触摸字母放大至 1.3 倍 + 列表自动滚动至对应分组
    - 实现联系人点击头像共享元素过渡动画进入详情页
    - 实现分组标题粘性头部 + 液态玻璃背景
    - 实现搜索结果淡入交错入场动画（每项 30-50ms）
    - 实现搜索无结果空状态提示
    - 实现联系人列表为空时引导视图
    - _Requirements: 9.1, 9.2, 9.3, 9.4, 9.5, 9.6, 9.7, 9.8_

  - [ ]* 14.2 编写通讯录页面 Widget 测试
    - 测试字母索引触摸放大
    - 测试共享元素过渡动画
    - 测试空列表引导视图
    - _Requirements: 9.3, 9.4, 9.7, 9.8_

- [x] 15. 发现页面现代化
  - [x] 15.1 升级发现页面 UI
    - 修改发现页面，功能入口使用液态玻璃卡片网格布局（2 列，最多 12 个卡片）
    - 实现卡片按压缩放动画（0.95，150ms）+ 涟漪效果
    - 实现朋友圈入口预览缩略图（最多 3 张）+ 液态玻璃覆盖层
    - 实现交错缩放入场动画（0.8→1.0，单卡片 300ms，间隔 80ms）
    - 实现缩略图加载失败默认占位图
    - 实现数据加载失败错误提示 + 重试入口
    - _Requirements: 10.1, 10.2, 10.3, 10.4, 10.5, 10.6_

  - [ ]* 15.2 编写发现页面 Widget 测试
    - 测试网格布局渲染
    - 测试卡片按压动画
    - 测试加载失败占位图显示
    - _Requirements: 10.1, 10.2, 10.5_

- [x] 16. 个人中心页面现代化
  - [x] 16.1 升级个人中心页面 UI
    - 修改个人中心页面，头像区域圆形头像（≥96dp）+ 液态玻璃背景板
    - 设置项列表使用分组 GlassCard 样式（组间距 12-16dp）
    - 实现头像点击放大过渡动画（200-400ms）导航至编辑页
    - 实现主题模式切换入口（浅色/深色）
    - 实现主题切换全局颜色过渡动画（200-400ms）
    - 实现头像区域视差滚动效果（速度 0.5 倍）
    - 实现头像加载失败默认占位头像
    - _Requirements: 11.1, 11.2, 11.3, 11.4, 11.5, 11.6, 11.7_

  - [ ]* 16.2 编写个人中心页面 Widget 测试
    - 测试视差滚动效果
    - 测试主题切换动画
    - 测试头像加载失败占位
    - _Requirements: 11.5, 11.6, 11.7_


- [x] 17. 视频/音频通话页面现代化
  - [x] 17.1 升级音频通话页面 UI
    - 修改音频通话页面，控制面板使用液态玻璃效果（半透明背景，模糊 ≥10px，圆角边框）
    - 背景使用模糊化联系人头像（模糊 ≥20px）
    - 通话控制按钮（挂断、静音、免提）使用液态玻璃圆形样式
    - 按钮按压弹性缩放动画（缩小至 90%，释放恢复，200-400ms）
    - 实现通话连接成功脉冲动画（1-2 次脉冲环，≤1000ms）
    - 实现通话结束控制面板收缩消失动画（缩小至 0 + 淡出，200-500ms）
    - _Requirements: 14.1, 14.2, 14.3, 14.4_

  - [x] 17.2 升级视频通话页面 UI
    - 修改视频通话页面，底部控制面板使用液态玻璃效果（半透明背景，模糊 ≥10px，圆角边框）
    - 悬浮于视频画面底部区域
    - 复用音频通话的控制按钮样式和动画
    - _Requirements: 14.5_

  - [ ]* 17.3 编写通话页面 Widget 测试
    - 测试控制面板玻璃效果渲染
    - 测试按钮按压弹性动画
    - 测试连接成功脉冲动画
    - _Requirements: 14.1, 14.2, 14.3_

- [x] 18. 性能优化与 TickerMode 集成
  - [x] 18.1 集成性能优化策略到页面
    - 在所有页面中集成 TickerMode，页面不可见时暂停动画 Ticker
    - 在列表滚动时暂停 viewport 外动画计算
    - 为 GlassCard 实现内容未变化时的缓存策略（模糊结果缓存为图片）
    - 验证冷启动到首帧渲染 < 3 秒
    - _Requirements: 13.3, 13.4, 13.7, 13.8_

  - [ ]* 18.2 编写性能集成测试
    - 测试 TickerMode 暂停/恢复动画
    - 测试滚动时 viewport 外动画暂停
    - 测试 GlassCard 缓存策略生效
    - _Requirements: 13.3, 13.4, 13.8_

- [x] 19. 主题切换端到端集成与全局连线
  - [x] 19.1 集成主题切换全流程
    - 确保 GlobalThemeConfig 变更通过 GetX 响应式在 100ms 内分发到所有页面
    - 确保主题切换时所有可见元素在 300ms 内完成颜色过渡动画
    - 确保第三方库组件在主题切换后 300ms 内完成视觉更新
    - 确保 SharedPreferences 持久化正确，重启后恢复
    - 验证所有 16 个页面模块在 4 种主题组合下正确渲染
    - _Requirements: 1.7, 2.2, 2.3, 2.5, 15.4_

  - [ ]* 19.2 编写主题切换集成测试
    - 测试主题切换全流程（选择→动画→持久化→恢复）
    - 测试 4 种主题组合下页面渲染
    - _Requirements: 2.1, 2.2, 2.5_

- [x] 20. Final Checkpoint - 确保所有测试通过
  - Ensure all tests pass, ask the user if questions arise.

## Notes

- Tasks marked with `*` are optional and can be skipped for faster MVP
- Each task references specific requirements for traceability
- Checkpoints ensure incremental validation
- Property tests validate universal correctness properties from the design document
- Unit tests and widget tests validate specific examples and edge cases
- 所有实现保持现有 GetX 架构不变，通过扩展而非替换的方式升级
- 第三方库通过 GlassWrapper 适配层隔离，确保可回退性
- 性能降级策略确保低端设备也能正常使用


## Task Dependency Graph

```json
{
  "waves": [
    { "id": 0, "tasks": ["1.1"] },
    { "id": 1, "tasks": ["1.2", "1.3"] },
    { "id": 2, "tasks": ["1.4", "1.5", "2.1"] },
    { "id": 3, "tasks": ["1.6", "2.2", "5.1"] },
    { "id": 4, "tasks": ["2.3", "2.4", "2.5", "5.2", "5.3", "5.4"] },
    { "id": 5, "tasks": ["4.1", "5.5", "6.1"] },
    { "id": 6, "tasks": ["4.2", "4.3", "4.5", "6.2"] },
    { "id": 7, "tasks": ["4.4", "4.6", "4.7", "6.3"] },
    { "id": 8, "tasks": ["8.1", "8.2", "8.3", "8.4", "8.5"] },
    { "id": 9, "tasks": ["8.6", "9.1", "10.1"] },
    { "id": 10, "tasks": ["9.2", "10.2", "11.1", "12.1"] },
    { "id": 11, "tasks": ["11.2", "12.2", "12.3"] },
    { "id": 12, "tasks": ["12.4", "14.1", "15.1", "16.1"] },
    { "id": 13, "tasks": ["14.2", "15.2", "16.2", "17.1"] },
    { "id": 14, "tasks": ["17.2", "17.3", "18.1"] },
    { "id": 15, "tasks": ["18.2", "19.1"] },
    { "id": 16, "tasks": ["19.2"] }
  ]
}
```
