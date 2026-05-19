import 'dart:convert';

import 'package:custom_pop_up_menu_fork/custom_pop_up_menu.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:linyu_mobile/components/custom_flutter_toast/index.dart';
import 'package:linyu_mobile/components/custom_portrait/index.dart';
import 'package:linyu_mobile/components/custom_text_button/index.dart';
import 'package:linyu_mobile/pages/chat_frame/chat_content/call.dart';
import 'package:linyu_mobile/pages/chat_frame/chat_content/financial.dart';
import 'package:linyu_mobile/pages/chat_frame/chat_content/file.dart';
import 'package:linyu_mobile/pages/chat_frame/chat_content/glass_context_menu.dart';
import 'package:linyu_mobile/pages/chat_frame/chat_content/image.dart';
import 'package:linyu_mobile/pages/chat_frame/chat_content/retraction.dart';
import 'package:linyu_mobile/pages/chat_frame/chat_content/system.dart';
import 'package:linyu_mobile/pages/chat_frame/chat_content/time.dart';
import 'package:linyu_mobile/pages/chat_frame/chat_content/voice.dart';
import 'package:linyu_mobile/utils/date.dart';
import 'package:linyu_mobile/utils/getx_config/config.dart';

import 'text.dart';

typedef CallBack = dynamic Function(dynamic data);

class ChatMessage extends StatelessThemeWidget {
  const ChatMessage({
    super.key,
    required this.msg,
    required this.chatInfo,
    required this.member,
    this.chatPortrait = '',
    this.onTapCopy,
    this.onTapRepost,
    this.onTapDelete,
    this.onTapRetract,
    this.onTapCite,
    this.onTapMsg,
    this.reEdit,
    this.onTapVoiceToText,
    this.onTapVoiceHiddenText,
    this.onTapMultipleChoice,
    this.onTapRemind,
    this.onTapSearch,
    this.onTapFavorite,
    this.onTapChatPortrait,
    this.onDoubleTapChatPortrait,
    this.onLongPressChatPortrait,
    this.onRetryMsg,
  });

  // 消息内容以及聊天信息
  final Map<String, dynamic> msg, chatInfo;

  // 群聊成员信息
  final Map<String, dynamic>? member;

  // 聊天头像
  final String? chatPortrait;

  // 当单击消息时触发的回调
  final void Function()? onTapMsg, reEdit;

  // 当点击聊天头像回调
  final void Function(dynamic msg)? onTapChatPortrait,
      // 当双击聊天头像回调
      onDoubleTapChatPortrait,
      // 当长按聊天头像回调
      onLongPressChatPortrait;

  // 当点击复制菜单项时触发的回调
  final CallBack? onTapCopy;

  // 转发回调
  final CallBack? onTapRepost;

  // 收藏回调（未实现）
  final CallBack? onTapFavorite;

  // 删除回调（未实现）
  final CallBack? onTapDelete;

  // 撤回回调
  final CallBack? onTapRetract;

  // 引用回调（未实现）
  final CallBack? onTapCite;

  // 转文字回调（语音消息）
  final CallBack? onTapVoiceToText;

  // 隐藏文字回调（语音消息）
  final CallBack? onTapVoiceHiddenText;

  // 多选回调（未实现）
  final CallBack? onTapMultipleChoice;

  // 提醒回调（未实现）
  final CallBack? onTapRemind;

  // 点击搜一搜回调（未实现）
  final CallBack? onTapSearch;

  // 重试发送失败消息的回调
  final void Function(Map<String, dynamic> msg)? onRetryMsg;

  // 处理群聊消息的显示名称
  String _handlerGroupDisplayName() {
    // 检查 member 是否为 null
    if (member == null) return msg['msgContent']?['formUserName'] ?? '';
    // 尝试从 member 中获取优先属性
    try {
      return member?.containsKey('groupName') == true &&
              member!['groupName'] != null
          ? member!['groupName']!
          : member?.containsKey('remark') == true && member!['remark'] != null
              ? member!['remark']!
              : member!['name'] ?? '';
    } catch (e) {
      // 异常处理：返回一个空字符串或增加日志记录
      debugPrint('Error fetching display name: $e');
      CustomFlutterToast.showErrorToast('Error fetching display name :$e');
      return '';
    }
  }

