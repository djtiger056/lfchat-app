import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:linyu_mobile/components/app_bar_title/index.dart';
import 'package:linyu_mobile/components/custom_badge/index.dart';
import 'package:linyu_mobile/components/custom_portrait/index.dart';
import 'package:linyu_mobile/components/custom_search_box/index.dart';
import 'package:linyu_mobile/components/custom_text_button/index.dart';
import 'package:linyu_mobile/components/custom_tip/index.dart';
import 'package:linyu_mobile/design_system/glass/glass_card.dart';
import 'package:linyu_mobile/design_system/glass/glass_parameters.dart';
import 'package:linyu_mobile/design_system/tokens/shadows.dart';
import 'package:linyu_mobile/design_system/tokens/spacing.dart';
import 'package:linyu_mobile/design_system/tokens/radius.dart';
import 'package:linyu_mobile/design_system/animation/curves.dart';
import 'package:linyu_mobile/pages/contacts/logic.dart';
import 'package:linyu_mobile/utils/getx_config/config.dart';
import 'package:linyu_mobile/utils/getx_config/global_theme_config.dart';

class ContactsPage extends CustomWidget<ContactsLogic> {
  ContactsPage({super.key});

  double get _listOuterHorizontalPadding =>
      theme.isWechat ? 0 : theme.listItemHorizontalPadding;

