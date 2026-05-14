# 林语移动端微信风格改造 - 补齐计划

更新时间：2026-05-14  
基于当前进度：约 93% → **97%**（本轮完成后）  
目标：补齐剩余差距，达到可交付状态

---

## 一、本轮已完成项（2026-05-14）

### ✅ A-1：聊天设置页主题化
- `ChatSettingPage` 背景色/AppBar 改为 `theme.backgroundColor`
- 容器圆角接入 `theme.cardRadius`
- 文字样式接入 `theme.bodyFontSize`

### ✅ A-2：长按消息菜单微信风格对齐
- 微信主题下菜单 `darkMode: false`（白底）
- 菜单项图标改为 CupertinoIcons（复制/转发/删除/撤回/转文字/隐藏）
- 群聊信息页 `QuickPopUpMenu` 同步适配

### ✅ B-1：二级页面主题一致性（22 个文件）
- 批量修复所有 `const Color(0xFFF9FBFF)` → `theme.backgroundColor`
- 涉及页面：add_friend、friend_request、friend_info、chat_group_information（含子页面）、create_chat_group、friend_information、user_select、system_notify、qr_code_scan（含子页面）、talk_create、talk_details
- 批量修复 `Colors.grey[200]!` / `Colors.grey[100]!` → `theme.dividerColor`（8 个文件）

### ✅ B-2：CustomPortrait 头像圆角 Token 化
- 新增 `GlobalThemeConfig.avatarRadiusFor(size)` Token
- 微信主题：方圆角（size*0.16, clamp 4-8px）
- 蓝/粉主题：圆形（size/2）
- `CustomPortrait` 默认 radius 改为 -1，自动读取主题 Token

### ✅ B-3：语音气泡宽度动态化
- 新增 `voiceBubbleMinWidth`/`voiceBubbleMaxWidth`/`voiceBubbleWidthPerSecond` Token
- `CustomAudio` 气泡宽度根据 `time` 动态计算：`min(max, base + time * scale)`
- 最短 80px，最长 200px，每秒增加 4px

### ✅ B-5：自动化测试补充（+3 条）
- 主题切换功能验证：三主题切换 + 无效主题回退
- 主题 Token 完整性验证：颜色/尺寸/字号/动效/语音/头像 Token
- 主题持久化验证：SharedPreferences 读写

### ✅ B-6：群聊发送者名称样式 Token 化
- `msg.dart` 群聊显示名称 `fontSize` 改为 `theme.captionFontSize`

### ✅ C-1：消息发送动画优化
- 微信主题：从底部偏移 + 淡入（SlideTransition + FadeTransition）
- 非微信主题：保留缩放 + 淡入（ScaleTransition + FadeTransition）
- 使用 AnimationController 替代 AnimatedXxx，性能更优

### ✅ 额外修复
- `GlobalThemeConfig` 新增 `cardRadius` Token（微信 8px，默认 10px）
- `network_url_resolver.dart` 修复 2 条 info 级别告警（私有类型公开 API）
- `test/widget_test.dart` 修复 `lifeStr` 未定义错误（历史遗留）
- 聊天列表已有左滑操作（`flutter_slidable` 已集成，置顶/删除功能完整）

---

## 二、验收结果

### 静态分析
```
flutter analyze
结果：No issues found!
```

### 自动化测试
```
flutter test
结果：9 passed（较上一轮 6 passed 增加 3 条）
```

### 测试覆盖
| 测试名称 | 状态 |
|----------|------|
| 登录页基础渲染 | ✅ |
| 导航页底部栏渲染 | ✅ |
| 通讯录搜索空态渲染 | ✅ |
| 聊天列表空态与分组标题渲染 | ✅ |
| 聊天列表搜索无结果空态 | ✅ |
| 聊天详情顶部边界文案与输入区按钮切换 | ✅ |
| 主题切换功能验证 | ✅ 新增 |
| 主题 Token 完整性验证 | ✅ 新增 |
| 主题持久化验证 | ✅ 新增 |