  // 长按消息弹出菜单项
  List<PopMenuItemModel> _menuItems(String type, {bool? toText = true}) {
    final isWechat = theme.isWechat;
    return [
      if (type == 'text')
        PopMenuItemModel(
          title: '复制',
          icon: isWechat ? CupertinoIcons.doc_on_doc : Icons.content_copy,
          callback: (data) {
            debugPrint("data: ${data.toString()}");
            onTapCopy?.call(data);
          },
        ),
      if (type == 'voice' && toText!)
        PopMenuItemModel(
          title: '转文字',
          icon: isWechat ? CupertinoIcons.textformat : Icons.text_fields,
          callback: (data) {
            debugPrint("data: ${data.toString()}");
            onTapVoiceToText?.call(data);
          },
        ),
      if (type == 'voice' && !toText!)
        PopMenuItemModel(
          title: '隐藏',
          icon: isWechat
              ? CupertinoIcons.eye_slash
              : Icons.high_quality,
          callback: (data) {
            debugPrint("data: ${data.toString()}");
            onTapVoiceHiddenText?.call(data);
          },
        ),
      if (type != 'call')
        PopMenuItemModel(
            title: '转发',
            icon: isWechat ? CupertinoIcons.arrowshape_turn_up_right : Icons.send_sharp,
            callback: (data) {
              debugPrint("data: ${data.toString()}");
              onTapRepost?.call(data);
            }),
      if (!isWechat)
        PopMenuItemModel(
            title: '收藏',
            icon: Icons.collections,
            callback: (data) {
              debugPrint("data: ${data.toString()}");
              onTapFavorite?.call(data);
            }),
      PopMenuItemModel(
          title: '删除',
          icon: isWechat ? CupertinoIcons.delete : Icons.delete,
          callback: (data) {
            debugPrint("data: ${data.toString()}");
            onTapDelete?.call(data);
          }),
      if (msg['fromId'] == globalData.currentUserId)
        PopMenuItemModel(
            title: '撤回',
            icon: isWechat ? CupertinoIcons.arrow_uturn_left : Icons.reply_all,
            callback: (data) {
              debugPrint("data: ${data.toString()}");
              onTapRetract?.call(data);
            }),
      if (!isWechat)
        PopMenuItemModel(
            title: '多选',
            icon: Icons.playlist_add_check,
            callback: (data) {
              debugPrint("data: ${data.toString()}");
              onTapMultipleChoice?.call(data);
            }),
      if (!isWechat)
        PopMenuItemModel(
            title: '引用',
            icon: Icons.format_quote,
            callback: (data) {
              debugPrint("data: ${data.toString()}");
              onTapCite?.call(data);
            }),
      if (!isWechat)
        PopMenuItemModel(
            title: '提醒',
            icon: Icons.add_alert,
            callback: (data) {
              debugPrint("data: ${data.toString()}");
              onTapRemind?.call(data);
            }),
      if (!isWechat)
        PopMenuItemModel(
            title: '搜一搜',
            icon: Icons.search,
            callback: (data) {
              debugPrint("data: ${data.toString()} ");
              onTapSearch?.call(data);
            }),
    ];
  }

  // 长按消息弹出玻璃风格菜单项（用于 GlassContextMenu）
  List<GlassMenuItemModel> _glassMenuItems(String type,
      {bool? toText = true}) {
    final isWechat = theme.isWechat;
    return [
      if (type == 'text')
        GlassMenuItemModel(
          title: '复制',
          icon: isWechat ? CupertinoIcons.doc_on_doc : Icons.content_copy,
          onTap: () => onTapCopy?.call(msg),
        ),
      if (type == 'voice' && toText!)
        GlassMenuItemModel(
          title: '转文字',
          icon: isWechat ? CupertinoIcons.textformat : Icons.text_fields,
          onTap: () => onTapVoiceToText?.call(msg),
        ),
      if (type == 'voice' && !toText!)
        GlassMenuItemModel(
          title: '隐藏',
          icon: isWechat ? CupertinoIcons.eye_slash : Icons.high_quality,
          onTap: () => onTapVoiceHiddenText?.call(msg),
        ),
      if (type != 'call')
        GlassMenuItemModel(
          title: '转发',
          icon: isWechat
              ? CupertinoIcons.arrowshape_turn_up_right
              : Icons.send_sharp,
          onTap: () => onTapRepost?.call(msg),
        ),
      if (!isWechat)
        GlassMenuItemModel(
          title: '收藏',
          icon: Icons.collections,
          onTap: () => onTapFavorite?.call(msg),
        ),
      GlassMenuItemModel(
        title: '删除',
        icon: isWechat ? CupertinoIcons.delete : Icons.delete,
        onTap: () => onTapDelete?.call(msg),
      ),
      if (msg['fromId'] == globalData.currentUserId)
        GlassMenuItemModel(
          title: '撤回',
          icon: isWechat ? CupertinoIcons.arrow_uturn_left : Icons.reply_all,
          onTap: () => onTapRetract?.call(msg),
        ),
      if (!isWechat)
        GlassMenuItemModel(
          title: '多选',
          icon: Icons.playlist_add_check,
          onTap: () => onTapMultipleChoice?.call(msg),
        ),
      if (!isWechat)
        GlassMenuItemModel(
          title: '引用',
          icon: Icons.format_quote,
          onTap: () => onTapCite?.call(msg),
        ),
      if (!isWechat)
        GlassMenuItemModel(
          title: '提醒',
          icon: Icons.add_alert,
          onTap: () => onTapRemind?.call(msg),
        ),
      if (!isWechat)
        GlassMenuItemModel(
          title: '搜一搜',
          icon: Icons.search,
          onTap: () => onTapSearch?.call(msg),
        ),
    ];
  }

