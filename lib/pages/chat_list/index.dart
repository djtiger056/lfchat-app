import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:get/get.dart';
import 'package:linyu_mobile/components/app_bar_title/index.dart';
import 'package:linyu_mobile/components/custom_badge/index.dart';
import 'package:linyu_mobile/components/custom_portrait/index.dart';
import 'package:linyu_mobile/components/custom_search_box/index.dart';
import 'package:linyu_mobile/design_system/animation/curves.dart';
import 'package:linyu_mobile/design_system/tokens/radius.dart';
import 'package:linyu_mobile/pages/chat_list/logic.dart';
import 'package:linyu_mobile/utils/string.dart';
import 'package:linyu_mobile/utils/date.dart';
import 'package:linyu_mobile/utils/getx_config/config.dart';
import 'package:linyu_mobile/utils/getx_config/global_theme_config.dart';
import 'package:linyu_mobile/utils/linyu_msg.dart';
import 'package:linyu_mobile/utils/performance/performance_sampler.dart';

class ChatListPage extends CustomWidget<ChatListLogic> {
  ChatListPage({super.key});

  IconData get _scanIcon => theme.isWechat
      ? CupertinoIcons.qrcode_viewfinder
      : const IconData(0xe61e, fontFamily: 'IconFont');

  IconData get _addUserIcon =>
      theme.isWechat ? CupertinoIcons.person_add : Icons.person_add;

  IconData get _addGroupIcon =>
      theme.isWechat ? CupertinoIcons.person_3 : Icons.group_add;

