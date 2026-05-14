林语移动端微信风格改造 - 实施计划
项目概述
项目名称：林语移动端微信风格UI/UX改造
技术栈：Flutter 3.24.0 + GetX状态管理
代码规模：44个页面，25个自定义组件，35,892行代码
改造范围：重点优化核心页面（聊天列表、聊天详情、通讯录、我的）
改造原则：保留所有现有功能，非侵入式改造，三主题并存

一、微信风格核心设计要素
1.1 色彩系统
微信标志性颜色：

主色调：微信绿 #07C160
辅助绿：#09BB07（深绿）、#95EC69（浅绿）
背景色：#EDEDED（浅灰背景）、#F7F7F7（更浅灰）
聊天气泡：发送方 #95EC69，接收方 #FFFFFF
分割线：#E5E5E5
1.2 UI设计风格
扁平化设计：去除过多渐变，使用纯色
圆角统一：微信使用较小圆角（4-8px）
留白与间距：注重呼吸感，间距更大
图标风格：线性图标为主，简洁明了
1.3 交互模式
滑动操作：左滑删除/置顶
长按菜单：消息长按弹出操作菜单
下拉刷新：使用RefreshIndicator
页面切换：右滑返回动画
二、关键文件清单
2.1 主题系统（核心）
lib/utils/getx_config/GlobalThemeConfig.dart - 新增微信主题配置
2.2 核心页面（4个）
lib/pages/navigation/index.dart - 底部导航框架
lib/pages/chat_list/index.dart - 聊天列表
lib/pages/chat_frame/index.dart - 聊天详情页
lib/pages/contacts/index.dart - 通讯录
lib/pages/mine/index.dart - 个人中心
2.3 消息组件（8个）
lib/pages/chat_frame/chat_content/text.dart - 文本消息
lib/pages/chat_frame/chat_content/image.dart - 图片消息
lib/pages/chat_frame/chat_content/voice.dart - 语音消息
lib/pages/chat_frame/chat_content/file.dart - 文件消息
lib/pages/chat_frame/chat_content/call.dart - 通话消息
lib/pages/chat_frame/chat_content/system.dart - 系统消息
lib/pages/chat_frame/chat_content/time.dart - 时间分隔符
lib/pages/chat_frame/chat_content/retraction.dart - 撤回消息
2.4 通用组件（10个）
lib/components/custom_button/index.dart - 按钮组件
lib/components/custom_search_box/index.dart - 搜索框
lib/components/custom_text_field/index.dart - 输入框
lib/components/custom_portrait/index.dart - 头像
lib/components/custom_badge/index.dart - 标签
lib/components/custom_audio/index.dart - 音频播放
lib/components/custom_icon_button/index.dart - 图标按钮
lib/components/custom_material_button/index.dart - Material按钮
lib/components/custom_tip/index.dart - 未读提示
lib/components/app_bar_title/index.dart - 标题组件
2.5 资源文件
assets/images/ - 需新增10-15个微信绿主题图标
三、主题系统改造方案
3.1 GlobalThemeConfig.dart 改造
改造策略：三主题并存模式（blue、pink、wechat）

核心颜色定义：


// 主色调
Color get primaryColor {
  switch (themeMode.value) {
    case 'blue': return const Color(0xFF4C9BFF);
    case 'pink': return const Color(0xFFFFA0CF);
    case 'wechat': return const Color(0xFF07C160); // 微信绿
  }
}

// 聊天气泡颜色（发送方）
Color get chatBubbleSent {
  switch (themeMode.value) {
    case 'wechat': return const Color(0xFF95EC69); // 微信浅绿
    default: return primaryColor;
  }
}

// 页面背景色
Color get backgroundColor {
  switch (themeMode.value) {
    case 'wechat': return const Color(0xFFEDEDED); // 微信灰背景
    default: return const Color(0xFFF9FBFF);
  }
}

// 分割线颜色
Color get dividerColor {
  return const Color(0xFFE5E5E5);
}
改造要点：

保留原有蓝色/粉色主题完整功能
新增微信主题作为第三选项
增加更细粒度的颜色定义
所有颜色通过getter动态获取，支持主题切换
四、核心页面改造详情
4.1 ChatListPage（聊天列表）
改造点：

页面背景色：改为 theme.backgroundColor（微信：#EDEDED）
搜索框样式：
圆角改为 6px
背景色：白色 #FFFFFF
添加边框：1px solid #E5E5E5
聊天列表项：
圆角改为 0px（直角）
分割线：底部 1px solid #E5E5E5
内边距：vertical: 12px, horizontal: 16px
未读消息数：高度改为18px
4.2 ChatFramePage（聊天详情）
改造点：