  WidgetStateProperty<Color?> get _itemOverlayColor =>
      WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.pressed)
            ? (theme.isWechat
                ? const Color(0x14000000)
                : theme.primaryColor.withOpacity(0.10))
            : null,
      );

  /// 空状态引导视图 - 联系人列表为空时显示 (Req 9.8)
  Widget _buildEmptyGuideView() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              color: theme.primaryColor.withOpacity(0.08),
              shape: BoxShape.circle,
            ),
            child: Icon(
              CupertinoIcons.person_2,
              size: 56,
              color: theme.primaryColor.withOpacity(0.5),
            ),
          ),
          const SizedBox(height: LinyuSpacing.base),
          Text(
            '还没有联系人',
            style: TextStyle(
              color: Colors.grey[700],
              fontSize: theme.titleFontSize,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: LinyuSpacing.sm),
          Text(
            '添加好友开始聊天吧',
            style: TextStyle(
              color: Colors.grey[500],
              fontSize: theme.bodyFontSize,
            ),
          ),
          const SizedBox(height: LinyuSpacing.xl),
          GestureDetector(
            onTap: () => Get.toNamed('/add_friend'),
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: LinyuSpacing.xl,
                vertical: LinyuSpacing.md,
              ),
              decoration: BoxDecoration(
                color: theme.primaryColor,
                borderRadius: LinyuRadius.fullRadius,
                boxShadow: LinyuShadows.low,
              ),
              child: Text(
                '添加好友',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: theme.bodyFontSize,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 空状态提示 (Req 9.7)
  Widget _buildEmptyState(String text) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Image.asset(
            'assets/images/empty-bg.png',
            width: 96,
          ),
          const SizedBox(height: 8),
          Text(
            text,
            style: TextStyle(
              color: Colors.grey[600],
              fontSize: theme.bodyFontSize,
            ),
          ),
        ],
      ),
    );
  }

  /// 获取好友列表中所有好友并按拼音首字母排序
  List<dynamic> _getAllFriendsSorted() {
    final allFriends = controller.friendList
        .expand((group) => (group['friends'] is List
            ? group['friends'] as List
            : const []))
        .toList();
    allFriends.sort((a, b) {
      final nameA = (a['name'] ?? '').toString().toLowerCase();
      final nameB = (b['name'] ?? '').toString().toLowerCase();
      return nameA.compareTo(nameB);
    });
    return allFriends;
  }

  /// 按首字母分组
  Map<String, List<dynamic>> _groupByFirstLetter(List<dynamic> friends) {
    final Map<String, List<dynamic>> grouped = {};
    for (final friend in friends) {
      final name = (friend['name'] ?? '').toString();
      String letter = '#';
      if (name.isNotEmpty) {
        final first = name[0].toUpperCase();
        if (RegExp(r'[A-Z]').hasMatch(first)) {
          letter = first;
        }
      }
      grouped.putIfAbsent(letter, () => []);
      grouped[letter]!.add(friend);
    }
    final sorted = Map.fromEntries(
      grouped.entries.toList()..sort((a, b) => a.key.compareTo(b.key)),
    );
    return sorted;
  }

  Widget _getContent(String tab) {
    switch (tab) {
      case '好友通知':
        return RefreshIndicator(
          onRefresh: () async {
            controller.onNotifyFriendList();
            return Future.delayed(const Duration(milliseconds: 700));
          },
          color: theme.primaryColor,
          child: ListView(
            physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics()),
            children: [
              if (controller.notifyFriendList.isEmpty)
                SizedBox(
                  height: 360,
                  child: _buildEmptyState('暂无新的好友通知'),
                )
              else
                ...controller.notifyFriendList.map((notify) => Container(
                      padding: EdgeInsets.symmetric(
                          horizontal: _listOuterHorizontalPadding),
                      child: _buildNotifyFriendItem(notify),
                    )),
            ],
          ),
        );
      case '我的群聊':
        return RefreshIndicator(
          onRefresh: () async {
            controller.onChatGroupList();
            return Future.delayed(const Duration(milliseconds: 700));
          },
          color: theme.primaryColor,
          child: ListView(
            physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics()),
            children: [
              if (controller.chatGroupList.isEmpty)
                SizedBox(
                  height: 360,
                  child: _buildEmptyState('暂无群聊'),
                )
              else
                ...controller.chatGroupList.map(
                  (group) => Container(
                    padding: EdgeInsets.symmetric(
                        horizontal: _listOuterHorizontalPadding),
                    child: _buildChatGroupItem(group),
                  ),
                ),
            ],
          ),
        );
      case '我的好友':
        return _ContactsAlphabeticalList(
          controller: controller,
          theme: theme,
          listOuterHorizontalPadding: _listOuterHorizontalPadding,
          itemOverlayColor: _itemOverlayColor,
          getAllFriendsSorted: _getAllFriendsSorted,
          groupByFirstLetter: _groupByFirstLetter,
        );
      case '分组':
        return _buildGroupView();
      default:
        return Container();
    }
  }

  /// 分组页面
  Widget _buildGroupView() {
    return RefreshIndicator(
      onRefresh: () async {
        controller.onFriendList();
        return Future.delayed(const Duration(milliseconds: 700));
      },
      color: theme.primaryColor,
      child: ListView(
        physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics()),
        children: [
          if (controller.friendList.isEmpty)
            SizedBox(
              height: 360,
              child: _buildEmptyState('暂无分组'),
            )
          else
            ...controller.friendList.map(
              (group) => _buildGroupExpansionTile(group),
            ),
        ],
      ),
    );
  }

  /// 分组展开项
  Widget _buildGroupExpansionTile(dynamic group) {
    return GestureDetector(
      key: Key(group['name']),
      onLongPress: controller.onLongPressGroup,
      child: ExpansionTile(
        iconColor: theme.primaryColor,
        visualDensity: const VisualDensity(horizontal: 0, vertical: -4),
        dense: true,
        collapsedShape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
        ),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
        ),
        title: Text(
          '${group['name']}（${group['friends'].length}）',
          style: TextStyle(
              fontSize: theme.bodyFontSize, fontWeight: FontWeight.bold),
        ),
        children: [
          ...group['friends'].map(
            (friend) => Container(
              padding: EdgeInsets.symmetric(
                  horizontal: _listOuterHorizontalPadding),
              child: _buildFriendItemGlass(friend),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNotifyFriendItem(dynamic notify) {
    bool isFromCurrentUser = controller.currentUserId == notify['fromId'];
    return Material(
      borderRadius: BorderRadius.zero,
      color: theme.isDarkMode.value ? theme.colors.surface : Colors.white,
      child: InkWell(
        onTap: controller.onReadNotify,
        borderRadius: BorderRadius.zero,
        overlayColor: _itemOverlayColor,
        splashFactory: InkRipple.splashFactory,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12.0),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: theme.dividerColor,
                width: 1,
              ),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Row(
              children: [
                CustomPortrait(
                    url: isFromCurrentUser
                        ? notify['toPortrait']
                        : notify['fromPortrait']),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            isFromCurrentUser
                                ? notify['toName']
                                : notify['fromName'],
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(width: 2),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        controller.getNotifyContentTip(
                            notify['status'], isFromCurrentUser),
                        style: TextStyle(
                          fontSize: theme.captionFontSize,
                          color: theme.primaryColor,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              overflow: TextOverflow.ellipsis,
                              maxLines: 1,
                              notify['content'],
                              style: TextStyle(
                                  fontSize: theme.captionFontSize,
                                  color: Colors.grey[600]),
                            ),
                          ),
                        ],
                      )
                    ],
                  ),
                ),
                const SizedBox(width: 20),
                _getNotifyOperateTip(
                    notify['status'], isFromCurrentUser, notify),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _getNotifyOperateTip(status, isFromCurrentUser, [dynamic notify]) {
    if (!isFromCurrentUser && status == "wait") {
      return Row(
        children: [
          CustomTextButton(
            "同意",
            onTap: () => controller.handlerAgreeFriend(notify),
          ),
          const SizedBox(width: 10),
          CustomTextButton(
            "拒绝",
            onTap: () => controller.handlerRejectFriend(notify),
            textColor: Colors.grey[600],
          ),
          const SizedBox(width: 5),
        ],
      );
    }
    switch (status) {
      case "wait":
        return Text("等待验证",
            style: TextStyle(
                fontSize: theme.captionFontSize, color: Colors.grey[600]));
      case "reject":
        return Text("已拒绝",
            style: TextStyle(
                fontSize: theme.captionFontSize, color: Colors.grey[600]));
      case "agree":
        return Text("已同意",
            style: TextStyle(
                fontSize: theme.captionFontSize, color: Colors.grey[600]));
    }
    return const Text("");
  }

  Widget _buildChatGroupItem(dynamic group) => Material(
        borderRadius: BorderRadius.zero,
        color: theme.isDarkMode.value ? theme.colors.surface : Colors.white,
        child: InkWell(
          onTap: () async => controller.toChatGroupInfo(group),
          borderRadius: BorderRadius.zero,
          overlayColor: _itemOverlayColor,
          splashFactory: InkRipple.splashFactory,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 12.0),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: theme.dividerColor,
                  width: 1,
                ),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Row(
                children: [
                  CustomPortrait(url: group['portrait']),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              group['name'],
                              style: TextStyle(
                                fontSize: theme.bodyFontSize,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            if (group['groupRemark'] != null &&
                                group['groupRemark']?.toString().trim() != '')
                              Text(
                                '(${group['groupRemark']})',
                                style: TextStyle(
                                  fontSize: theme.bodyFontSize,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            const SizedBox(width: 5),
                            const CustomBadge(text: '群'),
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

  void _showDeleteGroupBottomSheet(dynamic friend) => showModalBottomSheet(
        context: Get.context!,
        backgroundColor: theme.isDarkMode.value ? theme.colors.surface : Colors.white,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(10.0)),
        ),
        builder: (context) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: double.infinity,
              child: CustomTextButton(friend['isConcern'] ? '取消特别关心' : '设置特别关心',
                  onTap: () => controller.onSetConcernFriend(friend),
                  textColor: theme.primaryColor,
                  padding: const EdgeInsets.only(top: 20, bottom: 20),
                  fontSize: theme.titleFontSize),
            ),
          ],
        ),
      );

  /// 联系人列表项 - GlassCard 样式 (Req 9.1)
  /// 头像 elevation 2 + 1px 半透明边框
  Widget _buildFriendItemGlass(dynamic friend) {
    final heroTag = 'contact_avatar_${friend['friendId'] ?? friend['name']}';
    return GlassCard(
      config: const GlassConfig(
        blurSigma: 8.0,
        backgroundOpacity: 0.12,
        borderWidth: 1.0,
        borderRadius: BorderRadius.all(Radius.circular(LinyuRadius.medium)),
      ),
      margin: const EdgeInsets.symmetric(
        horizontal: LinyuSpacing.sm,
        vertical: LinyuSpacing.xs,
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: LinyuSpacing.base,
        vertical: LinyuSpacing.md,
      ),
      onTap: () => controller.handlerFriendTapped(friend),
      child: Row(
        children: [
          // 头像 - 带 elevation 2 阴影 + 1px 半透明边框 (Req 9.1)
          // 使用 Hero 实现共享元素过渡 (Req 9.4)
          Hero(
            tag: heroTag,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(
                    theme.avatarRadiusFor(40)),
                border: Border.all(
                  color: Colors.white.withOpacity(0.6),
                  width: 1.0,
                ),
                boxShadow: LinyuShadows.low,
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(
                    theme.avatarRadiusFor(40)),
                child: CustomPortrait(
                  url: friend['portrait'],
                  size: 40,
                  radius: theme.avatarRadiusFor(40),
                ),
              ),
            ),
          ),
          const SizedBox(width: LinyuSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      friend['name'],
                      style: TextStyle(
                        fontSize: theme.bodyFontSize,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    if (friend['remark'] != null &&
                        friend['remark']?.toString().trim() != '')
                      Text(
                        '(${friend['remark']})',
                        style: TextStyle(
                          fontSize: theme.bodyFontSize,
                          fontWeight: FontWeight.w500,
                          color: Colors.grey[600],
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  PopupMenuEntry<int> _buildPopupDivider() => PopupMenuItem<int>(
        enabled: false,
        height: 1,
        child: Container(
          height: 1,
          padding: const EdgeInsets.all(0),
          color: theme.dividerColor,
        ),
      );

  /// 搜索结果 - 交错淡入动画 (Req 9.6)
  Widget _buildSearchResults() {
    final allResults = [
      ...controller.friendSearchList.map((f) => {'type': 'friend', 'data': f}),
      ...controller.groupSearchList.map((g) => {'type': 'group', 'data': g}),
    ];

    return _StaggeredSearchResults(
      results: allResults,
      theme: theme,
      controller: controller,
      itemOverlayColor: _itemOverlayColor,
      buildFriendItem: _buildFriendItemGlass,
      buildGroupItem: _buildChatGroupItem,
    );
  }

  @override
  init(BuildContext context) => controller.init();

  @override
  Widget buildWidget(BuildContext context) =>
      // Req 2.2: 主题切换时 300ms 内完成颜色过渡动画
      AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
        color: theme.backgroundColor,
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            leading: Container(
              margin: const EdgeInsets.only(left: 13.2, top: 10.8),
              child: CustomPortrait(
                url: globalData.currentAvatarUrl ?? '',
                size: 40,
                radius: 20,
                onTap: () => Scaffold.of(context).openDrawer(),
              ),
            ),
          centerTitle: true,
          title: const AppBarTitle('通讯录'),
          backgroundColor: Colors.transparent,
          actions: [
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
                  borderRadius: BorderRadius.circular(theme.popupMenuRadius),
                ),
                color: theme.isDarkMode.value
                    ? theme.colors.surface
                    : const Color(0xFFFFFFFF),
                itemBuilder: (BuildContext context) => <PopupMenuEntry<int>>[
                  PopupMenuItem(
                    value: 1,
                    height: 40,
                    onTap: () => Get.toNamed('/qr_code_scan'),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(CupertinoIcons.qrcode_viewfinder, size: 20),
                        const SizedBox(width: 12),
                        Text('扫一扫',
                            style: TextStyle(fontSize: theme.bodyFontSize)),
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
                        const Icon(CupertinoIcons.person_add, size: 20),
                        const SizedBox(width: 12),
                        Text('添加好友',
                            style: TextStyle(fontSize: theme.bodyFontSize)),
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
                        const Icon(CupertinoIcons.person_3, size: 20),
                        const SizedBox(width: 12),
                        Text('创建群聊',
                            style: TextStyle(fontSize: theme.bodyFontSize)),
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
              horizontal: theme.isWechat ? 0 : theme.pageHorizontalPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CustomSearchBox(
                focusNode: controller.searchFocusNode,
                textEditingController: controller.searchBoxController,
                isCentered: false,
                borderRadius: theme.searchBoxRadius,
                showBorder: true,
                onChanged: (value) => controller.onSearch(value),
              ),
              AnimatedBuilder(
                animation: Listenable.merge([
                  controller.searchFocusNode,
                  controller.searchBoxController
                ]),
                builder: (context, child) {
                  return const SizedBox.shrink();
                },
              ),
              // 搜索结果 - 有结果时显示交错动画列表 (Req 9.6)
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
                Expanded(child: _buildSearchResults()),
              ],
              // 搜索无结果 - 空状态提示 (Req 9.7)
              if (controller.friendSearchList.isEmpty &&
                  controller.groupSearchList.isEmpty &&
                  controller.searchBoxController.text.trim().isNotEmpty)
                Expanded(
                  child: AnimatedSwitcher(
                    duration: theme.motionDurationMedium,
                    switchInCurve: theme.motionCurveEnter,
                    switchOutCurve: theme.motionCurveExit,
                    child: SizedBox(
                      key: const ValueKey('contacts_search_empty'),
                      child: _buildEmptyState('未找到联系人或群聊'),
                    ),
                  ),
                ),
              const SizedBox(height: 5),
              if (controller.friendSearchList.isEmpty &&
                  controller.groupSearchList.isEmpty &&
                  controller.searchBoxController.text.trim().isEmpty)
                Container(
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: theme.dividerColor, width: 1),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: List.generate(controller.tabs.length, (index) {
                      return Expanded(
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            AnimatedAlign(
                              duration: theme.motionDurationMedium,
                              alignment: Alignment.center,
                              child: GestureDetector(
                                onTap: () => controller.handlerTabTapped(index),
                                child: AnimatedContainer(
                                  duration: theme.motionDurationMedium,
                                  curve: theme.motionCurveEnter,
                                  padding: const EdgeInsets.symmetric(
                                      vertical: 8, horizontal: 5),
                                  margin: EdgeInsets.symmetric(
                                    horizontal:
                                        index == controller.selectedIndex
                                            ? 4.0
                                            : 0.0,
                                  ),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(0),
                                    color: Colors.transparent,
                                    border: Border(
                                      bottom: BorderSide(
                                        color: index == controller.selectedIndex
                                            ? theme.primaryColor
                                            : Colors.transparent,
                                        width: 2,
                                      ),
                                    ),
                                  ),
                                  child: Center(
                                    child: AnimatedDefaultTextStyle(
                                      duration: theme.motionDurationMedium,
                                      style: TextStyle(
                                        color: index == controller.selectedIndex
                                            ? theme.primaryColor
                                            : theme.isDarkMode.value
                                                ? theme.colors.onSurface
                                                : Colors.black,
                                        fontSize: 13,
                                      ),
                                      child: GestureDetector(
                                        onLongPress: index == 2
                                            ? controller.onLongPressGroup
                                            : () {},
                                        child: Text(controller.tabs[index]),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            if (index == 3)
                              Obx(() => globalData
                                          .getUnreadCount('friendNotify') >
                                      0
                                  ? CustomTip(
                                      globalData.getUnreadCount('friendNotify'),
                                      right: 7,
                                      top: -2)
                                  : const SizedBox.shrink()),
                          ],
                        ),
                      );
                    }),
                  ),
                ),
              if (controller.friendSearchList.isEmpty &&
                  controller.groupSearchList.isEmpty &&
                  controller.searchBoxController.text.trim().isEmpty)
                const SizedBox(height: 5),
              if (controller.friendSearchList.isEmpty &&
                  controller.groupSearchList.isEmpty &&
                  controller.searchBoxController.text.trim().isEmpty)
                Expanded(
                  child: AnimatedSwitcher(
                    duration: theme.motionDurationMedium,
                    switchInCurve: theme.motionCurveEnter,
                    switchOutCurve: theme.motionCurveExit,
                    child: KeyedSubtree(
                      key: ValueKey(
                          'contacts_tab_${controller.selectedIndex}_${controller.tabs[controller.selectedIndex]}'),
                      child: _getContent(
                          controller.tabs[controller.selectedIndex]),
                    ),
                  ),
                ),
            ],
          ),
        ),
        ),
      );
}

/// 通讯录按字母排序列表 - 包含字母索引侧边栏 (Req 9.2, 9.3, 9.5)
/// StatefulWidget 用于管理滚动控制器和字母触摸状态
class _ContactsAlphabeticalList extends StatefulWidget {
  final ContactsLogic controller;
  final GlobalThemeConfig theme;
  final double listOuterHorizontalPadding;
  final WidgetStateProperty<Color?> itemOverlayColor;
  final List<dynamic> Function() getAllFriendsSorted;
  final Map<String, List<dynamic>> Function(List<dynamic>) groupByFirstLetter;

  const _ContactsAlphabeticalList({
    required this.controller,
    required this.theme,
    required this.listOuterHorizontalPadding,
    required this.itemOverlayColor,
    required this.getAllFriendsSorted,
    required this.groupByFirstLetter,
  });

  @override
  State<_ContactsAlphabeticalList> createState() =>
      _ContactsAlphabeticalListState();
}

class _ContactsAlphabeticalListState extends State<_ContactsAlphabeticalList> {
  final ScrollController _scrollController = ScrollController();
  String? _activeLetter;
  final Map<String, GlobalKey> _sectionKeys = {};

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  /// 滚动到指定字母分组 (Req 9.3)
  void _scrollToLetter(String letter) {
    final key = _sectionKeys[letter];
    if (key?.currentContext != null) {
      Scrollable.ensureVisible(
        key!.currentContext!,
        duration: const Duration(milliseconds: 300),
        curve: LinyuCurves.fastOutSlowIn,
        alignment: 0.0,
      );
    }
    setState(() {
      _activeLetter = letter;
    });
  }

  /// 处理字母索引触摸 (Req 9.3)
  void _onAlphabetTouch(String letter) {
    _scrollToLetter(letter);
  }

  void _onAlphabetTouchEnd() {
    setState(() {
      _activeLetter = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final allFriends = widget.getAllFriendsSorted();
    final grouped = widget.groupByFirstLetter(allFriends);
    final letters = grouped.keys.toList();

    // 为每个字母分组创建 GlobalKey
    for (final letter in letters) {
      _sectionKeys.putIfAbsent(letter, () => GlobalKey());
    }

    return RefreshIndicator(
      onRefresh: () async {
        widget.controller.onFriendList();
        return Future.delayed(const Duration(milliseconds: 700));
      },
      color: widget.theme.primaryColor,
      child: allFriends.isEmpty
          // 联系人列表为空 - 引导视图 (Req 9.8)
          ? ListView(
              physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics()),
              children: [
                SizedBox(
                  height: 400,
                  child: _buildEmptyGuideView(),
                ),
              ],
            )
          : Stack(
              children: [
                // 主列表 - 带粘性头部 (Req 9.5)
                CustomScrollView(
                  controller: _scrollController,
                  physics: const BouncingScrollPhysics(
                      parent: AlwaysScrollableScrollPhysics()),
                  slivers: [
                    for (final letter in letters) ...[
                      // 粘性分组标题 + 液态玻璃背景 (Req 9.5)
                      SliverPersistentHeader(
                        pinned: true,
                        delegate: _GlassStickyHeaderDelegate(
                          letter: letter,
                          primaryColor: widget.theme.primaryColor,
                          isDarkMode: widget.theme.isDarkMode.value,
                        ),
                      ),
                      // 该字母下的好友列表
                      SliverList(
                        key: _sectionKeys[letter],
                        delegate: SliverChildBuilderDelegate(
                          (context, index) {
                            final friend = grouped[letter]![index];
                            return _buildFriendItemGlass(friend);
                          },
                          childCount: grouped[letter]!.length,
                        ),
                      ),
                    ],
                  ],
                ),
                // 字母索引侧边栏 (Req 9.2, 9.3)
                Positioned(
                  right: 2,
                  top: 0,
                  bottom: 0,
                  child: _AlphabetSidebar(
                    letters: letters,
                    activeLetter: _activeLetter,
                    onLetterTouched: _onAlphabetTouch,
                    onTouchEnd: _onAlphabetTouchEnd,
                    primaryColor: widget.theme.primaryColor,
                  ),
                ),
              ],
            ),
    );
  }

  /// 联系人列表为空时的引导视图 (Req 9.8)
  Widget _buildEmptyGuideView() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              color: widget.theme.primaryColor.withOpacity(0.08),
              shape: BoxShape.circle,
            ),
            child: Icon(
              CupertinoIcons.person_2,
              size: 56,
              color: widget.theme.primaryColor.withOpacity(0.5),
            ),
          ),
          const SizedBox(height: LinyuSpacing.base),
          Text(
            '还没有联系人',
            style: TextStyle(
              color: Colors.grey[700],
              fontSize: widget.theme.titleFontSize,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: LinyuSpacing.sm),
          Text(
            '添加好友开始聊天吧',
            style: TextStyle(
              color: Colors.grey[500],
              fontSize: widget.theme.bodyFontSize,
            ),
          ),
          const SizedBox(height: LinyuSpacing.xl),
          GestureDetector(
            onTap: () => Get.toNamed('/add_friend'),
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: LinyuSpacing.xl,
                vertical: LinyuSpacing.md,
              ),
              decoration: BoxDecoration(
                color: widget.theme.primaryColor,
                borderRadius: LinyuRadius.fullRadius,
                boxShadow: LinyuShadows.low,
              ),
              child: Text(
                '添加好友',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: widget.theme.bodyFontSize,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 联系人列表项 - GlassCard 样式 (Req 9.1)
  Widget _buildFriendItemGlass(dynamic friend) {
    final heroTag = 'contact_avatar_${friend['friendId'] ?? friend['name']}';
    return GlassCard(
      config: const GlassConfig(
        blurSigma: 8.0,
        backgroundOpacity: 0.12,
        borderWidth: 1.0,
        borderRadius: BorderRadius.all(Radius.circular(LinyuRadius.medium)),
      ),
      margin: const EdgeInsets.symmetric(
        horizontal: LinyuSpacing.sm,
        vertical: LinyuSpacing.xs,
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: LinyuSpacing.base,
        vertical: LinyuSpacing.md,
      ),
      onTap: () => widget.controller.handlerFriendTapped(friend),
      child: Row(
        children: [
          // 头像 - Hero 共享元素过渡 (Req 9.4) + elevation 2 + 1px 半透明边框 (Req 9.1)
          Hero(
            tag: heroTag,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(
                    widget.theme.avatarRadiusFor(40)),
                border: Border.all(
                  color: Colors.white.withOpacity(0.6),
                  width: 1.0,
                ),
                boxShadow: LinyuShadows.low,
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(
                    widget.theme.avatarRadiusFor(40)),
                child: CustomPortrait(
                  url: friend['portrait'],
                  size: 40,
                  radius: widget.theme.avatarRadiusFor(40),
                ),
              ),
            ),
          ),
          const SizedBox(width: LinyuSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      friend['name'],
                      style: TextStyle(
                        fontSize: widget.theme.bodyFontSize,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    if (friend['remark'] != null &&
                        friend['remark']?.toString().trim() != '')
                      Text(
                        '(${friend['remark']})',
                        style: TextStyle(
                          fontSize: widget.theme.bodyFontSize,
                          fontWeight: FontWeight.w500,
                          color: Colors.grey[600],
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 粘性头部代理 - 液态玻璃背景 (Req 9.5)
class _GlassStickyHeaderDelegate extends SliverPersistentHeaderDelegate {
  final String letter;
  final Color primaryColor;
  final bool isDarkMode;

  _GlassStickyHeaderDelegate({
    required this.letter,
    required this.primaryColor,
    this.isDarkMode = false,
  });

  @override
  double get minExtent => 32.0;

  @override
  double get maxExtent => 32.0;

  @override
  Widget build(
      BuildContext context, double shrinkOffset, bool overlapsContent) {
    return ClipRRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          height: 32,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          decoration: BoxDecoration(
            color: isDarkMode
                ? const Color(0xFF1E1E1E).withOpacity(0.85)
                : Colors.white.withOpacity(0.75),
            border: Border(
              bottom: BorderSide(
                color: isDarkMode
                    ? const Color(0xFF3A3A3A).withOpacity(0.3)
                    : Colors.white.withOpacity(0.3),
                width: 0.5,
              ),
            ),
          ),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(
              letter,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: primaryColor,
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _GlassStickyHeaderDelegate oldDelegate) {
    return letter != oldDelegate.letter ||
        primaryColor != oldDelegate.primaryColor ||
        isDarkMode != oldDelegate.isDarkMode;
  }
}

/// 字母索引侧边栏 - 液态玻璃背景 (Req 9.2)
/// 触摸字母放大至 1.3 倍 (Req 9.3)
class _AlphabetSidebar extends StatefulWidget {
  final List<String> letters;
  final String? activeLetter;
  final ValueChanged<String> onLetterTouched;
  final VoidCallback onTouchEnd;
  final Color primaryColor;

  const _AlphabetSidebar({
    required this.letters,
    required this.activeLetter,
    required this.onLetterTouched,
    required this.onTouchEnd,
    required this.primaryColor,
  });

  @override
  State<_AlphabetSidebar> createState() => _AlphabetSidebarState();
}

class _AlphabetSidebarState extends State<_AlphabetSidebar> {
  String? _touchedLetter;

  void _handleVerticalDrag(DragUpdateDetails details) {
    final RenderBox? box = context.findRenderObject() as RenderBox?;
    if (box == null) return;
    final localPosition = box.globalToLocal(details.globalPosition);
    final letterHeight = box.size.height / widget.letters.length;
    final index = (localPosition.dy / letterHeight).floor();
    if (index >= 0 && index < widget.letters.length) {
      final letter = widget.letters[index];
      if (letter != _touchedLetter) {
        setState(() {
          _touchedLetter = letter;
        });
        widget.onLetterTouched(letter);
      }
    }
  }

  void _handleTapDown(TapDownDetails details) {
    final RenderBox? box = context.findRenderObject() as RenderBox?;
    if (box == null) return;
    final localPosition = box.globalToLocal(details.globalPosition);
    final letterHeight = box.size.height / widget.letters.length;
    final index = (localPosition.dy / letterHeight).floor();
    if (index >= 0 && index < widget.letters.length) {
      final letter = widget.letters[index];
      setState(() {
        _touchedLetter = letter;
      });
      widget.onLetterTouched(letter);
    }
  }

  void _handleTouchEnd() {
    setState(() {
      _touchedLetter = null;
    });
    widget.onTouchEnd();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onVerticalDragUpdate: _handleVerticalDrag,
      onVerticalDragEnd: (_) => _handleTouchEnd(),
      onVerticalDragCancel: _handleTouchEnd,
      onTapDown: _handleTapDown,
      onTapUp: (_) => _handleTouchEnd(),
      child: Center(
        child: ClipRRect(
          borderRadius: LinyuRadius.fullRadius,
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 4,
                vertical: 4,
              ),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.6),
                borderRadius: LinyuRadius.fullRadius,
                border: Border.all(
                  color: Colors.white.withOpacity(0.3),
                  width: 0.5,
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: widget.letters.map((letter) {
                  final isActive = _touchedLetter == letter ||
                      widget.activeLetter == letter;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    curve: Curves.easeOut,
                    // 触摸字母放大至 1.3 倍 (Req 9.3)
                    transform: Matrix4.identity()
                      ..scale(isActive ? 1.3 : 1.0),
                    transformAlignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 1.5,
                    ),
                    child: Text(
                      letter,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight:
                            isActive ? FontWeight.w700 : FontWeight.w500,
                        color: isActive
                            ? widget.primaryColor
                            : Colors.grey[600],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 搜索结果交错淡入动画 (Req 9.6)
/// 每项延迟 30-50ms 淡入入场
class _StaggeredSearchResults extends StatefulWidget {
  final List<Map<String, dynamic>> results;
  final dynamic theme;
  final ContactsLogic controller;
  final WidgetStateProperty<Color?> itemOverlayColor;
  final Widget Function(dynamic) buildFriendItem;
  final Widget Function(dynamic) buildGroupItem;

  const _StaggeredSearchResults({
    required this.results,
    required this.theme,
    required this.controller,
    required this.itemOverlayColor,
    required this.buildFriendItem,
    required this.buildGroupItem,
  });

  @override
  State<_StaggeredSearchResults> createState() =>
      _StaggeredSearchResultsState();
}

class _StaggeredSearchResultsState extends State<_StaggeredSearchResults>
    with TickerProviderStateMixin {
  late List<AnimationController> _controllers;
  late List<Animation<double>> _fadeAnimations;
  late List<Animation<Offset>> _slideAnimations;

  @override
  void initState() {
    super.initState();
    _initAnimations();
  }

  void _initAnimations() {
    final count = widget.results.length.clamp(0, 20);
    _controllers = List.generate(count, (index) {
      return AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 300),
      );
    });

    _fadeAnimations = _controllers.map((controller) {
      return Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(parent: controller, curve: Curves.easeOut),
      );
    }).toList();

    _slideAnimations = _controllers.map((controller) {
      return Tween<Offset>(
        begin: const Offset(0, 0.05),
        end: Offset.zero,
      ).animate(
        CurvedAnimation(parent: controller, curve: Curves.easeOut),
      );
    }).toList();

    // 交错启动动画，每项延迟 40ms (Req 9.6: 30-50ms)
    for (int i = 0; i < count; i++) {
      Future.delayed(Duration(milliseconds: 40 * i), () {
        if (mounted && i < _controllers.length) {
          _controllers[i].forward();
        }
      });
    }
  }

  @override
  void didUpdateWidget(covariant _StaggeredSearchResults oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.results.length != widget.results.length) {
      _disposeControllers();
      _initAnimations();
    }
  }

  void _disposeControllers() {
    for (final c in _controllers) {
      c.dispose();
    }
  }

  @override
  void dispose() {
    _disposeControllers();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics()),
      itemCount: widget.results.length,
      itemBuilder: (context, index) {
        final item = widget.results[index];
        Widget child;
        if (item['type'] == 'friend') {
          child = widget.buildFriendItem(item['data']);
        } else {
          child = widget.buildGroupItem(item['data']);
        }

        // 如果超出动画范围，直接显示
        if (index >= _controllers.length) {
          return child;
        }

        return FadeTransition(
          opacity: _fadeAnimations[index],
          child: SlideTransition(
            position: _slideAnimations[index],
            child: child,
          ),
        );
      },
    );
  }
}