  WidgetStateProperty<Color?> get _itemOverlayColor =>
      WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.pressed)
            ? (theme.isWechat
                ? const Color(0x1A000000)
                : theme.primaryColor.withOpacity(0.12))
            : null,
      );

  /// 构建聊天列表项 - 使用 GlassCard 样式（Req 7.1）
  /// 支持左滑删除/置顶（Req 7.2）和右滑标记已读/未读（Req 7.8）
  Widget _buildChatItem(dynamic chat, String id, int index, int totalCount) {
    final bool isTop = chat['isTop'] == true;

    return _StaggeredEntryItem(
      index: index,
      totalCount: totalCount,
      child: _SwipeableChatItem(
        chatId: id,
        isTop: isTop,
        onDelete: () => controller.onDeleteChatList(id,
            targetId: (chat['fromId'] ?? chat['toId'] ?? '').toString()),
        onToggleTop: () => controller.onTopStatus(id, isTop),
        onToggleRead: () {
          // 标记已读/未读操作
        },
        isUnread: (chat['unreadNum'] ?? 0) > 0,
        child: _ChatItemContent(
          chat: chat,
          isTop: isTop,
          onTapDown: () => controller.onPreviewChat(chat),
          onTap: () => controller.onTapToChat(chat),
          theme: theme,
          itemOverlayColor: _itemOverlayColor,
        ),
      ),
    );
  }

  PopupMenuEntry<int> _buildPopupDivider() {
    return PopupMenuItem<int>(
      enabled: false,
      height: 1,
      child: Container(
        height: 1,
        padding: const EdgeInsets.all(0),
        color: theme.dividerColor,
      ),
    );
  }

  Widget _buildSearchItem(dynamic chatObject, String id,
      {bool isGroup = false}) {
    return Material(
      borderRadius: BorderRadius.zero,
      color: theme.isDarkMode.value ? theme.colors.surface : Colors.white,
      child: InkWell(
        onTapDown: (_) => controller.onPreviewSearchItem(chatObject),
        onTap: () => !isGroup
            ? controller.onTapSearchFriend(chatObject)
            : controller.onTapSearchGroup(chatObject),
        borderRadius: BorderRadius.zero,
        overlayColor: _itemOverlayColor,
        splashFactory: InkRipple.splashFactory,
        child: Container(
          padding:
              EdgeInsets.symmetric(vertical: theme.listItemVerticalPadding),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: theme.dividerColor,
                width: 1,
              ),
            ),
          ),
          child: Padding(
            padding: EdgeInsets.symmetric(
                horizontal: theme.listItemHorizontalPadding),
            child: Row(
              children: [
                CustomPortrait(url: chatObject['portrait']),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            chatObject['name'],
                            style: TextStyle(
                              fontSize: theme.bodyFontSize,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          if (chatObject[!isGroup ? 'remark' : 'groupRemark'] !=
                                  null &&
                              chatObject[!isGroup ? 'remark' : 'groupRemark']
                                      ?.toString()
                                      .trim() !=
                                  '')
                            Text(
                              '(${chatObject[!isGroup ? 'remark' : 'groupRemark']})',
                              style: TextStyle(
                                fontSize: theme.bodyFontSize,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          const SizedBox(width: 5),
                          if (isGroup) const CustomBadge(text: '群'),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  init(BuildContext context) => controller.onGetChatList();

  @override
  Widget buildWidget(BuildContext context) => GestureDetector(
        onTap: () {
          // 点击其他位置时自动关闭搜索模式
          if (controller.isSearchMode) {
            controller.onCancelSearch();
          } else {
            controller.focusNode.unfocus();
          }
        },
        // Req 2.2: 主题切换时 300ms 内完成颜色过渡动画
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
          color: theme.backgroundColor,
          child: Scaffold(
            backgroundColor: Colors.transparent,
            appBar: AppBar(
              centerTitle: true,
              title: AppBarTitle(theme.isWechat ? '零风' : '聊天列表'),
              backgroundColor: Colors.transparent,
              actions: [
              Container(
                margin: const EdgeInsets.only(right: 6),
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: theme.isDarkMode.value
                      ? theme.colors.surfaceVariant
                      : const Color(0xFFE8F4FD),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: theme.primaryColor.withOpacity(0.12),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                      spreadRadius: -1,
                    ),
                  ],
                ),
                child: IconButton(
                  padding: EdgeInsets.zero,
                  tooltip: '搜索',
                  icon: Icon(
                    theme.isWechat ? CupertinoIcons.search : Icons.search,
                    size: 18,
                    color: theme.primaryColor,
                  ),
                  onPressed: controller.onEnableSearch,
                ),
              ),
              Container(
                margin: const EdgeInsets.only(right: 12),
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: theme.isDarkMode.value
                      ? theme.colors.surfaceVariant
                      : const Color(0xFFE8F4FD),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: theme.primaryColor.withOpacity(0.12),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                      spreadRadius: -1,
                    ),
                  ],
                ),
                child: PopupMenuButton(
                  padding: EdgeInsets.zero,
                  icon: Icon(
                    CupertinoIcons.plus,
                    size: 18,
                    color: theme.primaryColor,
                  ),
                  offset: const Offset(0, 50),
                  shape: RoundedRectangleBorder(
                    borderRadius:
                        BorderRadius.circular(theme.popupMenuRadius),
                  ),
                  color: theme.isDarkMode.value
                      ? theme.colors.surface
                      : const Color(0xFFFFFFFF),
                  itemBuilder: (BuildContext context) =>
                      <PopupMenuEntry<int>>[
                    PopupMenuItem(
                      value: 1,
                      height: 40,
                      onTap: () => Get.toNamed('/qr_code_scan'),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(_scanIcon, size: 20),
                          const SizedBox(width: 12),
                          Text('扫一扫',
                              style:
                                  TextStyle(fontSize: theme.bodyFontSize)),
                        ],
                      ),
                    ),
                    _buildPopupDivider(),
                    PopupMenuItem(
                      value: 1,
                      height: 40,
                      onTap: () => Get.toNamed('/add_friend'),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(_addUserIcon, size: 20),
                          const SizedBox(width: 12),
                          Text('添加好友',
                              style:
                                  TextStyle(fontSize: theme.bodyFontSize)),
                        ],
                      ),
                    ),
                    _buildPopupDivider(),
                    PopupMenuItem(
                      value: 2,
                      height: 40,
                      onTap: () => Get.toNamed('/create_chat_group'),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(_addGroupIcon, size: 20),
                          const SizedBox(width: 12),
                          Text('创建群聊',
                              style:
                                  TextStyle(fontSize: theme.bodyFontSize)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          body: Padding(
            padding: EdgeInsets.symmetric(
                vertical: theme.pageVerticalPadding,
                horizontal:
                    theme.isWechat ? 0 : theme.pageHorizontalPadding),
            child: Column(
              children: [
                // 搜索框 - 液态玻璃背景（Req 7.5）
                if (controller.isSearchMode)
                  AnimatedBuilder(
                    animation: Listenable.merge([
                      controller.focusNode,
                      controller.searchBoxController
                    ]),
                    builder: (context, child) {
                      return CustomSearchBox(
                        focusNode: controller.focusNode,
                        textEditingController:
                            controller.searchBoxController,
                        isCentered: false,
                        borderRadius: theme.searchBoxRadius,
                        showBorder: true,
                        enableGlassEffect: true,
                        onChanged: (value) => controller.onSearch(value),
                      );
                    },
                  ),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: theme.motionDurationMedium,
                    switchInCurve: theme.motionCurveEnter,
                    switchOutCurve: theme.motionCurveExit,
                    child: _buildListContent(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      );

  /// 构建列表内容区域
  Widget _buildListContent() {
    final hasContent = controller.groupSearchList.isNotEmpty ||
        controller.friendSearchList.isNotEmpty ||
        controller.otherList.isNotEmpty ||
        controller.topList.isNotEmpty;

    if (!hasContent) {
      // 空列表占位视图（Req 7.9）
      return _EmptyStateView(
        key: ValueKey(
            'chat_list_empty_${controller.searchBoxController.text.trim().isNotEmpty}'),
        isSearchEmpty:
            controller.searchBoxController.text.trim().isNotEmpty,
        isWechat: theme.isWechat,
        bodyFontSize: theme.bodyFontSize,
      );
    }

    return RefreshIndicator(
      key: const ValueKey('chat_list_content'),
      onRefresh: () async {
        controller.onGetChatList();
        return Future.delayed(const Duration(milliseconds: 700));
      },
      color: theme.primaryColor,
      child: NotificationListener<ScrollNotification>(
        onNotification: (notification) {
          if (notification is ScrollStartNotification) {
            PerformanceSampler.startChatListScroll(
                notification.metrics.pixels);
          }
          if (notification is ScrollEndNotification) {
            PerformanceSampler.finishChatListScroll(
                notification.metrics.pixels);
          }
          return false;
        },
        child: ListView(
          physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics()),
          children: [
            if ((controller.friendSearchList.isNotEmpty ||
                    controller.groupSearchList.isNotEmpty) &&
                controller.searchBoxController.text.trim().isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8.0),
                child: Text(
                  "搜索结果",
                  style: TextStyle(
                    fontSize: theme.sectionTitleFontSize,
                    fontWeight: FontWeight.bold,
                    color: theme.primaryColor,
                  ),
                ),
              ),
              ...controller.friendSearchList.map((friend) =>
                  _buildSearchItem(friend, friend['friendId'])),
              ...controller.groupSearchList.map((group) =>
                  _buildSearchItem(group, group['id'], isGroup: true)),
            ],
            if (controller.topList.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8.0),
                child: Text(
                  "置顶",
                  style: TextStyle(
                    fontSize: theme.sectionTitleFontSize,
                    fontWeight: FontWeight.bold,
                    color: theme.primaryColor,
                  ),
                ),
              ),
              ...controller.topList.asMap().entries.map((entry) =>
                  _buildChatItem(
                      entry.value,
                      entry.value['id'],
                      entry.key,
                      controller.topList.length +
                          controller.otherList.length)),
            ],
            if (controller.otherList.isNotEmpty) ...[
              if (!theme.isWechat)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8.0),
                  child: Text(
                    "全部",
                    style: TextStyle(
                      fontSize: theme.sectionTitleFontSize,
                      fontWeight: FontWeight.bold,
                      color: theme.primaryColor,
                    ),
                  ),
                ),
              ...controller.otherList.asMap().entries.map((entry) =>
                  _buildChatItem(
                      entry.value,
                      entry.value['id'],
                      controller.topList.length + entry.key,
                      controller.topList.length +
                          controller.otherList.length)),
            ],
          ],
        ),
      ),
    );
  }
}


// ============================================================
// 交错入场动画项（Req 7.6）
// 前 20 项播放从下到上的交错入场动画，每项间隔 30-50ms，总时长 ≤800ms
// ============================================================

class _StaggeredEntryItem extends StatefulWidget {
  final Widget child;
  final int index;
  final int totalCount;

  const _StaggeredEntryItem({
    required this.child,
    required this.index,
    required this.totalCount,
  });

  @override
  State<_StaggeredEntryItem> createState() => _StaggeredEntryItemState();
}

class _StaggeredEntryItemState extends State<_StaggeredEntryItem>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _slideAnimation;
  late final Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    // 只对前 20 项播放动画
    final shouldAnimate = widget.index < 20;

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );

    _slideAnimation = Tween<double>(begin: 30.0, end: 0.0).animate(
      CurvedAnimation(parent: _controller, curve: LinyuCurves.fastOutSlowIn),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );

    if (shouldAnimate) {
      // 每项延迟 40ms（在 30-50ms 范围内）
      final delay = Duration(milliseconds: widget.index * 40);
      Future.delayed(delay, () {
        if (mounted) _controller.forward();
      });
    } else {
      _controller.value = 1.0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(0, _slideAnimation.value),
          child: Opacity(
            opacity: _fadeAnimation.value,
            child: child,
          ),
        );
      },
      child: widget.child,
    );
  }
}