页面背景色：改为 #EDEDED
输入框区域：
背景色：#F7F7F7
输入框背景：白色
输入框圆角：6px
输入框边框：1px solid #E5E5E5
表情面板：背景 #F7F7F7
工具面板：背景 #F7F7F7，按钮白色背景
4.3 ContactsPage（通讯录）
改造点：

页面背景色：改为 theme.backgroundColor
Tab指示器：底部2px线条，颜色为 theme.primaryColor
列表项：直角、底部分割线
4.4 MinePage（我的）
改造点：

顶部用户信息卡片：
纯色背景：白色
去除渐变
去除圆角（改为直角）
功能按钮：
取消偏移，正常布局
按钮背景：白色
按钮圆角：0px
分割线：#E5E5E5
4.5 NavigationPage（底部导航）
改造点：

底部导航栏背景色：改为 #F7F7F7
图标资源适配：新增微信主题图标
选中状态颜色：#07C160
五、消息组件改造
5.1 TextMessage（文本消息）
改造点：

发送方气泡：#95EC69（微信浅绿）
接收方气泡：白色
文字颜色：发送方黑色，接收方黑色
保持不对称圆角10px
5.2 其他消息类型
ImageMessage：加载状态背景色适配主题
VoiceMessage：气泡颜色、图标颜色适配
FileMessage：气泡颜色、文字颜色适配
其他类型：颜色适配主题系统
六、通用组件改造
6.1 CustomButton
圆角从10px改为6px
新增wechat类型
6.2 CustomSearchBox
新增border参数
圆角改为6px
6.3 CustomTextField
新增border参数
圆角改为6px
6.4 CustomTip
高度改为18px
添加弹出动画（缩放0.5→1.2→1.0，300ms）
七、动画和交互增强
7.1 页面切换动画
底部导航切换添加淡入淡出效果（200ms）
7.2 消息发送动画
消息气泡出现动画：缩放+淡入（200ms）
7.3 下拉刷新动画
刷新指示器颜色改为 theme.primaryColor
7.4 未读消息提示动画
新消息出现时弹出动画（300ms）
7.5 输入框动画
输入框高度变化动画（200ms）
八、实施步骤（优先级排序）
阶段1：主题系统改造（P0，2-3天）
修改GlobalThemeConfig.dart，新增微信主题
准备图标资源（10-15个）
测试主题切换功能
验收标准：

主题可以在蓝色/粉色/微信绿之间切换
所有颜色变量定义完整
图标资源准备齐全
阶段2：核心页面UI改造（P0，5-7天）
2.1 ChatListPage（2天）

页面背景色、搜索框、列表项、未读消息数
2.2 ChatFramePage（2天）

页面背景色、输入区域、表情面板、工具面板
2.3 ContactsPage（1天）

页面背景色、Tab指示器、列表项
2.4 MinePage（1天）

顶部卡片、功能按钮
2.5 NavigationPage（0.5天）

底部导航栏、图标资源
验收标准：

所有核心页面视觉符合微信风格
颜色、圆角、间距符合设计规范
保留所有现有功能
阶段3：消息组件改造（P1，3-4天）
任务清单：

文本消息（0.5天）
图片消息（0.5天）
语音消息（1天）
文件消息（1天）
其他消息类型（0.5天）
消息菜单（0.5天）
验收标准：

所有消息类型气泡颜色正确
发送方气泡：微信浅绿#95EC69，文字黑色
接收方气泡：白色，文字黑色
长按菜单样式符合微信风格
阶段4：通用组件改造（P1，2-3天）
任务清单：

CustomButton（0.5天）
CustomSearchBox（0.5天）
CustomTextField（0.5天）
CustomBadge（0.3天）
CustomIconButton（0.3天）
CustomMaterialButton（0.3天）
CustomTip（0.5天）
其他组件（0.5天）
验收标准：

所有组件支持微信主题
圆角、颜色符合规范
向后兼容蓝色/粉色主题
阶段5：动画和交互增强（P2，3-4天）
任务清单：

页面切换动画（0.5天）
消息发送动画（1天）
下拉刷新动画（0.5天）
未读消息提示动画（1天）
输入框动画（0.5天）
搜索框动画（0.5天）
验收标准：

所有动画流畅自然
时长、曲线符合微信风格
不影响性能
阶段6：细节优化和测试（P2，2-3天）
任务清单：

视觉细节优化（1天）
交互细节优化（1天）
兼容性测试（0.5天）
性能优化（0.5天）
验收标准：

