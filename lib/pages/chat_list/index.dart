import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:get/get.dart';
import 'package:linyu_mobile/components/app_bar_title/index.dart';
import 'package:linyu_mobile/components/custom_badge/index.dart';
import 'package:linyu_mobile/components/custom_portrait/index.dart';
import 'package:linyu_mobile/components/custom_search_box/index.dart';
import 'package:linyu_mobile/pages/chat_list/logic.dart';
import 'package:linyu_mobile/utils/string.dart';
import 'package:linyu_mobile/utils/date.dart';
import 'package:linyu_mobile/utils/getx_config/config.dart';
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

  Widget _buildChatItem(dynamic chat, String id) {
    return Slidable(
      key: ValueKey(id),
      closeOnScroll: true,
      endActionPane: ActionPane(
        motion: const DrawerMotion(),
        children: [
          SlidableAction(
            padding: const EdgeInsets.all(0),
            onPressed: (context) => controller.onTopStatus(id, chat['isTop']),
            backgroundColor: theme.primaryColor,
            foregroundColor: Colors.white,
            icon: chat['isTop'] ? Icons.push_pin_outlined : Icons.push_pin,
            label: chat['isTop'] ? '取消置顶' : '置顶',
            // flex: chat.isTop ? 3 : 2,
          ),
          SlidableAction(
            padding: const EdgeInsets.all(0),
            onPressed: (context) => controller.onDeleteChatList(id,
                targetId: (chat['fromId'] ?? chat['toId'] ?? '').toString()),
            backgroundColor: const Color(0xFFFF4C4C),
            foregroundColor: Colors.white,
            icon: Icons.delete,
            label: '删除',
            // flex: 2,
          ),
        ],
      ),
      child: Material(
        borderRadius: BorderRadius.zero,
        color: Colors.white,
        child: InkWell(
          onTapDown: (_) => controller.onPreviewChat(chat),
          onTap: () => controller.onTapToChat(chat),
          borderRadius: BorderRadius.zero,
          overlayColor: _itemOverlayColor,
          splashColor: theme.isWechat
              ? const Color(0x1F000000)
              : theme.primaryColor.withOpacity(0.15),
          highlightColor: theme.isWechat
              ? const Color(0x1F000000)
              : theme.primaryColor.withOpacity(0.15),
          splashFactory: InkRipple.splashFactory,
          enableFeedback: true,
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
                  CustomPortrait(url: chat['portrait'] ?? ''),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Text(
                                  StringUtil.isNotNullOrEmpty(chat['remark'])
                                      ? chat['remark']
                                      : chat['name'] ?? '',
                                  style: TextStyle(
                                    fontSize: theme.bodyFontSize,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(width: 5),
                                if (chat['type'] == 'group')
                                  const CustomBadge(text: '群'),
                              ],
                            ),
                            Text(
                              DateUtil.formatTime(chat['updateTime']),
                              style: TextStyle(
                                fontSize: theme.tinyFontSize,
                                color: Colors.grey[500],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                chat['name'] == null && chat['type'] == 'group'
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
                            if (chat['unreadNum'] > 0)
                              Container(
                                height: 18,
                                constraints: const BoxConstraints(minWidth: 18),
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 4),
                                decoration: const BoxDecoration(
                                  color: Color(0xFFFF4C4C),
                                  borderRadius:
                                      BorderRadius.all(Radius.circular(9)),
                                ),
                                child: Center(
                                  child: Text(
                                    chat['unreadNum'] < 99
                                        ? chat['unreadNum'].toString()
                                        : '99+',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 10,
                                    ),
                                  ),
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
      color: Colors.white,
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
        child: Scaffold(
          backgroundColor: theme.backgroundColor,
          appBar: AppBar(
            // leading: Container(
            //   margin: const EdgeInsets.only(left: 13.2, top: 10.8),
            //   child: CustomPortrait(
            //     url: globalData.currentAvatarUrl ?? '',
            //     size: 40,
            //     radius: 20,
            //     onTap: () => Scaffold.of(context).openDrawer(),
            //   ),
            // ),
            centerTitle: true,
            title: AppBarTitle(theme.isWechat ? '零风' : '聊天列表'),
            backgroundColor: theme.backgroundColor,
            actions: [
              Container(
                margin: const EdgeInsets.only(right: 6),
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
                child: IconButton(
                  padding: EdgeInsets.zero,
                  tooltip: '搜索',
                  icon: Icon(
                    theme.isWechat ? CupertinoIcons.search : Icons.search,
                    size: 18,
                    color: const Color(0xFF4C9BFF),
                  ),
                  onPressed: controller.onEnableSearch,
                ),
              ),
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
                        Icon(_scanIcon, size: 20),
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
                        Icon(_addUserIcon, size: 20),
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
                        Icon(_addGroupIcon, size: 20),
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
                horizontal:
                    theme.isWechat ? 0 : theme.pageHorizontalPadding),
            child: Column(
              children: [
                if (controller.isSearchMode)
                  AnimatedBuilder(
                    animation: Listenable.merge(
                        [controller.focusNode, controller.searchBoxController]),
                    builder: (context, child) {
                      return CustomSearchBox(
                        focusNode: controller.focusNode,
                        textEditingController:
                            controller.searchBoxController,
                        isCentered: false,
                        borderRadius: theme.searchBoxRadius,
                        showBorder: true,
                        onChanged: (value) => controller.onSearch(value),
                      );
                    },
                  ),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: theme.motionDurationMedium,
                    switchInCurve: theme.motionCurveEnter,
                    switchOutCurve: theme.motionCurveExit,
                    child: (controller.groupSearchList.isNotEmpty ||
                            controller.friendSearchList.isNotEmpty ||
                            controller.otherList.isNotEmpty ||
                            controller.topList.isNotEmpty)
                        ? RefreshIndicator(
                            key: const ValueKey('chat_list_content'),
                            onRefresh: () async {
                              controller.onGetChatList();
                              return Future.delayed(
                                  const Duration(milliseconds: 700));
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
                                          controller
                                              .groupSearchList.isNotEmpty) &&
                                      controller.searchBoxController.text
                                          .trim()
                                          .isNotEmpty) ...[
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 8.0),
                                      child: Text(
                                        "搜索结果",
                                        style: TextStyle(
                                          fontSize: theme.sectionTitleFontSize,
                                          fontWeight: FontWeight.bold,
                                          color: theme.primaryColor,
                                        ),
                                      ),
                                    ),
                                    ...controller.friendSearchList.map(
                                        (friend) => _buildSearchItem(
                                            friend, friend['friendId'])),
                                    ...controller.groupSearchList.map((group) =>
                                        _buildSearchItem(group, group['id'],
                                            isGroup: true)),
                                  ],
                                  if (controller.topList.isNotEmpty) ...[
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 8.0),
                                      child: Text(
                                        "置顶",
                                        style: TextStyle(
                                          fontSize: theme.sectionTitleFontSize,
                                          fontWeight: FontWeight.bold,
                                          color: theme.primaryColor,
                                        ),
                                      ),
                                    ),
                                    ...controller.topList.map((chat) =>
                                        _buildChatItem(chat, chat['id'])),
                                  ],
                                  if (controller.otherList.isNotEmpty) ...[
                                    if (!theme.isWechat)
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                            vertical: 8.0),
                                        child: Text(
                                          "全部",
                                          style: TextStyle(
                                            fontSize: theme.sectionTitleFontSize,
                                            fontWeight: FontWeight.bold,
                                            color: theme.primaryColor,
                                          ),
                                        ),
                                      ),
                                    ...controller.otherList.map((chat) =>
                                        _buildChatItem(chat, chat['id'])),
                                  ],
                                ],
                              ),
                            ),
                          )
                        : Center(
                            key: ValueKey(
                                'chat_list_empty_${controller.searchBoxController.text.trim().isNotEmpty}'),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Image.asset(
                                  'assets/images/empty-bg.png',
                                  width: 100,
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  controller.searchBoxController.text
                                          .trim()
                                          .isNotEmpty
                                      ? '未找到联系人或群聊'
                                      : (theme.isWechat ? '暂无聊天消息' : '暂无聊天记录~'),
                                  style: TextStyle(
                                      color: Colors.grey[600],
                                      fontSize: theme.bodyFontSize),
                                ),
                              ],
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}
