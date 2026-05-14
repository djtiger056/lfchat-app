import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:linyu_mobile/api/chat_list_api.dart';
import 'package:linyu_mobile/components/custom_flutter_toast/index.dart';
import 'package:linyu_mobile/utils/chat_frame_prefetch.dart';
import 'package:linyu_mobile/utils/db/message_db_service.dart';
import 'package:linyu_mobile/utils/getx_config/global_data.dart';
import 'package:linyu_mobile/utils/performance/performance_sampler.dart';
import 'package:linyu_mobile/utils/web_socket.dart';

class ChatListLogic extends GetxController {
  final _chatListApi = ChatListApi();
  final FocusNode focusNode = new FocusNode(skipTraversal: true);
  bool isSearchMode = false;
  bool _isNavigatingToChatFrame = false;
  late List<dynamic> topList = [];
  late List<dynamic> otherList = [];
  late List<dynamic> friendSearchList = [];
  late List<dynamic> groupSearchList = [];
  final _wsManager = Get.find<WebSocketUtil>();
  final _chatFramePrefetch = ChatFramePrefetch();
  StreamSubscription? _subscription;
  final TextEditingController searchBoxController = new TextEditingController();

  GlobalData get globalData => GetInstance().find<GlobalData>();

  void onGetChatList() async {
    try {
      final res = await _chatListApi.list();
      if (res['code'] == 0) {
        if (kDebugMode) print('获取聊天列表成功: ${res['data']}');
        topList = res['data']['tops'];
        otherList = res['data']['others'];
        _chatFramePrefetch.warmUpChatList([...topList, ...otherList]);
        update([const Key("chat_list")]);
      } else
      // 处理错误情况，比如提示用户
      if (kDebugMode) print('获取聊天列表失败: ${res['message']}');
    } catch (e) {
      // 捕获和处理异常
      if (kDebugMode) print('发生错误: $e');
    } finally {
      // 判断websocket是否连接
      if (!_wsManager.isConnected) _wsManager.connect();
    }
  }

  // 监听消息
  void eventListen() => _subscription = _wsManager.eventStream.listen((event) {
        if (event['type'] == 'on-receive-msg') {
          onGetChatList();
        }
      });

  void onTopStatus(String id, bool isTop) =>
      _chatListApi.top(id, !isTop).then((res) {
        if (res['code'] == 0) onGetChatList();
      });

  final _messageDb = MessageDbService();

  void onDeleteChatList(String id, {String? targetId}) =>
      _chatListApi.delete(id).then((res) {
        if (res['code'] == 0) {
          // 清理本地消息缓存
          if (targetId != null && targetId.isNotEmpty && _messageDb.isInitialized) {
            _messageDb.deleteConversation(targetId);
          }
          onGetChatList();
        }
      });

  void onSearch(String searchInfo) async {
    if (searchInfo.trim() == '') {
      friendSearchList.clear();
      groupSearchList.clear();
      onGetChatList();
      return;
    }
    final result = await _chatListApi.search(searchInfo);
    if (result['code'] == 0) {
      if (kDebugMode) print('搜索好友成功: ${result['data']}');
      topList = [];
      otherList = [];
      friendSearchList = result['data']['friend'];
      groupSearchList = result['data']['group'];
      update([const Key("chat_list")]);
    }
  }

  void onEnableSearch() {
    if (isSearchMode) {
      focusNode.requestFocus();
      return;
    }
    isSearchMode = true;
    update([const Key("chat_list")]);
    Future.delayed(const Duration(milliseconds: 60), () {
      if (!focusNode.hasFocus) focusNode.requestFocus();
    });
  }

  void onCancelSearch() {
    searchBoxController.clear();
    friendSearchList.clear();
    groupSearchList.clear();
    isSearchMode = false;
    focusNode.unfocus();
    onGetChatList();
    update([const Key("chat_list")]);
  }

  void onTapSearchFriend(dynamic chatObject) async {
    if (kDebugMode) print('tap search friend: $chatObject');
    try {
      final result =
          await _chatListApi.create(chatObject['friendId'], type: 'user');
      if (result['code'] == 0) {
        if (kDebugMode) print('创建聊天成功: ${result['data']}');
        await _navigateToChatFrame(result['data']);
      } else {
        PerformanceSampler.cancelChatFrameSwitch();
        if (kDebugMode) print('创建聊天失败: ${result['message']}');
      }
    } catch (e) {
      // 捕获和处理异常
      PerformanceSampler.cancelChatFrameSwitch();
      if (kDebugMode) print('发生错误: $e');
    }
  }

  void onPreviewChat(dynamic chat) {
    _chatFramePrefetch.warmUpChat(chat);
  }

  void onPreviewSearchItem(dynamic chatObject) {
    _chatFramePrefetch.warmUpChat(chatObject);
  }

  void onTapSearchGroup(dynamic chatObject) async {
    if (kDebugMode) print('tap search friend: $chatObject');
    try {
      final result = await _chatListApi.create(chatObject['id'], type: 'group');
      if (result['code'] == 0) {
        if (kDebugMode) print('创建聊天成功: ${result['data']}');
        await _navigateToChatFrame(result['data']);
      } else {
        PerformanceSampler.cancelChatFrameSwitch();
        if (kDebugMode) print('创建聊天失败: ${result['message']}');
      }
    } catch (e) {
      // 捕获和处理异常
      PerformanceSampler.cancelChatFrameSwitch();
      if (kDebugMode) print('发生错误: $e');
    }
  }

  void onTapToChat(dynamic chat) async {
    await _navigateToChatFrame(chat, refreshOnReturn: true);
  }

  Future<void> _navigateToChatFrame(
    dynamic chatInfo, {
    bool refreshOnReturn = false,
  }) async {
    if (_isNavigatingToChatFrame) return;
    if (chatInfo is! Map) {
      CustomFlutterToast.showErrorToast('聊天信息异常，请稍后重试');
      return;
    }

    _isNavigatingToChatFrame = true;
    try {
      _chatFramePrefetch.warmUpChat(chatInfo);
      PerformanceSampler.startChatFrameSwitch();
      await Get.toNamed('/chat_frame', arguments: {'chatInfo': chatInfo});
      if (refreshOnReturn) {
        onGetChatList();
        focusNode.unfocus();
      }
    } catch (e) {
      PerformanceSampler.cancelChatFrameSwitch();
      if (kDebugMode) print('进入聊天页失败: $e');
      CustomFlutterToast.showErrorToast('进入聊天页失败: $e');
    } finally {
      _isNavigatingToChatFrame = false;
      // 判断websocket是否连接
      if (!_wsManager.isConnected) _wsManager.connect();
    }
  }

  @override
  void onInit() {
    super.onInit();
    eventListen();
  }

  @override
  void onClose() {
    focusNode.dispose();
    searchBoxController.dispose();
    _subscription?.cancel();
    super.onClose();
  }
}
