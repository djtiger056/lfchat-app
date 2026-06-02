import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart'
    show
        BoolExtension,
        DoubleExtension,
        Get,
        GetNavigation,
        Inst,
        RxBool,
        RxDouble,
        RxString,
        StringExtension;
import 'package:image_picker/image_picker.dart';
import 'package:linyu_mobile/api/chat_group_member.dart';
import 'package:linyu_mobile/api/chat_list_api.dart';
import 'package:linyu_mobile/api/friend_api.dart';
import 'package:linyu_mobile/api/msg_api.dart';
import 'package:linyu_mobile/api/video_api.dart';
import 'package:linyu_mobile/components/custom_flutter_toast/index.dart';
import 'package:linyu_mobile/services/account_balance_service.dart';
import 'package:linyu_mobile/utils/string.dart';
import 'package:linyu_mobile/utils/crop_picture.dart';
import 'package:linyu_mobile/utils/extension.dart';
import 'package:dio/dio.dart' show MultipartFile, FormData;
import 'package:linyu_mobile/utils/getx_config/config.dart';
import 'package:linyu_mobile/utils/media_compress_service.dart';
import 'package:linyu_mobile/utils/media_local_cache_service.dart';
import 'package:linyu_mobile/utils/network_url_resolver.dart';
import 'package:linyu_mobile/utils/db/message_db_service.dart';

import 'index.dart';

class ChatFrameLogic extends Logic<ChatFramePage> {
  static const int _snapshotTtlMs = 5 * 60 * 1000;
  static final Map<String, _ChatFrameSnapshot> _messageSnapshots =
      <String, _ChatFrameSnapshot>{};

  // 后端接口
  final _msgApi = MsgApi();
  final _chatListApi = ChatListApi();
  // final _wsManager = WebSocketUtil();
  final _videoApi = VideoApi();
  final _chatGroupMemberApi = ChatGroupMemberApi();
  final _friendApi = new FriendApi();
  final _mediaCacheService = MediaLocalCacheService();
  final _mediaCompressService = MediaCompressService();
  final _messageDb = MessageDbService();
  final _accountBalanceService = Get.find<AccountBalanceService>();
  final RxBool isVideoCompressing = false.obs;
  final RxDouble videoCompressProgress = 0.0.obs;

  /// 上传进度追踪：msgId -> progress (0.0 - 1.0)
  /// 用于图片/文件上传环形进度指示器 (Req 8.6)
  final Map<String, RxDouble> uploadProgress = {};

  /// 上传状态追踪：msgId -> status ('uploading' | 'success' | 'failed')
  /// 用于上传失败状态图标 + 重试入口 (Req 8.7)
  final Map<String, RxString> uploadStatus = {};

  /// 获取消息的上传进度
  double getUploadProgress(String msgId) {
    return uploadProgress[msgId]?.value ?? 0.0;
  }

  /// 获取消息的上传状态
  String getUploadStatus(String msgId) {
    return uploadStatus[msgId]?.value ?? 'success';
  }

  /// 重试上传失败的消息
  void retryUpload(String msgId) {
    final failedUpload = _failedUploads[msgId];
    if (failedUpload != null) {
      uploadStatus[msgId]?.value = 'uploading';
      uploadProgress[msgId]?.value = 0.0;
      update([const Key('chat_frame')]);
      _retryMediaUpload(msgId, failedUpload);
    }
  }

  /// 存储失败上传的信息，用于重试
  final Map<String, Map<String, dynamic>> _failedUploads = {};

  /// 重试媒体上传
  Future<void> _retryMediaUpload(
      String msgId, Map<String, dynamic> uploadInfo) async {
    try {
      final filePath = uploadInfo['filePath'] as String;
      final fileName = uploadInfo['fileName'] as String;
      final fileData =
          await MultipartFile.fromFile(filePath, filename: fileName);
      Map<String, dynamic> map = {
        "file": fileData,
        'msgId': msgId,
      };
      FormData formData = FormData.fromMap(map);
      await _msgApi.sendMediaWithProgress(
        formData,
        onSendProgress: (sent, total) {
          if (total > 0) {
            uploadProgress[msgId]?.value = sent / total;
            update([const Key('chat_frame')]);
          }
        },
      );
      uploadStatus[msgId]?.value = 'success';
      _failedUploads.remove(msgId);
      update([const Key('chat_frame')]);
    } catch (e) {
      uploadStatus[msgId]?.value = 'failed';
      update([const Key('chat_frame')]);
      if (kDebugMode) print('重试上传失败: $e');
    }
  }

  void cancelVideoCompress() async {
    if (!isVideoCompressing.value) return;
    await _mediaCompressService.cancelVideoCompression();
  }

  // 输入框控制器
  final TextEditingController msgContentController = TextEditingController();

  // 滑动控制器
  final ScrollController scrollController = ScrollController();

  // 焦点
  final FocusNode focusNode = FocusNode(skipTraversal: true);
  bool _isFocusNodeDisposed = false;
  bool get isFocusNodeDisposed => _isFocusNodeDisposed;
  final RxString panelType = "none".obs;
  late Map<String, dynamic> members = {};

  // 消息记录
  late List<dynamic> msgList = [];
  late String _targetId = '';
  late dynamic chatInfo = {_targetId: ''};

  // 发送状态
  late RxBool isSend = false.obs;

  // 录制状态
  late RxBool isRecording = false.obs;
  late RxBool isAiCalling = false.obs;
  late RxString aiCallState = 'idle'.obs;
  late RxBool isAiMuted = false.obs;
  late RxBool isAiSpeakerOn = true.obs;
  late RxBool isReadOnly = false.obs;

  // 滚动位置追踪 - 用于新消息自动滚动逻辑
  final RxBool isAtBottom = true.obs;
  final RxBool showNewMessageIndicator = false.obs;
  int _unreadNewMessageCount = 0;
  int get unreadNewMessageCount => _unreadNewMessageCount;

  /// 判断当前是否在底部（允许50px的容差）
  bool _checkIsAtBottom() {
    if (!scrollController.hasClients) return true;
    final position = scrollController.position;
    return (position.maxScrollExtent - position.pixels) <= 50;
  }

  /// 滚动到底部并清除新消息提示
  void scrollToBottomAndDismiss() {
    showNewMessageIndicator.value = false;
    _unreadNewMessageCount = 0;
    scrollBottom(animated: true, force: true);
  }

  // 用于信息监听
  StreamSubscription? _subscription;
  final List<Timer> _scrollBottomTimers = [];
  int _scrollActionVersion = 0;
  double _lastKeyboardInset = 0;
  bool _keyboardWasVisible = false;
  int _recordRequestVersion = 0;
  int _backgroundResolveVersion = 0;
  bool _isLoadingMore = false;
  bool _hasInitialMessageLoaded = false;
  bool _keepBottomLocked = false;
  Timer? _bottomLockTimer;
  double _lastAutoScrollTargetExtent = 0;

  bool get hasInitialMessageLoaded => _hasInitialMessageLoaded;

  // 聊天背景
  String _chatBackground = '';
  String _chatBackgroundDisplay = '';
  String get chatBackground => _chatBackground;
  String get chatBackgroundDisplay => _chatBackgroundDisplay;
  set chatBackground(String value) {
    final nextBackground = value.trim();
    if (_chatBackground == nextBackground) return;
    _chatBackground = nextBackground;
    _chatBackgroundDisplay = nextBackground;
    _resolveChatBackgroundDisplay();
  }

  // 分页相关
  final int _num = 20;
  int _index = 0;
  bool isLoading = false;
  bool hasMore = true;

  static void clearMessageSnapshot(String targetId) {
    if (targetId.trim().isEmpty) return;
    _messageSnapshots.remove(targetId.trim());
  }

  // 是否为好友
  bool _isFriend = true;
  bool get isFriend => _isFriend;
  set isFriend(bool value) {
    _isFriend = value;
    update([const Key('chat_frame')]);
  }