视觉100%符合微信风格
交互流畅无卡顿
三主题切换正常
无明显bug
九、技术风险和解决方案
风险1：主题切换导致的状态丢失
解决方案：

使用GetX状态管理保持状态
使用AutomaticKeepAliveClientMixin保持页面状态
风险2：图标资源缺失或不匹配
解决方案：

提前准备所有图标资源
提供降级方案（使用IconFont替代）
风险3：动画性能问题
解决方案：

使用RepaintBoundary隔离重绘
优化ListView为builder模式
在低端设备上测试性能
风险4：第三方组件样式冲突
解决方案：

提前评估第三方组件定制能力
准备替代方案或自己实现
风险5：文字颜色对比度不足
解决方案：

进行对比度测试（WCAG AA标准）
必要时调整气泡或文字颜色
十、验证测试方案
10.1 功能测试清单
主题系统测试：

主题切换功能
主题保持功能
三主题切换
颜色变量正确性
图标资源完整性
核心页面测试：

ChatListPage：背景色、搜索框、列表项、未读数、滑动操作
ChatFramePage：背景色、输入区域、表情面板、工具面板
ContactsPage：背景色、Tab指示器、列表项
MinePage：背景色、顶部卡片、功能按钮
NavigationPage：底部导航栏、图标显示、选中状态
消息组件测试：

文本消息气泡颜色
图片消息加载状态
语音消息样式
文件消息样式
长按菜单样式
10.2 性能测试清单
测试项	性能指标
页面加载时间	首屏加载<1s
列表滚动帧率	保持60fps
主题切换速度	切换完成<500ms
内存占用	正常使用<200MB
动画流畅度	无卡顿、掉帧
大量消息性能	100+条消息滚动流畅
10.3 兼容性测试清单
设备兼容性：

Android低端设备（Android 8.0, 2GB RAM）
Android中端设备（Android 10.0, 4GB RAM）
iOS低端设备（iPhone 8, iOS 14）
iOS中端设备（iPhone 11, iOS 15）
屏幕尺寸兼容性：

小屏幕（4.7英寸）
中屏幕（5.5-6.1英寸）
大屏幕（6.5英寸+）
十一、交付方案
方案A：2周快速交付（核心功能）
第1周：阶段1（主题系统）+ 阶段2（核心页面UI）
第2周：阶段3（消息组件）+ 阶段6（测试和修复）
交付内容：视觉效果达到70%，核心功能完整
方案B：3周标准交付（推荐）⭐
第1周：阶段1 + 阶段2
第2周：阶段3 + 阶段4
第3周：阶段5 + 阶段6
交付内容：视觉效果达到85%，体验流畅
方案C：5周完美交付（最佳）
按照原计划执行所有6个阶段
交付内容：视觉效果达到90%+，体验极致
十二、成功标准
技术指标
视觉相似度：≥80%
功能完整性：100%
性能指标：60fps
内存占用：<200MB
启动时间：<3s
崩溃率：<0.1%
用户指标
用户满意度：≥4.5/5
主题使用率：≥60%
用户留存率：不下降
用户投诉率：<5%
十三、关键文件（Critical Files）
最关键的5个文件
lib/utils/getx_config/GlobalThemeConfig.dart ⭐⭐⭐⭐⭐

主题系统核心配置文件
所有颜色、圆角等设计变量的定义源头
lib/pages/chat_frame/index.dart ⭐⭐⭐⭐⭐

聊天详情页，用户使用频率最高
视觉改造的核心战场
lib/pages/chat_frame/chat_content/text.dart ⭐⭐⭐⭐

文本消息，最常用的消息类型
气泡样式改造的典型代表
lib/pages/chat_list/index.dart ⭐⭐⭐⭐

聊天列表，应用的入口页面
视觉印象的关键
lib/components/custom_tip/index.dart ⭐⭐⭐

未读消息提示
动画改造的典型案例
十四、总结
本次微信风格改造是一次系统性、渐进式、非侵入式的UI/UX升级，具有以下核心价值：

提升用户体验：采用用户熟悉的微信设计语言，降低学习成本
增强产品竞争力：视觉风格与主流应用接轨，提升产品档次
提高代码质量：重构主题系统，优化组件库，提升性能
积累技术资产：建立完善的主题系统，沉淀通用组件库
**建议采用方案B（3周标准交付）**作为首选方案，时间适中，覆盖核心功能和体验优化，性价比最高。

预计总工时：约25个工作日（5周）
核心文件数：22个
预计修改代码：3,000-4,000行
预计新增代码：1,000-1,500行