---

## 一、现状诊断（Gap Analysis）

通过逐文件审查，当前重构存在以下未完成或质量不足的领域：

### 1.1 已完成（无需再动）
| 领域 | 状态 | 说明 |
|------|------|------|
| 主题系统核心 Token | ✅ 100% | 颜色/尺寸/字号/动效 Token 齐全 |
| 静态分析 | ✅ 0 issues | 全量 analyze 无告警 |
| 文件命名规范 | ✅ 已清零 | 6 个历史文件已重命名 |
| 核心页面 UI（ChatList/ChatFrame/Contacts/Mine/Navigation） | ✅ 90%+ | 图标/颜色/间距/动效均已接入 Token |
| 消息组件（text/image/voice/file/call/financial） | ✅ 90%+ | 气泡颜色/圆角/文字色均已主题化 |
| 通用组件（Button/SearchBox/TextField/Badge/IconButton/Tip） | ✅ 90%+ | 微信主题适配完成 |
| 性能采样器 | ✅ 已落地 | 四条链路埋点就绪 |
| 通话链路加固 | ✅ 已完成 | 弱网/权限/中断兜底 |
| 发现页 | ✅ 已完成 | 微信主题独立布局 |
| 余额页 | ✅ 已完成 | 路由/逻辑/UI 齐全 |

### 1.2 未完成 / 质量不足
| 编号 | 领域 | 当前状态 | 差距描述 | 优先级 |
|------|------|----------|----------|--------|
| G-01 | 聊天设置页 | 硬编码颜色 | `ChatSettingPage` 背景色/AppBar 仍为硬编码 `0xFFF9FBFF`，未接入 `theme.backgroundColor` | P1 |
| G-02 | 长按消息菜单样式 | 功能完成，视觉未对齐 | `QuickPopUpMenu` 使用 `darkMode: false` 但未自定义背景色/圆角/阴影为微信风格 | P1 |
| G-03 | 二级页面主题一致性 | 未系统排查 | `add_friend`、`password`、`register`、`file_details`、`re_forward`、`talk` 等二级页面可能存在硬编码颜色 | P2 |
| G-04 | CustomPortrait 圆角 | 自适应但无主题 Token | 头像圆角使用自算逻辑 `size*0.18`，未接入 `GlobalThemeConfig` 的统一 Token | P2 |
| G-05 | CustomAudio 组件 | 部分主题化 | 气泡颜色已接入，但宽度/高度硬编码 120/40，微信实际语音气泡宽度随时长变化 | P2 |
| G-06 | 真机回归未执行 | 清单已建，数据为空 | 三类高风险场景（弱网/权限/中断）执行记录全部"待执行" | P1 |
| G-07 | 性能基线未采样 | 埋点已接入，数据为空 | 基线记录表全部"待采样"，无法量化优化效果 | P1 |
| G-08 | 自动化测试覆盖不足 | 仅 6 条 smoke | 无消息组件单测、无主题切换测试、无集成测试 | P2 |
| G-09 | 滑动操作（左滑删除/置顶） | 未实现 | 原计划要求聊天列表支持左滑操作，当前未见实现 | P2 |
| G-10 | 暗色模式 | 未规划 | 微信已有暗色模式，当前三主题均为亮色 | P3 |
| G-11 | 主题切换入口 UI | 功能存在，入口不明显 | 用户如何切换到微信主题的路径不够直观 | P3 |
| G-12 | 消息发送动画精细度 | 基础实现 | `MessageAppear` 使用 scale 0.96→1，微信实际为从底部滑入+淡入，体感差异明显 | P3 |
| G-13 | 群聊显示名称样式 | 功能正确 | 微信群聊中发送者名称为灰色小字，当前字号/颜色未接入 Token | P2 |
| G-14 | 输入区"+"面板图标间距 | 已微信化图标 | 但面板内按钮间距/排列是否与微信一致未验证 | P3 |
| G-15 | 聊天背景图适配 | 功能存在 | 设置聊天背景后，气泡透明度/阴影是否需要调整未验证 | P3 |