  // 消息已读
  Future<void> _onRead(String? targetId) async {
    final String readTargetId = (targetId ?? _targetId).toString().trim();
    if (readTargetId.isEmpty) {
      if (kDebugMode) print('onRead skipped: empty targetId');
      return;
    }
    try {
      if (kDebugMode) print('onRead:$readTargetId');
      await _chatListApi.read(readTargetId);
      await globalData.onGetUserUnreadInfo();
    } catch (e) {
      if (kDebugMode) print('标记为已读失败(忽略，不影响页面): $e');
    }
  }

  // 监听消息
  void _eventListen() => _subscription = wsManager.eventStream.listen((event) {
        if (event['type'] == 'on-receive-msg') {
          final data = event['content'];
          try {
            bool isRelevantMsg =
                (data['fromId'] == _targetId && data['source'] == 'user') ||
                    (data['toId'] == _targetId && data['source'] == 'group') ||
                    (data['fromId'] == globalData.currentUserId &&
                        data['toId'] == _targetId);
            if (isRelevantMsg) {
              if (data['msgContent']['type'] == 'retraction') {
                msgList = msgList.replace(newValue: data);
                // 同步更新本地数据库
                if (_messageDb.isInitialized) {
                  _messageDb.updateMessage(_targetId, data);
                }
                _onRead(null);
                _saveMessageSnapshot();
                update([const Key('chat_frame')]);
                return;
              }
              _onRead(null);
              _msgListAddMsg(event['content']);
            }
          } catch (e) {
            CustomFlutterToast.showErrorToast('处理消息时发生错误: $e');
          }
        }
      }, onError: (error) {
        CustomFlutterToast.showErrorToast('WebSocket发生错误: $error');
        if (!wsManager.isConnected) wsManager.connect();
      });

  // 获取群成员
  void _onGetMembers() async {
    if (chatInfo['type'] == 'group')
      await _chatGroupMemberApi.list(_targetId).then((res) {
        if (res['code'] == 0) {
          members = res['data'];
          update([const Key('chat_frame')]);
        }
      });
  }

  // 获取消息记录
  Future<void> _onGetMsgRecode({int? index}) async {
    if (_targetId.trim().isEmpty) {
      hasMore = false;
      msgList = [];
      isLoading = false;
      _hasInitialMessageLoaded = true;
      _saveMessageSnapshot();
      update([const Key('chat_frame')]);
      return;
    }
    final int requestVersion = ++_recordRequestVersion;

    // ===== 阶段1：本地优先（仅首次加载时尝试） =====
    if ((index == null || index == 0) && _messageDb.isInitialized) {
      final localMessages = _prepareHistoryMessages(
        await _messageDb.getLatestMessages(_targetId, limit: _num),
      );
      if (requestVersion != _recordRequestVersion) return;

      if (localMessages.isNotEmpty) {
        _applyInitialMessages(localMessages, shouldUpdate: true);
        _scheduleScrollBottomStable(animated: false, delayMs: 50, retries: 5);
        _preloadChatResources(localMessages, maxCount: 24);

        // 后台静默同步
        _syncFromServer(requestVersion);
        return;
      }
    }

    // ===== 阶段2：本地无数据，走网络 =====
    isLoading = true;
    _hasInitialMessageLoaded = false;
    _scrollActionVersion++;

    // 仅在已有消息时更新加载态，避免首屏进入时出现闪烁
    if ((index == null || index == 0) && msgList.isNotEmpty) {
      update([const Key('chat_frame')]);
    }

    try {
      final res = await _msgApi.record(_targetId, index ?? _index, _num);
      if (requestVersion != _recordRequestVersion) return;

      if (res['code'] == 0 && res['data'] is List) {
        final newMsgList = _prepareHistoryMessages(res['data'] as List);
        _index = newMsgList.length;
        hasMore = newMsgList.length >= _num;
        _preloadChatResources(newMsgList, maxCount: 24);

        // 写入本地 DB
        if (_messageDb.isInitialized) {
          _messageDb.saveMessages(_targetId, newMsgList);
        }

        msgList = newMsgList;
        _hasInitialMessageLoaded = true;
        isLoading = false;
        _saveMessageSnapshot();
        update([const Key('chat_frame')]);
        _scheduleScrollBottomStable(animated: false, delayMs: 100, retries: 5);
      } else {
        CustomFlutterToast.showErrorToast(
            '获取消息记录失败: ${res['message'] ?? '未知错误'}');
        isLoading = false;
        update([const Key('chat_frame')]);
      }
    } catch (e) {
      // 网络失败时尝试从本地加载
      if (_messageDb.isInitialized && msgList.isEmpty) {
        final localMessages = _prepareHistoryMessages(
          await _messageDb.getLatestMessages(_targetId, limit: _num),
        );
        if (localMessages.isNotEmpty &&
            requestVersion == _recordRequestVersion) {
          _applyInitialMessages(localMessages, shouldUpdate: true);
          _scheduleScrollBottomStable(animated: false, delayMs: 50, retries: 2);
          return;
        }
      }
      CustomFlutterToast.showErrorToast('获取消息记录时发生错误: $e');
      isLoading = false;
      update([const Key('chat_frame')]);
    }
  }

  /// 后台静默同步（本地有缓存时，后台拉取服务器最新消息）
  Future<void> _syncFromServer(int requestVersion) async {
    try {
      final res = await _msgApi.record(_targetId, 0, _num);
      if (requestVersion != _recordRequestVersion || isClosed) return;

      if (res['code'] == 0 && res['data'] is List) {
        final serverMessages = _prepareHistoryMessages(res['data'] as List);
        hasMore = serverMessages.length >= _num;
        _index = serverMessages.length;

        // 写入本地 DB
        if (_messageDb.isInitialized) {
          _messageDb.saveMessages(_targetId, serverMessages);
        }

        // 对比最新消息ID，有变化则更新UI
        final localLatestId = msgList.isNotEmpty ? msgList.last['id'] : null;
        final serverLatestId =
            serverMessages.isNotEmpty ? serverMessages.last['id'] : null;

        if (localLatestId != serverLatestId) {
          msgList = serverMessages;
          _saveMessageSnapshot();
          update([const Key('chat_frame')]);
          _scheduleScrollBottomStable(animated: true, delayMs: 50, retries: 1);
        }
      }
    } catch (e) {
      if (kDebugMode) print('后台同步消息失败(已忽略): $e');
    }
  }