  // 根据消息类型获取组件
  Widget _getComponentByType(Map<String, dynamic> msg, bool isRight) {
    String? type = msg['msgContent']['type'];
    Map<String, dynamic>? content;
    if (type == 'voice') content = jsonDecode(msg['msgContent']['content']);
    final messageMap = {
      'text': (String? username) => TextMessage(value: msg, isRight: isRight),
      'file': (String? username) => FileMessage(value: msg, isRight: isRight),
      'video': (String? username) => FileMessage(value: msg, isRight: isRight),
      'img': (String? username) => ImageMessage(value: msg, isRight: isRight),
      'retraction': (String? username) => RetractionMessage(
            isRight: isRight,
            userName: username,
          ),
      'voice': (String? username) => VoiceMessage(value: msg, isRight: isRight),
      'call': (String? username) => CallMessage(value: msg, isRight: isRight),
      'red_packet': (String? username) =>
          FinancialMessage(value: msg, isRight: isRight),
      'transfer': (String? username) =>
          FinancialMessage(value: msg, isRight: isRight),
    };

    if (messageMap.containsKey(type)) {
      final messageWidget =
          messageMap[type]!(msg['msgContent']['formUserName']);
      return type == 'retraction' || chatInfo['name'] == null
          ? messageWidget
          : GlassContextMenu(
              onTap: () {
                if (kDebugMode) print('点击消息 :$msg');
                onTapMsg?.call();
              },
              menuItems: _glassMenuItems(type!,
                  toText: content != null
                      ? content['text'] == null || content['text'].isEmpty
                      : false),
              child: messageWidget,
            );
    } else
      // 异常处理
      return const Text('暂不支持该消息类型');
  }

  // 构建聊天头像
  Widget _buildChatPortrait(dynamic msg, bool isRight, bool isGroup) {
    String? avatarUrl;
    try {
      // 获取头像 URL
      avatarUrl = isRight
          ? globalData.currentAvatarUrl
          : isGroup && !isRight
              ? msg['msgContent']['formUserPortrait']
              : chatPortrait;

      // 检查头像 URL 是否有效
      if (avatarUrl == null || avatarUrl.isEmpty) {
        throw Exception('头像 URL 无效');
      }
    } catch (e) {
      debugPrint('获取头像出错: $e');
      CustomFlutterToast.showErrorToast('获取头像出错: $e');
      avatarUrl = chatPortrait; // 使用默认头像作为后备
    }

    return CustomPortrait(
      url: avatarUrl!,
      size: 40,
      onTap: () {
        if (kDebugMode) print('点击头像 :$msg');
        onTapChatPortrait?.call(msg);
      },
      onDoubleTap: () {
        if (kDebugMode) print('双击头像 :$msg');
        onDoubleTapChatPortrait?.call(msg);
      },
      onLongPress: () {
        if (kDebugMode) print('长按头像 :$msg');
        onLongPressChatPortrait?.call(msg);
      },
    );
  }