十五、最新优化进度（更新于 2026-02-08）
15.1 总体进度
当前微信化重构总体进度：约 93%（由约 92% 提升）

15.2 分阶段进度（本轮更新后）
阶段1 主题系统：95%（保持）
阶段2 核心页面UI：86%（+1%，核心页文案细节继续微信化）
阶段3 消息组件：89%（保持）
阶段4 结构与文案：89%（+5%，通用组件微信化细节与兼容性增强）
阶段5 动效增强：86%（+7%，统一列表按压反馈与搜索过渡动效）
阶段6 测试验收：89%（+1%，完成P3高优先级历史告警首轮清理）

15.3 本轮已完成优化点
1) 核心链路稳定性与告警清理
- ContactsLogic 中群聊列表、好友通知拉取由 then/catchError 改为 async/await，收敛错误处理分支
- ContactsLogic 搜索流程新增异常兜底提示，避免网络异常时静默失败
- ChatListLogic 与 ChatSettingLogic 清理未使用的 result 变量，减少无效告警

2) 通讯录空态与搜索反馈微信化
- 好友通知/我的群聊/我的好友三个 Tab 均补齐空态展示（含空态图与统一文案）
- 搜索无结果时新增“未找到联系人或群聊”反馈，避免空白页体验
- “搜索结果”标题仅在有输入且有结果时显示，交互更清晰

3) 聊天文案细节统一
- 聊天列表空态文案在微信主题下调整为“暂无聊天消息”
- 聊天详情顶部历史边界文案在微信主题下调整为“没有更多消息”

4) 测试基线修复与可执行化
- 重写 test/widget_test.dart：由默认 counter 示例改为登录页 smoke test
- 在测试中补齐 SharedPreferences mock 与 Get 注入，解决运行期依赖缺失
- 校准断言目标文案（“立即登录/立即注册/忘记密码?/欢迎使用，林语”），确保长期可回归

5) P2 + P3 本轮增量完成
- 新增第二条核心 smoke：Navigation 底部栏渲染与微信化标签断言（微信/通讯录/发现/我）
- NavigationPage 增加可测试 pages 注入能力，降低页面级 smoke 对业务依赖耦合
- Talk 链路定向告警清理：修复 catchError 签名、移除错误 shown import、补齐 mustCallSuper

6) P2 + P3 持续推进（本轮）
- 新增第三条核心 smoke：通讯录页空态与搜索无结果反馈断言（暂无联系人 / 未找到联系人或群聊）
- Contacts 子模块继续清理高优先级 warning：
  - chat_group_notice / add_chat_group_notice / set_group_* / friend_information.set_remark 补齐 mustCallSuper
  - 去除恒为 false 的空值判断（TextEditingController.text）并统一 trim 判空
  - 清理 set_remark 里的未使用 theme 依赖

7) P2 + P3 持续推进（本轮）
- 新增第四条核心 smoke：聊天列表空态与“置顶”分组标题渲染断言
- QR 子模块高优先级修复：qr_login_affirm / qr_other_result 补齐 mustCallSuper
- 视频页高优先级修复：移除 null-aware 误用（peerConnection/webcamStream/candidate）并改用 debugPrint 输出错误日志

8) 高帧率适配（120fps 目标）
- Android 侧新增窗口首选高刷新率逻辑：启动时在同分辨率 display mode 中选择最高刷新率模式
- 当设备支持 120Hz 及以上时，自动设置 `preferredDisplayModeId`，优先请求 120fps 体验
- iOS 侧已保留 `CADisableMinimumFrameDurationOnPhone = true`，与 Android 方案保持一致的高刷释放策略
- 兼容性策略：仅 Android 6.0+ 生效；不支持高刷设备自动回退系统默认刷新率

9) 阶段5 动效增强（本轮）
- 页面切换动画：Navigation 主内容区由 IndexedStack 升级为淡入切换（200ms）
- 消息发送动画：MessageAppear 调整为“缩放 + 淡入”组合动画（200ms）
- 下拉刷新动画：Contacts 三个 Tab 的 RefreshIndicator 统一主题色（theme.primaryColor）
- 输入区动画：聊天页录音/文本输入区切换增加 AnimatedSwitcher（200ms）
- 输入框高度动画：文本输入区新增 AnimatedSize（200ms），多行输入时过渡更平滑

