import 'dart:async';
import 'dart:convert';
import 'package:flutter/cupertino.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart' as webrtc;
import 'package:get/get.dart';
import 'package:linyu_mobile/api/chat_list_api.dart';
import 'package:linyu_mobile/api/msg_api.dart';
import 'package:linyu_mobile/api/video_api.dart';
import 'package:linyu_mobile/components/CustomDialog/index.dart';
import 'package:linyu_mobile/components/custom_flutter_toast/index.dart';
import 'package:linyu_mobile/utils/web_socket.dart';

class VideoChatLogic extends GetxController {
  final _chatListApi = ChatListApi();
  final _wsManager = WebSocketUtil();
  final _videoApi = VideoApi();
  final _msgApi = MsgApi();
  final RTCVideoRenderer localRenderer = RTCVideoRenderer();
  final RTCVideoRenderer remoteRenderer = RTCVideoRenderer();
  late String userId;
  late bool isOnlyAudio;
  late bool isSender;
  late dynamic userInfo = {};
  bool toUserIsReady = false;
  Timer? timer;
  RxInt time = 0.obs;
  StreamSubscription? _subscription;
  RxBool isRemoteFullScreen = false.obs;
  RxBool isVideoEnabled = true.obs;
  RxBool isAudioEnabled = true.obs;
  late final Rx<Offset> smallWindowOffset;
  RxBool isHangingUp = false.obs; // 用于UI层判断挂断状态

  RTCPeerConnection? peerConnection;
  MediaStream? webcamStream;
  bool _isSelfHangup = false;
  bool _hasHandledInterrupt = false;
  bool _isHangingUp = false; // 防止重复点击挂断（内部标志）

  @override
  void onInit() async {
    super.onInit();
    userId = Get.arguments['userId'];
    isOnlyAudio = Get.arguments['isOnlyAudio'];
    isSender = Get.arguments['isSender'];
    smallWindowOffset = Offset(Get.size.width - 116, 16).obs;
    try {
      await onGetChatDetail();
      await initializeRenderers();
      await initRTCPeerConnection();
      final bool callReady = await videoCall();
      if (!callReady) return;
      videoEvent();
    } catch (e) {
      debugPrint('Error in onInit: $e');
      CustomFlutterToast.showErrorToast('当前网络不稳定，暂时无法建立通话~');
      _safeExitVideoChatPage();
    }
  }

  Future<void> onGetChatDetail() async {
    _chatListApi.detail(userId, 'user').then((res) {
      if (res['code'] == 0) {
        userInfo = res['data'];
        update([const Key('video_chat')]);
      }
    });
  }

  void updateSmallWindowPosition(Offset delta) {
    final screenSize = Get.size;

    // 计算新的位置
    double newX = smallWindowOffset.value.dx + delta.dx;
    double newY = smallWindowOffset.value.dy + delta.dy;

    // 确保小窗口不会超出屏幕边界
    newX = newX.clamp(0, screenSize.width - 100); // 100是小窗口的宽度
    newY = newY.clamp(0, screenSize.height - 150); // 150是小窗口的高度

    // 更新位置
    smallWindowOffset.value = Offset(newX, newY);
  }

  void videoEvent() {
    _subscription = _wsManager.eventStream.listen((event) {
      if (event['type'] == 'on-receive-video') {
        var data = event['content'];
        switch (data['type']) {
          case 'offer':
            handleVideoOfferMsg(data);
            break;
          case 'answer':
            handleVideoAnswerMsg(data);
            break;
          case 'candidate':
            handleNewICECandidateMsg(data);
            break;
          case 'hangup':
            handlerDestroyTime();
            CustomFlutterToast.showErrorToast('对方已挂断~');
            Get.back();
            break;
          case 'accept':
            onOffer();
            break;
        }
      }
    });
  }

  Future<void> handleVideoOfferMsg(data) async {
    final connection = peerConnection;
    if (connection == null) return;
    final RTCSessionDescription desc =
        RTCSessionDescription(data['desc']['sdp'], data['desc']['type']);
    await connection.setRemoteDescription(desc);
    RTCSessionDescription localDesc = await connection.createAnswer();
    await connection.setLocalDescription(localDesc);
    _videoApi.answer(userId, {'sdp': localDesc.sdp, 'type': localDesc.type});
  }