  // 构建发送状态指示器（仅自己发送的消息显示）
  Widget _buildSendStatusIndicator() {
    final sendStatus = (msg['_sendStatus'] ?? 'success').toString();
    if (sendStatus == 'sending') {
      return Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: SizedBox(
          width: 14,
          height: 14,
          child: CircularProgressIndicator(
            strokeWidth: 1.5,
            valueColor: AlwaysStoppedAnimation<Color>(
              const Color(0xFF999999),
            ),
          ),
        ),
      );
    }
    if (sendStatus == 'failed') {
      return GestureDetector(
        onTap: () => onRetryMsg?.call(Map<String, dynamic>.from(msg)),
        child: const Padding(
          padding: EdgeInsets.only(bottom: 4),
          child: Icon(
            Icons.error_outline,
            color: Colors.red,
            size: 18,
          ),
        ),
      );
    }
    return const SizedBox.shrink();
  }

  @override
  Widget build(BuildContext context) {
    bool isRight = msg['fromId'] == globalData.currentUserId;
    bool isRetract = msg['msgContent']['type'] == 'retraction';
    bool isShowTime = msg['isShowTime'] == true;
    bool isGroupChat = chatInfo['type'] == 'group';
    bool isUserChat = chatInfo['type'] == 'user';
    bool isSystemMsg = msg['type'] == 'system';
    String displayName = isGroupChat ? _handlerGroupDisplayName() : '';

    return Column(
      children: [
        // 时间组件
        if (isShowTime)
          TimeContent(value: DateUtil.formatTime(msg['createTime'])),
        // 系统消息
        if (isSystemMsg) SystemMessage(value: msg['msgContent'] ?? ''),
        // 群聊消息
        if (isGroupChat && !isSystemMsg)
          Align(
            alignment: isRight ? Alignment.centerRight : Alignment.centerLeft,
            child: Row(
              mainAxisAlignment: isRetract
                  ? MainAxisAlignment.center
                  : (isRight ? MainAxisAlignment.end : MainAxisAlignment.start),
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!isRight && !isRetract)
                  _buildChatPortrait(msg, isRight, true),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: isRight
                      ? CrossAxisAlignment.end
                      : CrossAxisAlignment.start,
                  children: [
                    if (!isRetract)
                      Text(
                        displayName,
                        style: TextStyle(
                            color: const Color(0xFF999999),
                            fontSize: theme.captionFontSize),
                      ),
                    const SizedBox(height: 4),
                    // 消息组件
                    _getComponentByType(msg, isRight),
                  ],
                ),
                if (isRetract &&
                    isRight &&
                    msg['msgContent']['ext'] == 'text') ...[
                  const SizedBox(width: 1.2),
                  Column(
                    children: [
                      const SizedBox(height: 6),
                      CustomTextButton(
                        '重新编辑',
                        fontSize: 12,
                        onTap: () {
                          debugPrint("重新编辑");
                          reEdit?.call();
                        },
                      ),
                    ],
                  ),
                ],
                const SizedBox(width: 5),
                if (isRight && !isRetract) ...[
                  // 发送状态指示器（群聊）
                  Padding(
                    padding: const EdgeInsets.only(top: 22, right: 2),
                    child: _buildSendStatusIndicator(),
                  ),
                  _buildChatPortrait(msg, isRight, true),
                ],
              ],
            ),
          ),
        // 私聊消息
        if (isUserChat)
          Align(
            alignment: isRight ? Alignment.centerRight : Alignment.centerLeft,
            child: Row(
              mainAxisAlignment: isRetract
                  ? MainAxisAlignment.center
                  : (isRight ? MainAxisAlignment.end : MainAxisAlignment.start),
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!isRight && !isRetract)
                  _buildChatPortrait(msg, isRight, false),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: isRight
                      ? CrossAxisAlignment.end
                      : CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 4),
                    // 消息组件
                    _getComponentByType(msg, isRight),
                  ],
                ),
                if (isRetract &&
                    isRight &&
                    msg['msgContent']['ext'] == 'text') ...[
                  const SizedBox(width: 1),
                  Column(
                    children: [
                      const SizedBox(height: 1.2),
                      CustomTextButton(
                        '重新编辑',
                        fontSize: 12,
                        onTap: () {
                          debugPrint("重新编辑");
                          reEdit?.call();
                        },
                      ),
                    ],
                  ),
                ],
                const SizedBox(width: 8),
                if (isRight && !isRetract) ...[
                  // 发送状态指示器（私聊）
                  Padding(
                    padding: const EdgeInsets.only(top: 14, right: 2),
                    child: _buildSendStatusIndicator(),
                  ),
                  _buildChatPortrait(msg, isRight, false),
                ],
              ],
            ),
          ),
        const SizedBox(height: 12),
      ],
    );
  }
}