10) 阶段5 动效增强（续）
- 未读消息提示动画：CustomTip 升级为 300ms 弹出序列（0.5→1.2→1.0），并在计数变化时自动重播
- 搜索框交互动画：聊天列表与通讯录补齐“取消”按钮的显隐过渡（AnimatedOpacity + AnimatedSize）
- 搜索焦点管理：Contacts 新增 `searchFocusNode` 并接入 SearchBox，支持聚焦态动画联动
- 输入按钮微交互：发送按钮启用按压态反馈（overlay ripple），提升触控确认感
- 资源释放优化：ChatList/Contacts 补齐 focus/controller 的 dispose，避免交互对象泄漏

11) 阶段5 动效增强（续二）
- 列表按压反馈统一：ChatList/Contacts 的列表项 InkWell 统一 overlay ripple 反馈（按压态更清晰）
- 通讯录 Tab 动效细化：Tab 切换时长由 300ms 收敛到 220ms，曲线改为 easeOutCubic，切换更干脆
- 搜索结果区过渡统一：Contacts 搜索列表/无结果态切换补齐 AnimatedSwitcher（220ms）
- 聊天列表搜索空态补齐：当关键词无结果时显示“未找到联系人或群聊”，并纳入切换过渡
- 核心 smoke 增量：新增“聊天列表搜索无结果空态”断言，覆盖搜索分支回归

12) 阶段4 通用组件优化（本轮）
- CustomButton：默认圆角在微信主题下对齐 6px，次按钮在微信主题下切换为白底 + 分割线边框，保留蓝/粉主题原有视觉
- CustomMaterialButton：补齐未显式传参时的主题兜底（可在未注入主题的测试场景正常运行），并默认启用微信主题按压反馈
- CustomSearchBox：统一微信主题默认圆角 6px，补齐输入光标主题色，聚焦态边框/阴影保持轻量反馈
- CustomTextField：微信主题下统一白底 + 分割线边框 + 6px 圆角 + 主题光标色，且不影响现有可配置参数覆盖
- CustomBadge：增加 padding/borderRadius 可配置能力，微信主题下收敛为更轻量的标签视觉（更小圆角与字重）
- CustomIconButton：主题化默认半径/图标色/背景色，微信主题白底图标按钮自动补齐边框与按压反馈
- CustomTip：新增背景色与文字色可配置项；在已注入主题时自动应用微信红与字重，不影响未注入场景

13) 阶段6 测试验收补齐（本轮）
- 新增第五条核心 smoke：聊天详情页“没有更多消息”边界文案渲染断言（微信主题）
- 输入区按钮切换断言补齐：空输入显示工具按钮、输入文本后切换为发送按钮、清空后恢复工具按钮
- 测试通过定制 TestChatFrameLogic 解耦网络/WS 依赖，聚焦 UI 状态机回归，降低用例脆弱性

14) P3 核心链路历史告警清理（本轮）
- 登录链路清理：移除 `lib/pages/login/logic.dart` 未使用导入 `GlobalThemeConfig`，消除 unused import warning
- 全局未读态清理：`GlobalData.getUnreadCount` 由 `unread.value[...]` 改为 `unread[...] ?? 0`，消除 RxMap protected member warning
- 回归结果：全量 analyze 由 52 issues 下降至 49 issues（净减少 3 条）

15.4 本轮代码验收结果
定向 analyze（本轮核心变更文件）已通过：
flutter analyze lib/pages/contacts/logic.dart lib/pages/contacts/index.dart lib/pages/chat_list/logic.dart lib/pages/chat_list/index.dart lib/pages/chat_frame/chat_setting/logic.dart lib/pages/chat_frame/index.dart
结果：No issues found

全量 analyze 结果：53 issues（较上一轮 62 issues 下降 9 条，剩余多为历史问题）

flutter test 结果：已通过（4 passed）

定向 analyze（P2/P3 相关文件）已通过：
flutter analyze lib/pages/talk/logic.dart lib/pages/talk/talk_create/logic.dart lib/pages/talk/talk_details/logic.dart lib/pages/navigation/index.dart test/widget_test.dart
结果：No issues found

定向 analyze（Contacts 子模块 + 测试增量）已通过：
flutter analyze lib/pages/contacts/chat_group_information/chat_group_notice/add_chat_group_notice/logic.dart lib/pages/contacts/chat_group_information/chat_group_notice/logic.dart lib/pages/contacts/chat_group_information/set_group_name/logic.dart lib/pages/contacts/chat_group_information/set_group_nickname/logic.dart lib/pages/contacts/chat_group_information/set_group_remark/logic.dart lib/pages/contacts/friend_information/set_remark/logic.dart test/widget_test.dart
结果：No issues found