  // 加载更多
  Future<void> _loadMore() async {
    if (_isLoadingMore || isLoading || !hasMore) return;
    _isLoadingMore = true;

    try {
      final res = await _msgApi.record(_targetId, _index, _num);
      if (res['code'] == 0) {
        final List<dynamic> olderMessages = _prepareHistoryMessages(
            List<dynamic>.from(res['data'] ?? const []));
        if (olderMessages.isEmpty) {
          hasMore = false;
        } else {
          // 写入本地 DB
          if (_messageDb.isInitialized) {
            _messageDb.saveMessages(_targetId, olderMessages);
          }

          if (!scrollController.hasClients) {
            msgList.insertAll(0, olderMessages);
            _index = msgList.length;
            hasMore = olderMessages.length >= _num;
            _isLoadingMore = false;
            _saveMessageSnapshot();
            update([const Key('chat_frame')]);
            return;
          }
          final double previousScrollOffset = scrollController.position.pixels;
          final double previousMaxScrollExtent =
              scrollController.position.maxScrollExtent;
          msgList.insertAll(0, olderMessages);
          _index = msgList.length;
          hasMore = olderMessages.length >= _num;
          _preloadChatResources(olderMessages, maxCount: 12);

          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!scrollController.hasClients) return;
            final double newMaxScrollExtent =
                scrollController.position.maxScrollExtent;
            final double newOffset = previousScrollOffset +
                (newMaxScrollExtent - previousMaxScrollExtent) -
                10;
            final double clampedOffset =
                newOffset.clamp(0.0, newMaxScrollExtent).toDouble();
            scrollController.jumpTo(clampedOffset);
          });
        }
        _isLoadingMore = false;
        _saveMessageSnapshot();
        update([const Key('chat_frame')]);
      } else {
        CustomFlutterToast.showErrorToast(
            '加载消息失败: ${res['message'] ?? '未知错误'}');
        _isLoadingMore = false;
        update([const Key('chat_frame')]);
      }
    } catch (e) {
      CustomFlutterToast.showErrorToast('加载消息时发生错误: $e');
      _isLoadingMore = false;
      update([const Key('chat_frame')]);
    }
  }

  // 滚动到底部
  List<dynamic> _prepareHistoryMessages(List<dynamic> messages) {
    return messages.map((message) {
      if (message is! Map) return message;
      final normalized = Map<String, dynamic>.from(message);
      normalized.removeWhere((key, _) => key.startsWith('_'));
      return normalized;
    }).toList(growable: true);
  }

  bool _tryRestoreInitialMessages() {
    final routeMessages = Get.arguments?['initialMessages'];
    if (routeMessages is List && routeMessages.isNotEmpty) {
      _applyInitialMessages(routeMessages, shouldUpdate: false);
      return true;
    }

    final snapshot = _messageSnapshots[_targetId];
    if (snapshot == null || snapshot.isExpired(_snapshotTtlMs)) return false;
    _applyInitialMessages(
      snapshot.messages,
      shouldUpdate: false,
      hasMoreOverride: snapshot.hasMore,
      sanitizeMessages: false,
    );
    return true;
  }

  void _applyInitialMessages(
    List<dynamic> messages, {
    required bool shouldUpdate,
    bool? hasMoreOverride,
    bool sanitizeMessages = true,
  }) {
    final preparedMessages =
        sanitizeMessages ? _prepareHistoryMessages(messages) : messages;
    if (preparedMessages.isEmpty) return;

    msgList = preparedMessages;
    _index = msgList.length;
    hasMore = hasMoreOverride ?? preparedMessages.length >= _num;
    _hasInitialMessageLoaded = true;
    isLoading = false;
    _saveMessageSnapshot();
    if (shouldUpdate) update([const Key('chat_frame')]);
  }

  void _saveMessageSnapshot() {
    if (_targetId.isEmpty || msgList.isEmpty) return;
    _messageSnapshots[_targetId] = _ChatFrameSnapshot(
      messages: _cloneMessagesForSnapshot(msgList),
      hasMore: hasMore,
      savedAt: DateTime.now().millisecondsSinceEpoch,
    );
  }

  List<dynamic> _cloneMessagesForSnapshot(List<dynamic> messages) {
    dynamic cloneValue(dynamic value) {
      if (value is Map) {
        final cloned = <String, dynamic>{};
        value.forEach((key, child) {
          final normalizedKey = key.toString();
          if (normalizedKey == '_appear') return;
          cloned[normalizedKey] = cloneValue(child);
        });
        return cloned;
      }
      if (value is List) return value.map(cloneValue).toList(growable: true);
      return value;
    }

    return messages.map(cloneValue).toList(growable: true);
  }

  void _startBottomLock({
    Duration duration = const Duration(seconds: 8),
  }) {
    _keepBottomLocked = true;
    _bottomLockTimer?.cancel();
    _bottomLockTimer = Timer(duration, () {
      _keepBottomLocked = false;
    });
    if (scrollController.hasClients) {
      final position = scrollController.position;
      _lastKnownMaxExtent = position.maxScrollExtent;
      _lastAutoScrollTargetExtent = position.maxScrollExtent;
    }
  }

  void _stopBottomLock() {
    _keepBottomLocked = false;
    _bottomLockTimer?.cancel();
    _bottomLockTimer = null;
  }

  bool _hasUserMovedAwayFromBottomLock() {
    if (!scrollController.hasClients) return false;
    return scrollController.position.pixels <
        (_lastAutoScrollTargetExtent - 56);
  }

  void onMessageVisualReady() {
    if (isClosed || !_keepBottomLocked || !scrollController.hasClients) return;
    if (_hasUserMovedAwayFromBottomLock()) {
      _stopBottomLock();
      return;
    }
    scrollBottom(animated: false, force: true);
  }

  void scrollBottom({
    bool animated = true,
    bool force = false,
  }) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!scrollController.hasClients) return;
      final position = scrollController.position;
      final double maxScrollExtent = position.maxScrollExtent;
      final double currentOffset = position.pixels;
      _lastKnownMaxExtent = maxScrollExtent;
      _lastAutoScrollTargetExtent = maxScrollExtent;
      if (!force && (maxScrollExtent - currentOffset).abs() <= 1) return;

      if (!animated) {
        scrollController.jumpTo(maxScrollExtent);
        return;
      }
      // 优化动画时长和曲线，使其更接近微信效果
      scrollController.animateTo(
        maxScrollExtent,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
      );
    });
  }

  void _scheduleScrollBottomStable({
    int delayMs = 100,
    bool animated = false,
    int retries = 3,
    bool force = true,
  }) {
    _startBottomLock();
    final int actionVersion = ++_scrollActionVersion;
    for (int i = 0; i < retries; i++) {
      late final Timer timer;
      timer = Timer(
        // 优化重试间隔，使动画更流畅
        Duration(milliseconds: delayMs + i * 60),
        () {
          _scrollBottomTimers.remove(timer);
          if (actionVersion != _scrollActionVersion || isClosed) return;
          scrollBottom(animated: animated, force: force);
        },
      );
      _scrollBottomTimers.add(timer);
    }
    // 首次加载时启动高度变化监听，确保图片异步加载后仍能滚动到底部
    _startMaxExtentWatcher(actionVersion, animated: animated);
  }

  /// 监听列表 maxScrollExtent 变化，在初始加载后 3 秒内自动滚动到底部。
  /// 解决图片消息异步加载导致列表高度变化后未滚动到底部的问题。
  Timer? _maxExtentWatcherTimer;
  double _lastKnownMaxExtent = 0;

  void _startMaxExtentWatcher(int actionVersion, {bool animated = false}) {
    _maxExtentWatcherTimer?.cancel();
    _lastKnownMaxExtent = scrollController.hasClients
        ? scrollController.position.maxScrollExtent
        : 0;

    int checks = 0;
    const maxChecks = 40; // 最多检查 8 秒，覆盖慢图和弱网场景
    _maxExtentWatcherTimer = Timer.periodic(
      const Duration(milliseconds: 200),
      (timer) {
        checks++;
        if (checks > maxChecks ||
            actionVersion != _scrollActionVersion ||
            isClosed) {
          timer.cancel();
          return;
        }
        if (!scrollController.hasClients) return;
        if (!_keepBottomLocked) {
          timer.cancel();
          return;
        }
        // 只有用户真的往上滚离开了上一次自动贴底目标，才停止自动滚动。
        if (_hasUserMovedAwayFromBottomLock()) {
          _stopBottomLock();
          timer.cancel();
          return;
        }
        final currentMax = scrollController.position.maxScrollExtent;
        if (currentMax > _lastKnownMaxExtent && currentMax > 0) {
          _lastKnownMaxExtent = currentMax;
          scrollBottom(animated: animated, force: true);
        }
      },
    );
  }

  void scheduleScrollBottom({int delayMs = 125, bool animated = false}) {
    if (delayMs <= 0) {
      scrollBottom(animated: animated, force: true);
      return;
    }
    _scheduleScrollBottomStable(
      delayMs: delayMs,
      animated: animated,
      retries: 2,
      force: true,
    );
  }

  void onKeyboardMetricsChanged(double keyboardInset) {
    final bool keyboardVisible = keyboardInset > 0;
    final bool insetChanged = (keyboardInset - _lastKeyboardInset).abs() > 2;
    _lastKeyboardInset = keyboardInset;

    if (!insetChanged) return;

    if (keyboardVisible) {
      _keyboardWasVisible = true;
      // 键盘弹出时立即滚动到底部，无延迟
      scheduleScrollBottom(delayMs: 0, animated: false);
      return;
    }

    if (_keyboardWasVisible) {
      _keyboardWasVisible = false;
      // 键盘收起时也立即滚动
      scheduleScrollBottom(delayMs: 0, animated: false);
    }
  }

  // 查看双方是否为好友
  Future<bool> _onCheckFriend(String friendId) async {
    try {
      final result = await _friendApi.details(friendId);
      return isFriend = result['code'] == 0;
    } catch (e) {
      CustomFlutterToast.showErrorToast('检查是否为好友时发生错误: $e');
      return false;
    }
  }

  // 进入聊天设置页面
  void toChatSetting() async {
    try {
      // 检查聊天对象是否为好友
      if (chatInfo['type'] == 'user' && !await _onCheckFriend(_targetId)) {
        CustomFlutterToast.showErrorToast('Ta还不是好友哦');
        return;
      }
      final result = await Get.toNamed('/chat_setting', arguments: chatInfo);
      if (result != null) {
        if (kDebugMode) print('chat_setting result is: $result');
        await _onGetMsgRecode(index: 0);
      }
    } catch (error) {
      CustomFlutterToast.showErrorToast('导航到详情页时发生错误: $error');
    }
  }

  // 发送文本消息（乐观更新：立即显示，后台发送）
  void sendTextMsg() async {
    if (StringUtil.isNullOrEmpty(msgContentController.text)) return;
    final String content = msgContentController.text;
    msgContentController.clear();
    isSend.value = false;

    // 生成临时消息 ID，用于后续替换
    final String tempId = 'temp_${DateTime.now().millisecondsSinceEpoch}';

    // 构造临时消息，立即显示（乐观更新）
    final Map<String, dynamic> tempMsg = {
      'id': tempId,
      'fromId': globalData.currentUserId,
      'toId': _targetId,
      'source': chatInfo['type'],
      'msgContent': {'type': 'text', 'content': content},
      '_sendStatus': 'sending', // 发送中状态
      '_appear': true,
    };
    _msgListAddMsg(tempMsg);

    try {
      final res = await _msgApi.send({
        'toUserId': _targetId,
        'source': chatInfo['type'],
        'msgContent': {'type': 'text', 'content': content},
      });
      if (res['code'] == 0) {
        // 用服务端返回的真实消息替换临时消息
        final serverMsg = res['data'] as Map<String, dynamic>;
        serverMsg['_appear'] = true;
        serverMsg['_sendStatus'] = 'success';
        msgList = msgList.replace(oldValue: tempMsg, newValue: serverMsg);
        // 同步更新本地数据库：移除临时消息，写入真实消息
        if (_messageDb.isInitialized) {
          _messageDb.saveMessage(_targetId, serverMsg);
        }
        _saveMessageSnapshot();
        update([const Key('chat_frame')]);
        _onRead(null); // 不 await，后台执行
      } else {
        // 标记发送失败
        tempMsg['_sendStatus'] = 'failed';
        msgList = msgList.replace(oldValue: tempMsg, newValue: tempMsg);
        _saveMessageSnapshot();
        update([const Key('chat_frame')]);
        CustomFlutterToast.showErrorToast('发送失败: ${res['message'] ?? '未知错误'}');
      }
    } catch (e) {
      // 标记发送失败
      tempMsg['_sendStatus'] = 'failed';
      msgList = msgList.replace(oldValue: tempMsg, newValue: tempMsg);
      _saveMessageSnapshot();
      update([const Key('chat_frame')]);
      CustomFlutterToast.showErrorToast('发送消息时发生错误: $e');
    }
  }

  // 重试发送失败的文本消息
  void retryTextMsg(Map<String, dynamic> failedMsg) async {
    final msgContent = failedMsg['msgContent'];
    if (msgContent == null || msgContent['type'] != 'text') return;
    final String content = (msgContent['content'] ?? '').toString();
    if (content.isEmpty) return;

    // 更新状态为发送中
    failedMsg['_sendStatus'] = 'sending';
    msgList = msgList.replace(oldValue: failedMsg, newValue: failedMsg);
    _saveMessageSnapshot();
    update([const Key('chat_frame')]);

    try {
      final res = await _msgApi.send({
        'toUserId': _targetId,
        'source': chatInfo['type'],
        'msgContent': {'type': 'text', 'content': content},
      });
      if (res['code'] == 0) {
        final serverMsg = res['data'] as Map<String, dynamic>;
        serverMsg['_appear'] = true;
        serverMsg['_sendStatus'] = 'success';
        msgList = msgList.replace(oldValue: failedMsg, newValue: serverMsg);
        if (_messageDb.isInitialized) {
          _messageDb.saveMessage(_targetId, serverMsg);
        }
        _saveMessageSnapshot();
        update([const Key('chat_frame')]);
        _onRead(null);
      } else {
        failedMsg['_sendStatus'] = 'failed';
        msgList = msgList.replace(oldValue: failedMsg, newValue: failedMsg);
        _saveMessageSnapshot();
        update([const Key('chat_frame')]);
        CustomFlutterToast.showErrorToast('重发失败: ${res['message'] ?? '未知错误'}');
      }
    } catch (e) {
      failedMsg['_sendStatus'] = 'failed';
      msgList = msgList.replace(oldValue: failedMsg, newValue: failedMsg);
      _saveMessageSnapshot();
      update([const Key('chat_frame')]);
      CustomFlutterToast.showErrorToast('重发消息时发生错误: $e');
    }
  }

  String _resolveTargetName() {
    if (StringUtil.isNotNullOrEmpty(chatInfo['remark'])) {
      return chatInfo['remark'];
    }
    if (StringUtil.isNotNullOrEmpty(chatInfo['name'])) {
      return chatInfo['name'];
    }
    return chatInfo['type'] == 'group' ? '群聊' : '好友';
  }

  Future<Map<String, dynamic>?> _showMoneyInputDialog({
    required String title,
    required String noteHint,
    required String confirmText,
  }) async {
    final context = Get.context;
    if (context == null) return null;
    final amountController = TextEditingController();
    final noteController = TextEditingController();

    return showDialog<Map<String, dynamic>>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(title),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: amountController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: '金额（人民币）',
                  hintText: '请输入金额，例如 88.88',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: noteController,
                decoration: InputDecoration(
                  labelText: '备注',
                  hintText: noteHint,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('取消'),
            ),
            TextButton(
              onPressed: () {
                final amountText = amountController.text.trim();
                final amount = double.tryParse(amountText);
                if (amount == null || amount <= 0) {
                  CustomFlutterToast.showErrorToast('请输入正确金额');
                  return;
                }
                Navigator.of(dialogContext).pop({
                  'amount': amount,
                  'note': noteController.text.trim(),
                });
              },
              child: Text(confirmText),
            ),
          ],
        );
      },
    );
  }

  Future<void> onTapSendRedPacket() async {
    final result = await _showMoneyInputDialog(
      title: '发红包',
      noteHint: '恭喜发财，大吉大利',
      confirmText: '发送红包',
    );
    if (result == null) return;
    await _sendFinancialMessage(
      type: 'red_packet',
      amount: (result['amount'] as num).toDouble(),
      note: (result['note'] ?? '').toString(),
    );
  }

  Future<void> onTapSendTransfer() async {
    final result = await _showMoneyInputDialog(
      title: '转账',
      noteHint: '转账说明',
      confirmText: '确认转账',
    );
    if (result == null) return;
    await _sendFinancialMessage(
      type: 'transfer',
      amount: (result['amount'] as num).toDouble(),
      note: (result['note'] ?? '').toString(),
    );
  }

  Future<void> _sendFinancialMessage({
    required String type,
    required double amount,
    required String note,
  }) async {
    if (amount <= 0) return;
    final targetName = _resolveTargetName();
    final relatedId =
        '${type == 'transfer' ? 'TR' : 'RP'}${DateTime.now().millisecondsSinceEpoch}';

    Map<String, dynamic>? bill;
    if (type == 'transfer') {
      bill = await _accountBalanceService.sendTransfer(
        amount: amount,
        targetName: targetName,
        note: note,
        relatedId: relatedId,
      );
    } else {
      bill = await _accountBalanceService.sendRedPacket(
        amount: amount,
        targetName: targetName,
        blessing: note,
        relatedId: relatedId,
      );
    }

    if (bill == null) {
      CustomFlutterToast.showErrorToast('余额不足，请先充值后再试');
      return;
    }

    final Map<String, dynamic> content = {
      'amount': amount,
      'currency': 'CNY',
      'note': note,
      'status': 'wait_receive',
      'billId': (bill['id'] ?? '').toString(),
      'relatedId': relatedId,
      'targetName': targetName,
      'fromName': globalData.currentUserName ?? globalData.currentUserAccount,
      'title': type == 'transfer' ? '转账' : '红包',
      'createTime': DateTime.now().millisecondsSinceEpoch,
    };

    dynamic msg = {
      'toUserId': _targetId,
      'source': chatInfo['type'],
      'msgContent': {
        'type': type,
        'content': jsonEncode(content),
      }
    };

    try {
      final res = await _msgApi.send(msg);
      if (res['code'] == 0) {
        _msgListAddMsg(res['data']);
        await _onRead(null);
        return;
      }

      await _accountBalanceService.refund(
        amount: amount,
        title: type == 'transfer' ? '转账退款' : '红包退款',
        relatedId: relatedId,
      );
      CustomFlutterToast.showErrorToast('发送失败: ${res['message'] ?? '未知错误'}');
    } catch (e) {
      await _accountBalanceService.refund(
        amount: amount,
        title: type == 'transfer' ? '转账退款' : '红包退款',
        relatedId: relatedId,
      );
      CustomFlutterToast.showErrorToast('发送消息时发生错误: $e');
    }
  }

  // 把消息添加到消息列表中
  void _msgListAddMsg(msg) {
    if (msg == null) {
      CustomFlutterToast.showErrorToast('消息内容不能为空');
      return;
    }
    try {
      if (msg is Map<String, dynamic>) {
        msg['_appear'] = true;
      }
      msgList.add(msg);
      _preloadChatResources([msg], maxCount: 1);
      _index = msgList.length;
      _saveMessageSnapshot();
      update([const Key('chat_frame')]);

      // 新消息自动滚动逻辑：底部时自动滚动，非底部时显示提示标识
      if (isAtBottom.value) {
        scrollBottom(animated: true);
      } else {
        _unreadNewMessageCount++;
        showNewMessageIndicator.value = true;
      }

      // 写入本地数据库（跳过临时消息，等服务端确认后再写入）
      if (_messageDb.isInitialized && msg['_sendStatus'] != 'sending') {
        _messageDb.saveMessage(_targetId, msg);
      }
    } catch (e) {
      CustomFlutterToast.showErrorToast('添加消息时发生错误: $e');
    } finally {
      //判断websocket是否连接
      if (!wsManager.isConnected) wsManager.connect();
    }
  }

  // 音视通话
  void onInviteVideoChat(isOnlyAudio) =>
      _videoApi.invite(_targetId, isOnlyAudio).then((res) => res['code'] == 0
          ? Get.toNamed('video_chat', arguments: {
              'userId': _targetId,
              'isSender': true,
              'isOnlyAudio': isOnlyAudio,
            })
          : CustomFlutterToast.showErrorToast('${res['msg']}'));

  Future<void> startAiCall() async {
    if (chatInfo['type'] != 'user') {
      CustomFlutterToast.showErrorToast('群聊暂不支持AI语音电话');
      return;
    }
    if (isAiCalling.value) return;

    isAiCalling.value = true;
    aiCallState.value = 'connecting';
    isAiMuted.value = false;
    isAiSpeakerOn.value = true;
    update([const Key('chat_frame')]);

    final result = await Get.toNamed(
      '/ai_voice_call',
      arguments: <String, dynamic>{
        'chatInfo': chatInfo,
        'chatId': _targetId,
        'targetId': _targetId,
      },
    );

    isAiCalling.value = false;
    if (result is Map && result['state'] != null) {
      aiCallState.value = result['state'].toString();
      final int duration = result['duration'] is num
          ? (result['duration'] as num).toInt()
          : int.tryParse(result['duration']?.toString() ?? '') ?? 0;
      if (result['isAiCall'] == true && aiCallState.value == 'ended') {
        await _sendAiCallRecord(duration);
      }
    } else {
      aiCallState.value = 'ended';
    }
    update([const Key('chat_frame')]);
  }

  void endAiCall() {
    isAiCalling.value = false;
    aiCallState.value = 'ended';
    update([const Key('chat_frame')]);
  }

  void onAiInterrupt() {
    aiCallState.value = 'listening';
    update([const Key('chat_frame')]);
  }

  void onAiWsDisconnected() {
    aiCallState.value = 'reconnecting';
    update([const Key('chat_frame')]);
  }

  // 选择文件
  void selectFile() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles();
    final path = result?.files.single.path;
    if (path != null) {
      File file = new File(path);
      _onSendImgOrFileMsg(file, 'file');
    }
  }

  // 选择视频
  void selectVideo() async {
    FilePickerResult? result =
        await FilePicker.platform.pickFiles(type: FileType.video);
    final path = result?.files.single.path;
    if (path != null) {
      File file = File(path);
      _onSendImgOrFileMsg(file, 'file', forceVideoCompress: true);
    }
  }

  String _extractFileName(String filePath) {
    final normalizedPath = filePath.replaceAll('\\', '/');
    return normalizedPath.split('/').last;
  }

  String _extractFileType(String fileName) {
    final index = fileName.lastIndexOf('.');
    if (index < 0 || index >= fileName.length - 1) return 'file';
    return fileName.substring(index + 1).toLowerCase();
  }

  Future<File> _compressMediaIfNeeded(
    File file,
    String type, {
    bool forceVideoCompress = false,
  }) async {
    if (type == 'img') {
      return _mediaCompressService.compressImageIfNeeded(file);
    }

    final isVideo =
        forceVideoCompress || _mediaCompressService.isVideoFile(file.path);
    if (!isVideo) return file;

    isVideoCompressing.value = true;
    videoCompressProgress.value = 0.0;
    update([const Key('chat_frame')]);

    try {
      final compressedFile = await _mediaCompressService.compressVideoIfNeeded(
        file,
        onProgress: (progress) {
          videoCompressProgress.value = progress;
          update([const Key('chat_frame')]);
        },
      );
      return compressedFile;
    } on VideoCompressionCanceledException {
      CustomFlutterToast.showSuccessToast('已取消视频压缩');
      rethrow;
    } finally {
      isVideoCompressing.value = false;
      videoCompressProgress.value = 0.0;
      update([const Key('chat_frame')]);
    }
  }

  // 发送图片或文件消息
  Future<void> _onSendImgOrFileMsg(
    File file,
    String type, {
    bool forceVideoCompress = false,
    bool skipCompress = false,
  }) async {
    if (StringUtil.isNullOrEmpty(file.path)) return;
    try {
      final uploadFile = skipCompress
          ? file
          : await _compressMediaIfNeeded(
              file,
              type,
              forceVideoCompress: forceVideoCompress,
            );
      final fileName = _extractFileName(uploadFile.path);
      final fileData =
          await MultipartFile.fromFile(uploadFile.path, filename: fileName);
      dynamic msg = {
        'toUserId': _targetId,
        'source': chatInfo['type'],
        'msgContent': {
          'type': type,
          'content': jsonEncode({
            'name': fileName,
            'type': _extractFileType(fileName),
            'size': fileData.length,
          })
        }
      };
      final res = await _msgApi.send(msg);
      if (res['code'] == 0 && StringUtil.isNotNullOrEmpty(res['data']?['id'])) {
        final String msgId = res['data']['id'];

        // 初始化上传进度追踪 (Req 8.6)
        uploadProgress[msgId] = 0.0.obs;
        uploadStatus[msgId] = 'uploading'.obs;

        // 先添加消息到列表（显示上传中状态）
        _msgListAddMsg(res['data']);

        // 使用带进度回调的上传方法
        final uploadFileData =
            await MultipartFile.fromFile(uploadFile.path, filename: fileName);
        Map<String, dynamic> map = {};
        map["file"] = uploadFileData;
        map['msgId'] = msgId;
        FormData formData = FormData.fromMap(map);

        try {
          await _msgApi.sendMediaWithProgress(
            formData,
            onSendProgress: (sent, total) {
              if (total > 0) {
                uploadProgress[msgId]?.value = sent / total;
                update([const Key('chat_frame')]);
              }
            },
          );
          // 上传成功
          uploadStatus[msgId]?.value = 'success';
          update([const Key('chat_frame')]);
        } catch (e) {
          // 上传失败 (Req 8.7): 显示失败图标 + 重试入口
          uploadStatus[msgId]?.value = 'failed';
          _failedUploads[msgId] = {
            'filePath': uploadFile.path,
            'fileName': fileName,
          };
          update([const Key('chat_frame')]);
          if (kDebugMode) print('媒体上传失败: $e');
          CustomFlutterToast.showErrorToast('上传失败，点击重试');
        }

        await _onRead(null);
        return;
      }
      CustomFlutterToast.showErrorToast('发送失败: ${res['message'] ?? '未知错误'}');
    } on VideoCompressionCanceledException {
      return;
    } catch (e) {
      if (kDebugMode) print('发送媒体消息时发生错误: $e');
      CustomFlutterToast.showErrorToast('发送媒体消息时发生错误: $e');
    }
  }

  // 上传图片
  Future<void> _onUploadImg(File file) async {
    final originalSize = file.existsSync() ? file.lengthSync() : 0;
    final compressedFile =
        await _mediaCompressService.compressImageIfNeeded(file);
    final compressedSize =
        compressedFile.existsSync() ? compressedFile.lengthSync() : 0;

    if (compressedSize > 0 &&
        originalSize > 0 &&
        compressedSize < originalSize * 0.95) {
      CustomFlutterToast.showSuccessToast(
        '图片已压缩 ${StringUtil.formatSize(originalSize)} → ${StringUtil.formatSize(compressedSize)}',
      );
    }

    await _onSendImgOrFileMsg(compressedFile, 'img', skipCompress: true);
  }

  // 选择图片
  Future cropChatPicture(ImageSource? type) async =>
      cropPicture(type, _onUploadImg, isVariable: true);

  // 发送语音消息
  void onSendVoiceMsg(String filePath, int time) async {
    if (StringUtil.isNullOrEmpty(filePath)) return;
    if (time == 0) {
      CustomFlutterToast.showSuccessToast('录制时间太短~');
      return;
    }
    try {
      MultipartFile file =
          await MultipartFile.fromFile(filePath, filename: 'voice.wav');
      dynamic msg = {
        'toUserId': _targetId,
        'source': chatInfo['type'],
        'msgContent': {
          'type': "voice",
          'content': jsonEncode({
            'name': 'voice.wav',
            'size': file.length,
            'time': time,
          })
        }
      };
      final res = await _msgApi.send(msg);
      if (res['code'] == 0 && StringUtil.isNotNullOrEmpty(res['data']?['id'])) {
        final voiceFile =
            await MultipartFile.fromFile(filePath, filename: 'voice.wav');
        Map<String, dynamic> map = {
          "file": voiceFile,
          'msgId': res['data']['id'],
        };
        FormData formData = FormData.fromMap(map);
        await _msgApi.sendMedia(formData);
        _msgListAddMsg(res['data']);
        await _onRead(null);
      }
    } catch (e) {
      if (kDebugMode) print('发送语音消息时发生错误: $e');
      CustomFlutterToast.showErrorToast('发送语音消息时发生错误: $e');
    }
  }

  // 点击消息记录
  void onTapMsg(dynamic msg) async {
    view?.hidePanel();
    final msgContent = msg['msgContent'] as Map<String, dynamic>;
    final String type = (msgContent['type'] ?? '').toString();
    // 检查消息类型是否为非文本类型
    if (type != 'text')
      try {
        final Map<String, dynamic> content =
            _decodeMsgContent(msgContent['content']);
        // 处理通话消息
        if (type == 'call') {
          final bool isAiCall = content['isAiCall'] == true;
          if (isAiCall) {
            await startAiCall();
          } else {
            onInviteVideoChat(content['type'] != 'video');
          }
        }
        if (type == 'transfer' || type == 'red_packet') {
          await _onTapFinancialMsg(msg, type, content);
        }
      } catch (e) {
        CustomFlutterToast.showErrorToast('解析消息内容时发生错误: $e');
      }
  }

  Map<String, dynamic> _decodeMsgContent(dynamic content) {
    if (content is Map<String, dynamic>)
      return Map<String, dynamic>.from(content);
    if (content is String && content.isNotEmpty) {
      final dynamic json = jsonDecode(content);
      if (json is Map<String, dynamic>) {
        return Map<String, dynamic>.from(json);
      }
    }
    return <String, dynamic>{};
  }

  Future<void> _sendAiCallRecord(int duration) async {
    try {
      final msg = {
        'toUserId': _targetId,
        'source': chatInfo['type'],
        'msgContent': {
          'type': 'call',
          'content': jsonEncode({
            'type': 'audio',
            'time': duration < 0 ? 0 : duration,
            'isAiCall': true,
          }),
        }
      };
      final res = await _msgApi.send(msg);
      if (res['code'] == 0) {
        _msgListAddMsg(res['data']);
        await _onRead(null);
      } else {
        if (kDebugMode) {
          print('发送AI通话记录失败: ${res['message'] ?? res['msg'] ?? '未知错误'}');
        }
      }
    } catch (e) {
      if (kDebugMode) print('发送AI通话记录时发生错误: $e');
    }
  }

  void _openBillDetailById(String billId) {
    if (billId.isEmpty) {
      CustomFlutterToast.showErrorToast('暂无账单详情');
      return;
    }
    final bill = _accountBalanceService.getBillById(billId);
    if (bill == null) {
      CustomFlutterToast.showErrorToast('账单不存在或已过期');
      return;
    }
    Get.toNamed('/wallet_bill_detail', arguments: {
      'bill': bill,
    });
  }

  void _updateFinancialMsg(dynamic msg, Map<String, dynamic> content) {
    final Map<String, dynamic> newMsg = Map<String, dynamic>.from(msg);
    final Map<String, dynamic> newMsgContent =
        Map<String, dynamic>.from(newMsg['msgContent'] ?? <String, dynamic>{});
    newMsgContent['content'] = jsonEncode(content);
    newMsg['msgContent'] = newMsgContent;
    _updateMessageList(msg, newMsg);
  }

  Future<void> _onTapFinancialMsg(
    dynamic msg,
    String type,
    Map<String, dynamic> content,
  ) async {
    final bool isSender = msg['fromId'] == globalData.currentUserId;
    final String senderBillId = (content['billId'] ?? '').toString();

    if (isSender) {
      _openBillDetailById(senderBillId);
      return;
    }

    final String status = (content['status'] ?? 'wait_receive').toString();
    if (status == 'received') {
      final String receivedBillId =
          (content['receiveBillId'] ?? senderBillId).toString();
      _openBillDetailById(receivedBillId);
      return;
    }

    final double amount = ((content['amount'] as num?) ?? 0).toDouble();
    if (amount <= 0) {
      CustomFlutterToast.showErrorToast('金额异常，无法处理');
      return;
    }

    final String fromName =
        (content['fromName'] ?? msg['msgContent']?['formUserName'] ?? '好友')
            .toString();
    final String relatedId = (content['relatedId'] ?? '').toString();

    late Map<String, dynamic> bill;
    if (type == 'transfer') {
      bill = await _accountBalanceService.receiveTransfer(
        amount: amount,
        fromName: fromName,
        relatedId: relatedId,
      );
      CustomFlutterToast.showSuccessToast(
          '已收款 ${_accountBalanceService.formatAmount(amount)}');
    } else {
      bill = await _accountBalanceService.receiveRedPacket(
        amount: amount,
        fromName: fromName,
        relatedId: relatedId,
      );
      CustomFlutterToast.showSuccessToast(
          '已领取红包 ${_accountBalanceService.formatAmount(amount)}');
    }

    content['status'] = 'received';
    content['receiveBillId'] = (bill['id'] ?? '').toString();
    content['receiveTime'] = DateTime.now().millisecondsSinceEpoch;
    _updateFinancialMsg(msg, content);
    _openBillDetailById((bill['id'] ?? '').toString());
  }

  // 撤回消息
  void retractMsg(dynamic msg) async {
    try {
      final result = await _msgApi.retract(msg['id'], _targetId);
      if (result['code'] == 0) {
        msgList = msgList.replace(oldValue: msg, newValue: result['data']);
        CustomFlutterToast.showSuccessToast('撤回成功');
      } else
        CustomFlutterToast.showErrorToast(
            '撤回失败: ${result['message'] ?? '未知错误'}');
    } catch (e) {
      CustomFlutterToast.showErrorToast('撤回失败: $e');
    } finally {
      isLoading = false;
      _saveMessageSnapshot();
      update([const Key('chat_frame')]);
    }
  }

  // 重新编辑消息
  void reEditMsg(dynamic msg) async {
    try {
      final result = await _msgApi.reEdit(msg['id']);
      if (result['code'] == 0) {
        msgContentController.text = result['data']['msgContent']['content'];
        isRecording.value = false;
        isSend.value = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!_isFocusNodeDisposed) focusNode.requestFocus();
        });
        update([const Key('chat_frame')]);
      } else
        CustomFlutterToast.showErrorToast(
            '重新编辑消息失败: ${result['message'] ?? '未知错误'}');
    } catch (e) {
      CustomFlutterToast.showErrorToast('编辑消息时发生错误: $e');
    }
  }

  // 更新消息列表
  void _updateMessageList(dynamic oldMsg, dynamic newMsg) {
    msgList = msgList.replace(oldValue: oldMsg, newValue: newMsg);
    _saveMessageSnapshot();
    update([const Key('chat_frame')]);
  }

  // 处理语音转文字错误
  void _handleVoiceToTextError(
      dynamic msg, Map<String, dynamic> content, String errorMessage) {
    CustomFlutterToast.showErrorToast(errorMessage);
    content['text'] = '';
    msgList = msgList.replace(
        oldValue: msg,
        newValue: msg..['msgContent']['content'] = jsonEncode(content));
    _saveMessageSnapshot();
    update([const Key('chat_frame')]);
  }

  // 语音转文字
  void onVoiceToTxt(dynamic msg) async {
    if (kDebugMode) print("from chat_frame: $msg");
    final fromForwardMsgId = msg['fromForwardMsgId'];
    // 显示转文字tips
    Map<String, dynamic> newMsg = Map<String, dynamic>.from(msg);
    var content = jsonDecode(newMsg['msgContent']['content']);
    content['text'] = '正在识别中...';
    newMsg['msgContent']['content'] = jsonEncode(content);
    _updateMessageList(msg, newMsg);
    // 转文字
    try {
      // 优先使用转发消息的id，否则使用当前消息的id
      final String useId = fromForwardMsgId ?? msg['id'];
      // 转文字
      final result = await _msgApi.voiceToText(
        useId,
        isChatGroupMessage: msg['source'] == 'group',
      );
      if (result['code'] == 0) {
        final newMsg = result['data'];
        if (kDebugMode) print('newMsg data: $newMsg');
        newMsg['id'] = msg['id'];
        newMsg['fromForwardMsgId'] = fromForwardMsgId;
        newMsg['fromId'] = msg['fromId'];
        newMsg['msgContent']['formUserPortrait'] =
            msg['msgContent']['formUserPortrait'];
        _updateMessageList(msg, newMsg);
      } else
        _handleVoiceToTextError(msg, content, '语音转文字失败: 网络错误');
    } catch (e) {
      CustomFlutterToast.showErrorToast('语音转文字时发生错误: $e');
      content['text'] = '识别失败!';
      _updateMessageList(
          msg, msg..['msgContent']['content'] = jsonEncode(content));
    }
  }

  // 隐藏文字
  void onHideText(dynamic msg) {
    try {
      Map<String, dynamic> newMsg = Map<String, dynamic>.from(msg);
      var content = jsonDecode(newMsg['msgContent']['content']);
      // 仅在文本非空时才进行替换，以减少不必要的操作
      if (content['text'] != '' || content['text'] != null) {
        content['text'] = '';
        newMsg['msgContent']['content'] = jsonEncode(content);
        msgList = msgList.replace(oldValue: msg, newValue: newMsg);
        _saveMessageSnapshot();
        update([const Key('chat_frame')]);
      }
    } catch (e) {
      CustomFlutterToast.showErrorToast('隐藏文字时发生错误: $e');
    }
  }

  // 点击表情添加到消息输入框
  void onEmojiTap(String emoji) {
    try {
      if (emoji.isEmpty) return; // 检查传入的表情是否为空
      if (msgContentController.text.isEmpty) update([const Key('chat_frame')]);
      final text = msgContentController.text;
      final selection = msgContentController.selection;
      // 使用 StringBuffer 减少不必要的字符串创建
      final newText = StringBuffer()
        ..write(text.substring(0, selection.start))
        ..write(emoji)
        ..write(text.substring(selection.end));
      msgContentController.value = TextEditingValue(
        text: newText.toString(),
        selection: TextSelection.collapsed(
          offset: selection.start + emoji.length,
        ),
      );
      isSend.value = true;
    } catch (e) {
      CustomFlutterToast.showErrorToast('添加表情时发生错误: $e');
    }
  }

  // 转发消息
  void onRepostMsg(dynamic msg) async {
    try {
      final resultMsg = await Get.toNamed('/repost', arguments: {'msg': msg});
      if (kDebugMode) print('result: $resultMsg');
      await _onGetMsgRecode(index: 0);
    } on Exception catch (e) {
      CustomFlutterToast.showErrorToast('转发消息时发生错误: $e');
      if (kDebugMode) print('转发消息时发生错误: $e');
    }
  }

  // 当前聊天对象不是好友点击添加好友
  void onTapAddFriend() async {
    if (kDebugMode) print('chat_frame chatInfo: $chatInfo');
    try {
      final friend = {
        'id': _targetId,
        'name': chatInfo['name'] ?? '',
        'portrait': chatInfo['portrait'] ?? '',
      };
      final result = await Get.toNamed('/friend_request',
          arguments: {'friendInfo': friend});
      if (result != null && result) await _onGetMsgRecode(index: 0);
    } catch (e) {
      CustomFlutterToast.showErrorToast('添加好友时发生错误: $e');
    }
  }

  // 点击头像查看用户详情
  void onTapAvatar(dynamic msg) async {
    if (kDebugMode) print('onTapAvatar: $msg');
    try {
      if (msg['source'] == 'user' &&
          globalData.currentUserId != msg['fromId']) {
        // 先检查是否为好友
        if (!await _onCheckFriend(msg['fromId'])) {
          CustomFlutterToast.showErrorToast('Ta还不是好友哦');
          return;
        }
        // 点击用户头像查看用户详情
        final result = await Get.toNamed('/friend_info', arguments: {
          'friendId': msg['fromId'],
          'isFromChatPage': true,
        });
        if (result != null && result) await _onGetMsgRecode(index: 0);
        return;
      }
      // 在群聊中点击头像查看用户详情
      if (globalData.currentUserId != msg['fromId'] &&
          msg['source'] == 'group') {
        // 先检查是否为好友
        final friendData = await _friendApi.details(msg['fromId']);
        if (kDebugMode) print('friend data: $friendData');
        // 不是好友 先添加好友
        if (friendData['code'] != 0) {
          CustomFlutterToast.showErrorToast('Ta还不是好友');
          final friend = {
            'id': msg['fromId'],
            'name': msg['msgContent']['formUserName'] ?? '',
            'portrait': msg['msgContent']['formUserPortrait'] ?? '',
          };
          final result = await Get.toNamed('/friend_request',
              arguments: {'friendInfo': friend});
          if (result != null && result) await _onGetMsgRecode(index: 0);
          return;
        }
        // 点击用户头像查看用户详情
        final result = await Get.toNamed('/friend_info', arguments: {
          'friendId': msg['fromId'],
          'isFromChatGroupPage': true,
        });
        if (kDebugMode) print('friend_info result: $result');
        if (result != null) {
          _targetId = result['fromId'];
          chatInfo = result;
          chatBackground = chatInfo['chatBackground'] ?? '';
          await _onGetMsgRecode(index: 0);
        }
      }
    } on Exception catch (e) {
      if (kDebugMode) print('onTapAvatar error: $e');
      CustomFlutterToast.showErrorToast('查看用户详情时发生错误: $e');
    }
  }

  // 在表情面板中点击删除按钮
  void removeChar() {
    String originalText = msgContentController
        .text; // textEditingController 我textField的Controller
    dynamic text;
    if (originalText.isNotEmpty) {
      text = originalText.characters.skipLast(1);
      msgContentController.text =
          "$text"; // 这里是做一次字符串的转化，我们不能直接as String去转，不然会报错
    }
    if (msgContentController.text.isEmpty) {
      update([const Key('chat_frame')]);
      isSend.value = false;
    }
  }

  void initData() async {
    if (kDebugMode) print('view type is: ${view.runtimeType}');
    chatInfo = Get.arguments?['chatInfo'] ?? {};
    _targetId = (chatInfo['fromId'] ??
            chatInfo['toId'] ??
            chatInfo['friendId'] ??
            chatInfo['id'] ??
            '')
        .toString()
        .trim();
    if (kDebugMode) print('chat_frame targetId: $chatInfo');
    if (kDebugMode && _targetId.isEmpty) {
      debugPrint('chat_frame targetId is empty, chatInfo: $chatInfo');
    }
    chatBackground = chatInfo['chatBackground'] ?? '';
  }

  Future<void> _resolveChatBackgroundDisplay() async {
    final int resolveVersion = ++_backgroundResolveVersion;
    final backgroundUrl = await NetworkUrlResolver.normalizeUrl(chatBackground);
    if (backgroundUrl.isEmpty) {
      if (_chatBackgroundDisplay.isEmpty) return;
      _chatBackgroundDisplay = '';
      if (!isClosed) {
        update([const Key('chat_frame')]);
      }
      return;
    }

    final cachedPath =
        await _mediaCacheService.getCachedLocalPathByUrl(backgroundUrl);
    if (resolveVersion != _backgroundResolveVersion || isClosed) return;

    final displayPath = cachedPath.isNotEmpty ? cachedPath : backgroundUrl;
    if (_chatBackgroundDisplay != displayPath) {
      _chatBackgroundDisplay = displayPath;
      update([const Key('chat_frame')]);
    }

    // 后台缓存新的背景图片，不阻塞UI
    _mediaCacheService
        .cacheFileByUrl(backgroundUrl, cacheKey: 'chat_bg_$_targetId')
        .then((path) {
      if (resolveVersion != _backgroundResolveVersion ||
          path.isEmpty ||
          isClosed) {
        return;
      }
      if (_chatBackgroundDisplay == backgroundUrl) return;
      if (_chatBackgroundDisplay == path) return;
      _chatBackgroundDisplay = path;
      if (!isClosed) update([const Key('chat_frame')]);
    });
  }

  void _preloadChatResources(List<dynamic> messages, {int maxCount = 24}) {
    _mediaCacheService.warmUpFromMessages(messages, maxCount: maxCount);

    final List<String> urls = [];
    final selfAvatar = globalData.currentAvatarUrl.toString().trim();
    if (selfAvatar.isNotEmpty) urls.add(selfAvatar);

    final targetAvatar = (chatInfo['portrait'] ?? '').toString().trim();
    if (targetAvatar.isNotEmpty) urls.add(targetAvatar);

    final backgroundUrl = chatBackground.trim();
    if (backgroundUrl.isNotEmpty) urls.add(backgroundUrl);

    for (final message in messages) {
      if (message is! Map) continue;
      final content = message['msgContent'];
      if (content is! Map) continue;

      final fromPortrait =
          (content['formUserPortrait'] ?? '').toString().trim();
      if (fromPortrait.isNotEmpty) urls.add(fromPortrait);
    }

    _mediaCacheService.warmUpUrls(urls, maxCount: 36);
  }

  @override
  void onInit() {
    super.onInit();

    // 快速初始化基础数据
    initData();

    // 添加滚动监听
    scrollController.addListener(() {
      if (scrollController.hasClients &&
          scrollController.position.pixels ==
              scrollController.position.minScrollExtent) {
        _loadMore();
      }
      // 追踪滚动位置，用于新消息自动滚动逻辑
      final atBottom = _checkIsAtBottom();
      if (isAtBottom.value != atBottom) {
        isAtBottom.value = atBottom;
      }
      if (_keepBottomLocked && _hasUserMovedAwayFromBottomLock()) {
        _stopBottomLock();
      }
      if (atBottom && scrollController.hasClients) {
        _lastAutoScrollTargetExtent = scrollController.position.maxScrollExtent;
      }
      // 滚动到底部时自动清除新消息提示
      if (atBottom && showNewMessageIndicator.value) {
        showNewMessageIndicator.value = false;
        _unreadNewMessageCount = 0;
      }
    });

    // 启动事件监听（轻量级操作）
    _eventListen();

    final restoredInitialMessages = _tryRestoreInitialMessages();
    if (restoredInitialMessages) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (isClosed) return;
        _scheduleScrollBottomStable(animated: false, delayMs: 16, retries: 3);
        _syncFromServer(_recordRequestVersion).catchError((error) {
          if (kDebugMode) print('后台同步消息失败: $error');
        });
      });
    } else {
      // 首帧后立刻加载本地消息，避免进入聊天页出现明显空白等待。
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (isClosed) return;
        _onGetMsgRecode().catchError((error) {
          if (kDebugMode) print('初始化过程中发生错误: $error');
        });
      });
    }
  }

  @override
  void onReady() {
    super.onReady();

    // 延迟执行耗时操作，确保页面完全渲染后再执行
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (isClosed) return;
      // 延迟检查好友状态
      if (chatInfo['type'] == 'user') {
        _onCheckFriend(_targetId);
      }

      // 延迟获取群成员信息
      _onGetMembers();

      // 延迟标记为已读
      _onRead(null);
    });
  }

  @override
  void onClose() {
    cancelVideoCompress();
    // 先标记 focusNode 已释放，防止异步回调继续使用
    _isFocusNodeDisposed = true;
    focusNode.dispose();
    _maxExtentWatcherTimer?.cancel();
    _bottomLockTimer?.cancel();
    for (final timer in _scrollBottomTimers) {
      timer.cancel();
    }
    _scrollBottomTimers.clear();
    msgContentController.dispose();
    scrollController.dispose();
    _subscription?.cancel();
    super.onClose();
  }
}

class _ChatFrameSnapshot {
  _ChatFrameSnapshot({
    required this.messages,
    required this.hasMore,
    required this.savedAt,
  });

  final List<dynamic> messages;
  final bool hasMore;
  final int savedAt;

  bool isExpired(int ttlMs) {
    return DateTime.now().millisecondsSinceEpoch - savedAt > ttlMs;
  }
}