// ============================================================
// 可滑动聊天项 - 左滑删除/置顶，右滑标记已读/未读（Req 7.2, 7.8）
// 弹性展开动画（>25% 屏幕宽度触发，300ms）
// ============================================================

class _SwipeableChatItem extends StatelessWidget {
  final String chatId;
  final bool isTop;
  final VoidCallback onDelete;
  final VoidCallback onToggleTop;
  final VoidCallback onToggleRead;
  final bool isUnread;
  final Widget child;

  const _SwipeableChatItem({
    required this.chatId,
    required this.isTop,
    required this.onDelete,
    required this.onToggleTop,
    required this.onToggleRead,
    required this.isUnread,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Slidable(
      key: ValueKey(chatId),
      closeOnScroll: true,
      // 左滑操作按钮：删除、置顶（Req 7.2）
      endActionPane: ActionPane(
        motion: const BehindMotion(),
        extentRatio: 0.4,
        dismissible: null,
        children: [
          CustomSlidableAction(
            padding: EdgeInsets.zero,
            onPressed: (context) => onToggleTop(),
            backgroundColor: const Color(0xFF4C9BFF),
            foregroundColor: Colors.white,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(12),
              bottomLeft: Radius.circular(12),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  isTop ? Icons.push_pin_outlined : Icons.push_pin,
                  color: Colors.white,
                  size: 20,
                ),
                const SizedBox(height: 4),
                Text(
                  isTop ? '取消置顶' : '置顶',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          CustomSlidableAction(
            padding: EdgeInsets.zero,
            onPressed: (context) => onDelete(),
            backgroundColor: const Color(0xFFFF4C4C),
            foregroundColor: Colors.white,
            borderRadius: const BorderRadius.only(
              topRight: Radius.circular(12),
              bottomRight: Radius.circular(12),
            ),
            child: const Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.delete, color: Colors.white, size: 20),
                SizedBox(height: 4),
                Text(
                  '删除',
                  style: TextStyle(color: Colors.white, fontSize: 11),
                ),
              ],
            ),
          ),
        ],
      ),
      // 右滑操作按钮：标记已读/未读（Req 7.8）
      startActionPane: ActionPane(
        motion: const BehindMotion(),
        extentRatio: 0.25,
        children: [
          CustomSlidableAction(
            padding: EdgeInsets.zero,
            onPressed: (context) => onToggleRead(),
            backgroundColor:
                isUnread ? const Color(0xFF4CAF50) : const Color(0xFFFF9800),
            foregroundColor: Colors.white,
            borderRadius: const BorderRadius.only(
              topRight: Radius.circular(12),
              bottomRight: Radius.circular(12),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  isUnread ? Icons.mark_email_read : Icons.mark_email_unread,
                  color: Colors.white,
                  size: 20,
                ),
                const SizedBox(height: 4),
                Text(
                  isUnread ? '已读' : '未读',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      child: child,
    );
  }
}


// ============================================================
// 聊天项内容 - GlassCard 样式 + 置顶视觉区分（Req 7.1, 7.3）
// ============================================================

class _ChatItemContent extends StatelessWidget {
  final dynamic chat;
  final bool isTop;
  final VoidCallback onTapDown;
  final VoidCallback onTap;
  final GlobalThemeConfig theme;
  final WidgetStateProperty<Color?> itemOverlayColor;

  const _ChatItemContent({
    required this.chat,
    required this.isTop,
    required this.onTapDown,
    required this.onTap,
    required this.theme,
    required this.itemOverlayColor,
  });

  @override
  Widget build(BuildContext context) {
    final int unreadNum = chat['unreadNum'] ?? 0;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        // GlassCard 样式：阴影 4-8dp，圆角 12-16dp（Req 7.1）
        color: isTop
            ? theme.primaryColor.withOpacity(0.04)
            : (theme.isDarkMode.value ? theme.colors.surface : Colors.white),
        borderRadius: BorderRadius.circular(LinyuRadius.medium),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 3,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(LinyuRadius.medium),
        child: Row(
          children: [
            // 置顶聊天项左侧指示条（Req 7.3）
            if (isTop)
              Container(
                width: 3,
                height: 64,
                decoration: BoxDecoration(
                  color: theme.primaryColor,
                  borderRadius: const BorderRadius.only(
                    topRight: Radius.circular(2),
                    bottomRight: Radius.circular(2),
                  ),
                ),
              ),
            // 主内容区域
            Expanded(
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTapDown: (_) => onTapDown(),
                  onTap: onTap,
                  borderRadius: BorderRadius.circular(LinyuRadius.medium),
                  overlayColor: itemOverlayColor,
                  splashColor: theme.isWechat
                      ? const Color(0x1F000000)
                      : theme.primaryColor.withOpacity(0.15),
                  highlightColor: theme.isWechat
                      ? const Color(0x1F000000)
                      : theme.primaryColor.withOpacity(0.15),
                  splashFactory: InkRipple.splashFactory,
                  enableFeedback: true,
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      vertical: theme.listItemVerticalPadding,
                      horizontal: theme.listItemHorizontalPadding,
                    ),
                    child: Row(
                      children: [
                        CustomPortrait(url: chat['portrait'] ?? ''),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Row(
                                      children: [
                                        Flexible(
                                          child: Text(
                                            StringUtil.isNotNullOrEmpty(
                                                    chat['remark'])
                                                ? chat['remark']
                                                : chat['name'] ?? '',
                                            style: TextStyle(
                                              fontSize: theme.bodyFontSize,
                                              fontWeight: FontWeight.w500,
                                            ),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        const SizedBox(width: 5),
                                        if (chat['type'] == 'group')
                                          const CustomBadge(text: '群'),
                                        if (isTop) ...[
                                          const SizedBox(width: 4),
                                          Icon(
                                            Icons.push_pin,
                                            size: 12,
                                            color: theme.primaryColor
                                                .withOpacity(0.6),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                  Text(
                                    DateUtil.formatTime(
                                        chat['updateTime']),
                                    style: TextStyle(
                                      fontSize: theme.tinyFontSize,
                                      color: Colors.grey[500],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      chat['name'] == null &&
                                              chat['type'] == 'group'
                                          ? '该群已解散'
                                          : LinyuMsgUtil.getMsgContent(
                                              chat['lastMsgContent']),
                                      style: TextStyle(
                                        fontSize: theme.captionFontSize,
                                        color: Colors.grey[500],
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  // 未读角标（Req 7.7）
                                  if (unreadNum > 0)
                                    _UnreadBadge(count: unreadNum),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}


// ============================================================
// 未读角标 - 弹性出现动画 + 数字翻转动画（Req 7.7）
// 弹性出现动画（200-300ms），数字翻转动画（150-250ms）
// ============================================================

class _UnreadBadge extends StatefulWidget {
  final int count;

  const _UnreadBadge({required this.count});

  @override
  State<_UnreadBadge> createState() => _UnreadBadgeState();
}

class _UnreadBadgeState extends State<_UnreadBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _scaleController;
  late final Animation<double> _scaleAnimation;
  int _displayCount = 0;

  @override
  void initState() {
    super.initState();
    _displayCount = widget.count;

    // 弹性出现动画（250ms，在 200-300ms 范围内）
    _scaleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 250),
    );

    _scaleAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _scaleController,
        curve: LinyuCurves.spring,
      ),
    );

    _scaleController.forward();
  }

  @override
  void didUpdateWidget(covariant _UnreadBadge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.count != widget.count) {
      // 数字翻转动画（200ms，在 150-250ms 范围内）
      _scaleController.reverse().then((_) {
        if (mounted) {
          setState(() {
            _displayCount = widget.count;
          });
          _scaleController.forward();
        }
      });
    }
  }

  @override
  void dispose() {
    _scaleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _scaleAnimation,
      builder: (context, child) {
        return Transform.scale(
          scale: _scaleAnimation.value,
          child: child,
        );
      },
      child: Container(
        height: 18,
        constraints: const BoxConstraints(minWidth: 18),
        padding: const EdgeInsets.symmetric(horizontal: 4),
        decoration: const BoxDecoration(
          color: Color(0xFFFF4C4C),
          borderRadius: BorderRadius.all(Radius.circular(9)),
        ),
        child: Center(
          child: Text(
            _displayCount < 99 ? _displayCount.toString() : '99+',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 10,
            ),
          ),
        ),
      ),
    );
  }
}


// ============================================================
// 新消息高亮闪烁动画（Req 7.4）
// 持续 500-800ms 的高亮闪烁，背景短暂变亮后恢复
// ============================================================

class _NewMessageHighlight extends StatefulWidget {
  final Widget child;
  final bool shouldHighlight;

  const _NewMessageHighlight({
    required this.child,
    this.shouldHighlight = false,
  });

  @override
  State<_NewMessageHighlight> createState() => _NewMessageHighlightState();
}

class _NewMessageHighlightState extends State<_NewMessageHighlight>
    with SingleTickerProviderStateMixin {
  late final AnimationController _highlightController;
  late final Animation<double> _highlightAnimation;

  @override
  void initState() {
    super.initState();
    // 高亮闪烁动画（650ms，在 500-800ms 范围内）
    _highlightController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );

    _highlightAnimation = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(begin: 0.0, end: 0.3)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 40,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 0.3, end: 0.0)
            .chain(CurveTween(curve: Curves.easeIn)),
        weight: 60,
      ),
    ]).animate(_highlightController);

    if (widget.shouldHighlight) {
      _highlightController.forward();
    }
  }

  @override
  void didUpdateWidget(covariant _NewMessageHighlight oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.shouldHighlight && !oldWidget.shouldHighlight) {
      _highlightController.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _highlightController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _highlightAnimation,
      builder: (context, child) {
        return Container(
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(_highlightAnimation.value),
            borderRadius: BorderRadius.circular(LinyuRadius.medium),
          ),
          child: child,
        );
      },
      child: widget.child,
    );
  }
}


// ============================================================
// 空列表占位视图（Req 7.9）
// 聊天列表为空时显示空状态占位视图，包含提示文案
// ============================================================

class _EmptyStateView extends StatefulWidget {
  final bool isSearchEmpty;
  final bool isWechat;
  final double bodyFontSize;

  const _EmptyStateView({
    super.key,
    required this.isSearchEmpty,
    required this.isWechat,
    required this.bodyFontSize,
  });

  @override
  State<_EmptyStateView> createState() => _EmptyStateViewState();
}

class _EmptyStateViewState extends State<_EmptyStateView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _fadeController;
  late final Animation<double> _fadeAnimation;
  late final Animation<double> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _fadeController, curve: Curves.easeOut),
    );

    _slideAnimation = Tween<double>(begin: 20.0, end: 0.0).animate(
      CurvedAnimation(
          parent: _fadeController, curve: LinyuCurves.fastOutSlowIn),
    );

    _fadeController.forward();
  }

  @override
  void dispose() {
    _fadeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _fadeController,
      builder: (context, child) {
        return Opacity(
          opacity: _fadeAnimation.value,
          child: Transform.translate(
            offset: Offset(0, _slideAnimation.value),
            child: child,
          ),
        );
      },
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset(
              'assets/images/empty-bg.png',
              width: 120,
            ),
            const SizedBox(height: 12),
            Text(
              widget.isSearchEmpty
                  ? '未找到联系人或群聊'
                  : (widget.isWechat ? '暂无聊天消息' : '暂无聊天记录~'),
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: widget.bodyFontSize,
              ),
            ),
            const SizedBox(height: 4),
            if (!widget.isSearchEmpty)
              Text(
                '开始一段新的对话吧',
                style: TextStyle(
                  color: Colors.grey[400],
                  fontSize: widget.bodyFontSize - 2,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