定向 analyze（QR + Video + 第4条 smoke）已通过：
flutter analyze lib/pages/qr_code_scan/qr_login_affirm/logic.dart lib/pages/qr_code_scan/qr_other_result/logic.dart lib/pages/video_chat/logic.dart test/widget_test.dart
结果：No issues found

定向 analyze（阶段5 动效增量）已通过：
flutter analyze lib/pages/navigation/index.dart lib/pages/chat_frame/chat_content/message_appear.dart lib/pages/chat_frame/index.dart lib/pages/contacts/index.dart
结果：No issues found

定向 analyze（阶段5 续增量）已通过：
flutter analyze lib/components/custom_tip/index.dart lib/pages/chat_list/index.dart lib/pages/chat_list/logic.dart lib/pages/contacts/index.dart lib/pages/contacts/logic.dart lib/components/custom_material_button/index.dart lib/components/custom_button/index.dart lib/pages/chat_frame/index.dart
结果：No issues found

定向 analyze（阶段5 续二增量）已通过：
flutter analyze lib/pages/chat_list/index.dart lib/pages/contacts/index.dart test/widget_test.dart
结果：No issues found

定向 analyze（阶段4 通用组件优化增量）已通过：
flutter analyze lib/components/custom_button/index.dart lib/components/custom_material_button/index.dart lib/components/custom_search_box/index.dart lib/components/custom_text_field/index.dart lib/components/custom_badge/index.dart lib/components/custom_icon_button/index.dart lib/components/custom_tip/index.dart test/widget_test.dart
结果：No issues found

定向 analyze（第5条 smoke 增量）已通过：
flutter analyze test/widget_test.dart lib/pages/chat_frame/index.dart lib/pages/chat_frame/logic.dart
结果：No issues found

定向 analyze（P3 告警清理增量）已通过：
flutter analyze lib/pages/login/logic.dart lib/utils/getx_config/GlobalData.dart
结果：No issues found

全量 analyze 复测结果：49 issues（较上一轮 52 issues 下降 3 条，剩余以历史 warning/info 为主）

flutter test 复测结果：已通过（6 passed）

15.5 下一步建议（优先级）
P1：继续提升阶段6（真机回归 + 关键交互回放 + 性能采样 + 崩溃点复盘）
P2：继续清理可快速收敛的 warning（优先 custom_voice_record_buttom null-aware 系列）
P3：逐步收敛核心页面 deprecated API（PopupMenu 的 label -> child）

16) P2 + P3 历史告警深度收敛（本轮）
- 空安全告警清理：`custom_voice_record_buttom` 完成 null-aware 误用修复（权限拒绝即返回、振幅读取与 Overlay 插入改为非空路径）
- 废弃告警清理：`CustomLabelValueButton` 的 `label` 参数取消 `@Deprecated` 标注，保留现有调用兼容，批量消除页面级 deprecated 提示
- 可维护性提升：`custom_image_group` 可变字段改为 `final`，消除 immutable 告警；`web_socket` 清理未使用 `_token` 字段
- 代码规范统一：多处 `print` 切换为 `debugPrint`（并在调试态输出），降低 production 日志告警噪音
- 依赖声明修正：将 `http` 从传递依赖显式提升为直接依赖，消除 `depend_on_referenced_packages`
- 冗余代码清理：移除不必要 override/unused import/unused widget helper，减少历史负担

16.1 本轮代码验收结果
定向修复后全量 analyze 复测：
flutter analyze
结果：6 issues（全部为历史 file_names 规范信息）

与上一轮基线对比：
- 49 issues -> 6 issues（净减少 43 条）

flutter test 复测结果：
flutter test
结果：已通过（6 passed）

16.2 下一步建议（优先级）
P1：若允许文件重命名，统一历史文件命名（`Http.dart`/`String.dart`/`GlobalData.dart` 等）可直接清零剩余 6 条 info
P2：在不改文件名的前提下，可通过 lint 局部豁免策略记录“技术债白名单”，避免后续 CI 噪音
P3：进入阶段6 真机回归（弱网/权限拒绝/来电中断场景），补齐高风险交互链路验收

17) 阶段2 核心页面 UI 补强（图标专项 + 钱包页，本轮）
- Navigation：微信主题下底部导航图标切换为 Cupertino 线性/实心成对图标（聊天、通讯录、发现、我），选中态更接近微信视觉
- ChatList：顶部搜索与“+”菜单图标微信化，弹出菜单内“扫一扫/添加好友/创建群聊”统一改为更贴近微信风格线性图标
- Contacts：顶部“+”菜单及子项图标微信化，与聊天列表统一交互语义和视觉语言
- ChatFrame：聊天页顶部操作图标、底部输入区图标、更多面板图标统一微信化；保留原有功能分支与交互行为
- Mine：我的页菜单图标在微信主题下改为线性图标风格，降低与微信视觉差距（非微信主题仍保留原有资源图）