  Future<void> handleVideoAnswerMsg(data) async {
    final connection = peerConnection;
    if (connection == null) return;
    try {
      final RTCSessionDescription remoteDesc = RTCSessionDescription(
        data['desc']['sdp'],
        data['desc']['type'],
      );
      await connection.setRemoteDescription(remoteDesc);
    } catch (e) {
      debugPrint('Error in handleVideoAnswerMsg: $e');
    }
  }

  Future<void> handleNewICECandidateMsg(data) async {
    final connection = peerConnection;
    if (connection == null) return;
    try {
      final RTCIceCandidate candidate = RTCIceCandidate(
        data['candidate']['candidate'],
        data['candidate']['sdpMid'],
        data['candidate']['sdpMLineIndex'],
      );
      await connection.addCandidate(candidate);
    } catch (e) {
      debugPrint('Error in handleNewICECandidateMsg: $e');
    }
  }

  Future<void> onOffer() async {
    final connection = peerConnection;
    if (connection == null) return;
    try {
      RTCSessionDescription offer = await connection.createOffer();
      await connection.setLocalDescription(offer);
      await _videoApi.offer(userId, {'sdp': offer.sdp, 'type': offer.type});
    } catch (e) {
      debugPrint('Error in onOffer: $e');
    }
  }

  @override
  void onClose() {
    super.onClose();

    // 如果是用户主动挂断，不要重复设置标志
    if (!_isSelfHangup) {
      debugPrint('onClose: Setting _isSelfHangup = true (unexpected close)');
      _isSelfHangup = true;
    } else {
      debugPrint('onClose: _isSelfHangup already set');
    }

    // 清理资源
    _subscription?.cancel();
    handlerDestroyTime();
    localRenderer.dispose();
    remoteRenderer.dispose();
    webcamStream?.dispose();
    peerConnection?.close();

    debugPrint('onClose: Resources cleaned up');
  }

  Future<void> initializeRenderers() async {
    await localRenderer.initialize();
    await remoteRenderer.initialize();
  }

  Future<bool> videoCall() async {
    final connection = peerConnection;
    if (connection == null) {
      CustomFlutterToast.showErrorToast('通话初始化失败，请稍后重试~');
      _safeExitVideoChatPage();
      return false;
    }

    try {
      // 获取用户媒体流（音频和视频）
      final stream = await webrtc.navigator.mediaDevices.getUserMedia({
        'audio': true,
        'video': !isOnlyAudio, // 如果是音频通话，则禁用视频
      });
      webcamStream = stream;

      localRenderer.srcObject = stream;
      // 如果是音频通话，禁用视频轨道
      if (isOnlyAudio) {
        stream.getVideoTracks().forEach((track) {
          track.enabled = false;
        });
      }
      // 将所有的轨道添加到 PeerConnection
      stream.getTracks().forEach((track) {
        connection.addTrack(track, stream);
      });
      return true;
    } catch (e) {
      debugPrint('Error in videoCall: $e');
      final errorText = e.toString().toLowerCase();
      if (errorText.contains('permission') ||
          errorText.contains('denied') ||
          errorText.contains('notallowed')) {
        CustomFlutterToast.showErrorToast('未授予麦克风/相机权限，无法发起通话~');
      } else {
        CustomFlutterToast.showErrorToast('网络状态不佳，当前无法建立通话~');
      }
      _safeExitVideoChatPage();
      return false;
    }
  }

  Future<void> initRTCPeerConnection() async {
    // 配置 ICE 服务器
    final Map<String, dynamic> iceServer = {
      'iceServers': [
        {'urls': 'stun:stun.l.google.com:19302'},
        {
          'urls': 'turn:numb.viagenie.ca',
          'username': 'webrtc@live.com',
          'credential': 'muazkh',
        },
      ],
    };

    // 创建 PeerConnection
    peerConnection = await createPeerConnection(iceServer);
    // 设置 ICE 候选者事件处理
    peerConnection?.onIceCandidate = handleICECandidateEvent;
    // 设置 ICE 连接状态更改事件处理
    peerConnection?.onIceConnectionState = handleICEConnectionStateChangeEvent;
    // 设置 Track 事件处理
    peerConnection?.onTrack = handleTrackEvent;
  }

  Future<void> handleICECandidateEvent(RTCIceCandidate candidate) async {
    try {
      await _videoApi.candidate(userId, {
        'candidate': candidate.candidate,
        'sdpMid': candidate.sdpMid,
        'sdpMLineIndex': candidate.sdpMLineIndex,
      });
    } catch (e) {
      debugPrint('Error in handleICECandidateEvent: $e');
    }
  }

