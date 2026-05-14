import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:linyu_mobile/components/app_bar_title/index.dart';
import 'package:linyu_mobile/components/custom_badge/index.dart';
import 'package:linyu_mobile/components/custom_portrait/index.dart';
import 'package:linyu_mobile/components/custom_search_box/index.dart';
import 'package:linyu_mobile/components/custom_text_button/index.dart';
import 'package:linyu_mobile/components/custom_tip/index.dart';
import 'package:linyu_mobile/pages/contacts/logic.dart';
import 'package:linyu_mobile/utils/getx_config/config.dart';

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
    // 按名字排序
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
    // 按字母排序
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
        return _buildFriendListAlphabetical();
      case '分组':
        return _buildGroupView();
      default:
        return Container();
    }
  }

  /// 我的好友 - 按字母排序展示（类似QQ）
  Widget _buildFriendListAlphabetical() {
    final allFriends = _getAllFriendsSorted();
    final grouped = _groupByFirstLetter(allFriends);

    return RefreshIndicator(
      onRefresh: () async {
        controller.onFriendList();
        return Future.delayed(const Duration(milliseconds: 700));
      },
      color: theme.primaryColor,
      child: allFriends.isEmpty
          ? ListView(
              physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics()),
              children: [
                SizedBox(height: 360, child: _buildEmptyState('暂无联系人')),
              ],
            )
          : ListView.builder(
              physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics()),
              itemCount: grouped.length,
              itemBuilder: (context, sectionIndex) {
                final letter = grouped.keys.elementAt(sectionIndex);
                final friends = grouped[letter]!;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 字母标题
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 6),
                      color: const Color(0xFFF5F7FA),
                      child: Text(
                        letter,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: theme.primaryColor,
                        ),
                      ),
                    ),
                    // 该字母下的好友
                    ...friends.map((friend) => Container(
                          padding: EdgeInsets.symmetric(
                              horizontal: _listOuterHorizontalPadding),
                          child: _buildFriendItem(friend),
                        )),
                  ],
                );
              },
            ),
    );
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
              child: _buildFriendItem(friend),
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
      color: Colors.white,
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
        color: Colors.white,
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
        backgroundColor: Colors.white,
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

  Widget _buildFriendItem(dynamic friend) => Material(
        borderRadius: BorderRadius.zero,
        color: Colors.white,
        child: InkWell(
          onLongPress: () => _showDeleteGroupBottomSheet(friend),
          onTap: () => controller.handlerFriendTapped(friend),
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
                  CustomPortrait(url: friend['portrait']),
                  const SizedBox(width: 12),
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
                                ),
                              ),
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

  PopupMenuEntry<int> _buildPopupDivider() => PopupMenuItem<int>(
        enabled: false,
        height: 1,
        child: Container(
          height: 1,
          padding: const EdgeInsets.all(0),
          color: theme.dividerColor,
        ),
      );

  @override
  init(BuildContext context) => controller.init();

  @override
  Widget buildWidget(BuildContext context) => Scaffold(
        backgroundColor: theme.backgroundColor,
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
          backgroundColor: theme.backgroundColor,
          actions: [
            Container(
              margin: const EdgeInsets.only(right: 12),
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: const Color(0xFFE8F4FD),
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF4C9BFF).withOpacity(0.12),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                    spreadRadius: -1,
                  ),
                ],
              ),
              child: PopupMenuButton(
                padding: EdgeInsets.zero,
                icon: const Icon(
                  CupertinoIcons.plus,
                  size: 18,
                  color: Color(0xFF4C9BFF),
                ),
                offset: const Offset(0, 50),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(theme.popupMenuRadius),
                ),
                color: const Color(0xFFFFFFFF),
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
                Expanded(
                  child: AnimatedSwitcher(
                    duration: theme.motionDurationMedium,
                    switchInCurve: theme.motionCurveEnter,
                    switchOutCurve: theme.motionCurveExit,
                    child: ListView(
                      key: const ValueKey('contacts_search_list'),
                      children: [
                        ...controller.friendSearchList
                            .map((friend) => _buildFriendItem(friend)),
                        ...controller.groupSearchList
                            .map((group) => _buildChatGroupItem(group)),
                      ],
                    ),
                  ),
                )
              ],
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
      );
}