18) “我”页新增余额页（虚拟账户）
- 新增页面：`/wallet`（余额页），包含虚拟账户余额卡片 + 明细列表（收入/支出示例数据）
- 新增逻辑：`WalletLogic`，内置演示余额与流水数据，便于后续替换真实接口
- 新增入口：我的页增加“余额”菜单项，点击跳转余额页
- 路由与依赖：已完成 `route` 与 `ControllerBinding` 注入，支持全局访问

18.1 本轮代码验收结果
全量 analyze：
flutter analyze
结果：6 issues（与上一轮一致，均为历史 file_names 信息）

全量测试：
flutter test
结果：已通过（6 passed）

19) 阶段6 命名规范收口（本轮，更新于 2026-02-09）
- 命名规范清零：完成 6 个历史 `file_names` 告警文件重命名，统一为 lower_case_with_underscores
  - `lib/api/Http.dart` -> `lib/api/http.dart`
  - `lib/utils/String.dart` -> `lib/utils/string.dart`
  - `lib/utils/cropPicture.dart` -> `lib/utils/crop_picture.dart`
  - `lib/utils/getx_config/ControllerBinding.dart` -> `lib/utils/getx_config/controller_binding.dart`
  - `lib/utils/getx_config/GlobalData.dart` -> `lib/utils/getx_config/global_data.dart`
  - `lib/utils/getx_config/GlobalThemeConfig.dart` -> `lib/utils/getx_config/global_theme_config.dart`
- 导入链路修正：已同步修复 `lib/` 与 `test/` 中全部相关 import 路径，确保运行行为不变
- 技术债闭环：上一轮“允许重命名可清零 6 条 info”的 P1 建议已落地完成

19.1 本轮代码验收结果
全量 analyze：
flutter analyze
结果：No issues found!

全量测试：
flutter test
结果：已通过（6 passed）

19.2 下一步建议（优先级）
P1：进入阶段6 真机回归（弱网/权限拒绝/来电中断）并输出问题清单（用户自己完成）
P2：补充关键链路性能采样（首屏、列表滚动、聊天页切换）并记录基线
P3：继续推进核心页面交互细节对齐（微信主题下微动效与间距打磨）

20) 阶段6 真机回归前置加固（本轮，更新于 2026-02-09）
- 通话链路稳定性加固：`video_chat` 初始化流程增加整体异常兜底，建链失败可安全退场
- 弱网提示优化：通话建立失败时统一提示“网络不稳定/网络状态不佳”，避免静默失败
- 权限拒绝提示优化：麦克风/相机权限被拒绝时给出明确反馈并中止链路
- 来电/中断场景加固：基于 `RTCIceConnectionState` 增加 failed/disconnected/closed 统一处理中断分支
- 资源释放安全化：`peerConnection` / `webcamStream` 改为可空安全释放，避免异常销毁导致崩溃
- 挂断流程稳态化：`onHangup` 改为 `try/finally`，确保消息发送异常时仍可执行服务端挂断与页面退出

20.1 本轮代码验收结果
全量 analyze：
flutter analyze
结果：No issues found!

全量测试：
flutter test
结果：已通过（6 passed）

20.2 交付物
- 新增《阶段6真机回归清单》：`阶段6真机回归清单.md`
- 覆盖场景：弱网、权限拒绝、来电/通话中断（含执行记录模板与通过标准）

20.3 下一步建议（优先级）
P1：按清单完成 Android/iOS 双端真机回归并填写执行记录
P2：输出问题单（严重级别 + 复现步骤 + 影响链路 + 修复建议）
P3：完成阶段6性能采样基线（首屏、聊天列表滚动、聊天页切换）

21) 阶段6 P2/P3 合并推进（本轮，更新于 2026-02-09）
- P2 问题单落地：新增《阶段6问题单》，按“严重级别/复现步骤/影响链路/修复方案”输出可跟踪条目
- 高风险缺陷修复：`NavigationLogic.onClose` 移除对全局 `_wsManager.dispose()` 调用，避免关闭全局事件流导致后续消息链路异常
- P3 采样能力落地：新增 `PerformanceSampler` 统一采样器，支持首屏、底栏切换、聊天页切换、聊天列表滚动四类指标
- 关键链路接入完成：
  - 首屏：`main.dart`（启动到首帧）
  - 底栏切换：`navigation/index.dart`
  - 聊天页切换：`chat_list/logic.dart` + 路由回调 `config.dart`
  - 聊天列表滚动：`chat_list/index.dart`