  void handleICEConnectionStateChangeEvent(RTCIceConnectionState? state) {
    if (state == null) return;
    switch (state) {
      case RTCIceConnectionState.RTCIceConnectionStateConnected:
      case RTCIceConnectionState.RTCIceConnectionStateCompleted:
        if (toUserIsReady) return;
        toUserIsReady = true;
        handlerDestroyTime();
        timer = Timer.periodic(const Duration(seconds: 1), (Timer t) {
          time.value = time.value + 1;
        });
        update([const Key('video_chat')]);
        break;
      case RTCIceConnectionState.RTCIceConnectionStateFailed:
      case RTCIceConnectionState.RTCIceConnectionStateDisconnected:
      case RTCIceConnectionState.RTCIceConnectionStateClosed:
        _handleCallInterrupted();
        break;
      default:
        break;
    }
  }

  void handleTrackEvent(RTCTrackEvent event) {
    remoteRenderer.srcObject = event.streams[0];
    update([const Key('video_chat')]);
  }

  void handlerDestroyTime() {
    if (timer != null && timer!.isActive) {
      timer!.cancel();
      timer = null;
    }
  }

  void onAccept() async {
    try {
      final res = await _videoApi.accept(userId);
      if (res['code'] == 0) {
        toUserIsReady = true;
      }
    } catch (e) {
      debugPrint('Error in onAccept: $e');
      CustomFlutterToast.showErrorToast('网络异常，暂时无法接听~');
    }
  }

  void onHangup() async {
    // 防止重复点击挂断
    if (_isHangingUp) {
      debugPrint('onHangup already in progress, skipping...');
      return;
    }
    _isHangingUp = true;
    isHangingUp.value = true; // 更新UI状态
    _isSelfHangup = true;

    debugPrint('onHangup: Starting hangup process');

    // 先停止计时器
    handlerDestroyTime();

    // 立即关闭页面，确保用户能看到页面关闭
    _safeExitVideoChatPage();

    // 在后台发送消息和API调用
    try {
      // 发送通话消息
      Map<String, dynamic> msg = {
        'toUserId': userId,
        'msgContent': {
          'type': 'call',
          'content': jsonEncode(
              {'type': isOnlyAudio ? "audio" : "video", 'time': time.value}),
        }
      };

      debugPrint('onHangup: Sending call message with time: ${time.value}');
      final res = await _msgApi.send(msg);
      if (res['code'] == 0) {
        WebSocketUtil.eventController
            .add({'type': 'on-receive-msg', 'content': res['data']});
        debugPrint('onHangup: Call message sent successfully');
      } else {
        debugPrint('onHangup: Call message failed with code: ${res['code']}');
      }
    } catch (e) {
      debugPrint('Error in onHangup send msg: $e');
    }

    try {
      await _videoApi.hangup(userId);
      debugPrint('onHangup: Hangup API called successfully');
    } catch (e) {
      debugPrint('Error in onHangup api: $e');
    }

    // 标记挂断完成，防止后续重复操作
    debugPrint('onHangup: Hangup process completed');
  }

  void toggleVideo() {
    final stream = webcamStream;
    if (stream == null) return;
    isVideoEnabled.value = !isVideoEnabled.value;
    stream.getVideoTracks().forEach((track) {
      track.enabled = isVideoEnabled.value;
    });
  }

  void toggleAudio() {
    final stream = webcamStream;
    if (stream == null) return;
    isAudioEnabled.value = !isAudioEnabled.value;
    stream.getAudioTracks().forEach((track) {
      track.enabled = isAudioEnabled.value;
    });
  }

  void _handleCallInterrupted() {
    if (_isSelfHangup || _hasHandledInterrupt) return;
    _hasHandledInterrupt = true;
    handlerDestroyTime();
    CustomFlutterToast.showErrorToast('通话连接已中断，请检查网络后重试~');
    _safeExitVideoChatPage();
  }

  void _safeExitVideoChatPage() {
    // 尝试关闭页面
    try {
      debugPrint('_safeExitVideoChatPage: Current route is ${Get.currentRoute}');
      Get.back();
      debugPrint('_safeExitVideoChatPage: Page closed successfully');
    } catch (e) {
      debugPrint('_safeExitVideoChatPage: Error closing page: $e');
    }
  }

  void showExitConfirmDialog(context) {
    CustomDialog.showTipDialog(context, text: "确定将结束本次通话，是否继续?", onOk: () {
      onHangup();
      Get.back();
    }, onCancel: () {});
  }
}