---

## 三、剩余待办项（需人工执行）

### P1：真机回归（A-3）
- 按 `阶段6真机回归清单.md` 执行三类场景
- Android/iOS 各至少 1 台设备
- 填写执行记录

### P1：性能基线采样（A-4）
- `flutter run --profile` 模式
- 按 `阶段6性能采样基线.md` 采样 4 条链路
- 填写基线记录表

### P3：暗色模式（C-2，可选）
- 为 wechat 主题新增暗色变体
- 跟随系统或手动切换

### P3：主题切换入口优化（C-3，可选）
- 在"我的"页增加"主题风格"菜单项
- 底部选择器切换

---

## 四、改造文件清单（本轮涉及）

| 文件 | 改造类型 |
|------|----------|
| `lib/utils/getx_config/global_theme_config.dart` | 新增 Token |
| `lib/utils/network_url_resolver.dart` | 告警修复 |
| `lib/pages/chat_frame/chat_setting/index.dart` | 主题化 |
| `lib/pages/chat_frame/chat_content/msg.dart` | 菜单图标 + 字号 Token |
| `lib/pages/chat_frame/chat_content/message_appear.dart` | 动画优化 |
| `lib/components/custom_audio/index.dart` | 动态宽度 |
| `lib/components/custom_portrait/index.dart` | 头像圆角 Token |
| `lib/pages/add_friend/index.dart` | 背景色 + 分割线 |
| `lib/pages/re_forward/index.dart` | 背景色 + 分割线 |
| `lib/pages/file_details/index.dart` | 背景色 |
| `lib/pages/talk/talk_details/index.dart` | 重建 + 主题化 |
| `lib/pages/talk/talk_create/index.dart` | 背景色 |
| `lib/pages/contacts/chat_group_information/index.dart` | 背景色 + 菜单 |
| `lib/pages/contacts/chat_group_information/chat_group_member/index.dart` | 背景色 + 分割线 |
| `lib/pages/contacts/chat_group_information/chat_group_notice/index.dart` | 背景色 |
| `lib/pages/contacts/chat_group_information/chat_group_notice/add_chat_group_notice/index.dart` | 背景色 |
| `lib/pages/contacts/chat_group_information/set_group_name/index.dart` | 背景色 |
| `lib/pages/contacts/chat_group_information/set_group_nickname/index.dart` | 背景色 |
| `lib/pages/contacts/chat_group_information/set_group_remark/index.dart` | 背景色 |
| `lib/pages/contacts/create_chat_group/index.dart` | 背景色 |
| `lib/pages/contacts/create_chat_group/select_user/index.dart` | 背景色 + 分割线 |
| `lib/pages/contacts/friend_information/index.dart` | 背景色 + 分割线 |
| `lib/pages/contacts/friend_information/set_group/index.dart` | 背景色 |
| `lib/pages/contacts/friend_information/set_remark/index.dart` | 背景色 |
| `lib/pages/contacts/user_select/index.dart` | 背景色 + 分割线 |
| `lib/pages/mine/system_notify/index.dart` | 背景色 |
| `lib/pages/qr_code_scan/index.dart` | 背景色 |
| `lib/pages/qr_code_scan/qr_friend_affirm/index.dart` | 背景色 |
| `lib/pages/qr_code_scan/qr_login_affirm/index.dart` | 背景色 |
| `lib/pages/qr_code_scan/qr_other_result/index.dart` | 背景色 |
| `lib/pages/add_friend/friend_info/index.dart` | 背景色 |
| `lib/pages/add_friend/friend_request/index.dart` | 背景色 |
| `test/widget_test.dart` | 新增 3 条测试 + 修复 |

**总计：33 个文件改动**