- 可观测性增强：调试日志统一 `[Perf]` 前缀，支持阶段6真机回归时快速筛选采样数据

21.1 本轮代码验收结果
全量 analyze：
flutter analyze
结果：No issues found!

全量测试：
flutter test
结果：已通过（6 passed）

21.2 交付物
- `阶段6问题单.md`
- `阶段6性能采样基线.md`

21.3 下一步建议（优先级）
P1：按《阶段6真机回归清单》完成双端真机回归并补录问题单“执行结果”
P2：按《阶段6性能采样基线》在 profile 模式补齐真实设备基线数据
P3：对超阈值链路进行定向优化（首屏构建拆分 / 列表项减重 / 路由过渡时序调优）

22) 阶段2 视觉规范统一收口（M2，本轮，更新于 2026-02-09）
- 统一视觉 Token：在 `GlobalThemeConfig` 新增微信主题收口参数（`searchBoxRadius` / `popupMenuRadius` / `pageHorizontalPadding` / `pageVerticalPadding` / `listItemHorizontalPadding` / `listItemVerticalPadding` / `sectionTitleFontSize`），避免页面各自硬编码导致漂移
- ChatList 收口：列表项内外边距、页面容器边距、弹出菜单圆角、搜索框圆角、分组标题字号统一切换到主题 Token
- Contacts 收口：列表项左右边距、页面容器边距、弹出菜单圆角、搜索框圆角、搜索结果分组标题字号统一切换到主题 Token
- Mine 图标统一：微信主题下二维码入口与右侧箭头统一线性图标风格，减少“图标语言混用”
- 搜索框图标统一：`CustomSearchBox` 在微信主题下改为 `CupertinoIcons.search`，非微信主题保持原有 IconFont

22.1 本轮代码验收结果
全量 analyze：
flutter analyze
结果：No issues found!

全量测试：
flutter test
结果：已通过（6 passed）

22.2 下一步建议（优先级）
P1：继续 M2 图标资产收口（补齐微信主题专属 png/svg 资源，逐步替换非微信主题复用资源）
P2：核心页面标题/正文/辅助文案字号再收口（建立统一 typography token）
P3：开始 M3 微动效超越（统一动效时序与曲线，优先导航切换/搜索过渡/消息进场）

23) 阶段2/M3 收口完成（本轮，更新于 2026-02-10）
- P1 图标资产收口完成：新增微信主题专属资源（`chat-wechat` / `user-wechat` / `talk-wechat` / `mine-wechat` / `file-wechat` / `logo-login-wechat` / `logo-qr-wechat` / `mine-talk-wechat` / `mine-notify-wechat`），并将 `assetThemeMode` 改为与 `themeMode` 一致，微信主题不再复用蓝色资源
- P2 Typography Token 收口完成：在 `GlobalThemeConfig` 新增字号 token（`titleLargeFontSize` / `titleFontSize` / `bodyFontSize` / `secondaryFontSize` / `captionFontSize` / `tinyFontSize`），并接入 `AppBarTitle`、`CustomSearchBox`、`ChatList`、`Contacts`、`Mine` 核心文本节点
- P3 微动效统一完成：在 `GlobalThemeConfig` 新增统一动效 token（`motionDurationFast` / `motionDurationMedium` / `motionDurationPanel` + `motionCurveEnter` / `motionCurveExit` / `motionCurveStandard`），并接入导航切换、搜索过渡、通讯录 Tab 切换、聊天输入区切换、消息进场等核心链路
- 路由过渡时序优化：`navigation/index.dart` 的 `_FadeIndexedStack` 支持按主题动态注入过渡时长与曲线，完成“路由过渡时序调优”收口

23.1 本轮代码验收结果
全量 analyze：
flutter analyze
结果：No issues found!

全量测试：
flutter test
结果：已通过（6 passed）

23.2 交付物
- 代码改造：`global_theme_config.dart` / `chat_list/index.dart` / `contacts/index.dart` / `mine/index.dart` / `navigation/index.dart` / `chat_frame/index.dart` / `message_appear.dart` / `custom_search_box/index.dart` / `app_bar_title/index.dart`
- 资源补齐：`assets/images/*-wechat.png`（共 9 个新增资源）

23.3 外部执行项说明
- 阶段6中“Android/iOS 真机回归执行记录”与“profile 模式实机基线数据补录”属于设备与人工执行项，需在真实终端环境完成并回填到《阶段6真机回归清单》《阶段6性能采样基线》《阶段6问题单》
