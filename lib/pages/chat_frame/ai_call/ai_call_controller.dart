import 'dart:async';
import 'dart:collection';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:linyu_mobile/components/CustomDialog/index.dart';
import 'package:linyu_mobile/components/custom_flutter_toast/index.dart';
import 'package:linyu_mobile/utils/getx_config/global_data.dart';
import 'package:permission_handler/permission_handler.dart';

import 'ai_call_api.dart';
import 'ai_call_audio_player.dart';
import 'ai_call_event.dart';
import 'ai_call_ws_service.dart';

class AiCallController extends GetxController {
  final AiCallApi _api = AiCallApi();
  final AiCallWsService _wsService = AiCallWsService();
  final AiCallAudioPlayer _audioPlayer = AiCallAudioPlayer();
  final AiCallAudioRecorder _audioRecorder = AiCallAudioRecorder();
  final GlobalData _globalData = Get.find<GlobalData>();

  final RxString aiCallState = 'idle'.obs;
  final RxBool isAiCalling = false.obs;
  final RxBool isAiMuted = false.obs;
  final RxBool isAiSpeakerOn = true.obs;
  final RxBool isHangingUp = false.obs;
  final RxInt time = 0.obs;

  late final Map<String, dynamic> chatInfo;
  late final String chatId;
  late final String targetId;
  late final String targetName;
  late final String targetPortrait;

  String _deviceId = '';
  String _sessionId = '';
  String _wsUrl = '';
  bool _closedByUser = false;
  bool _isReconnecting = false;
  int _reconnectAttempt = 0;
  StreamSubscription<Uint8List>? _captureSub;
  Timer? _durationTimer;
  Timer? _pingTimer;
  Timer? _speakingFallbackTimer;
  Timer? _interruptCooldownTimer;
  final Queue<double> _recentCaptureEnergy = Queue<double>();
  int _interruptSpeechStreak = 0;

  static const List<int> _reconnectBackoffMs = <int>[500, 1000, 2000];
  static const int _captureNoiseWindow = 60;
  static const double _captureNoisePercentile = 0.6;
  static const double _interruptNoiseMultiplier = 1.8;
  static const double _interruptNoiseMargin = 220;
  static const double _interruptBaseThreshold = 2200;
  static const int _interruptMinSpeechFrames = 4;

  String get stateText {
    switch (aiCallState.value) {
      case 'connecting':
        return '连接中';
      case 'listening':
        return '你在说话';
      case 'speaking':
        return 'AI在说话';
      case 'reconnecting':
        return '重连中';
      case 'ended':
        return '通话已结束';
      case 'failed':
        return '连接失败';
      default:
        return '待机中';
    }
  }

  @override
  void onInit() {
    super.onInit();
    final args =
        Map<String, dynamic>.from(Get.arguments ?? <String, dynamic>{});
    chatInfo = Map<String, dynamic>.from(
      (args['chatInfo'] as Map?) ?? <String, dynamic>{},
    );
    chatId = (args['chatId'] ?? chatInfo['chatId'] ?? chatInfo['fromId'] ?? '')
        .toString();
    targetId = (args['targetId'] ?? chatInfo['fromId'] ?? '').toString();
    targetName =
        (chatInfo['remark'] ?? chatInfo['name'] ?? 'AI语音电话').toString();
    targetPortrait = (chatInfo['portrait'] ?? '').toString();
    startAiCall();
  }

  Future<void> startAiCall() async {
    if (isAiCalling.value) return;

    final permission = await Permission.microphone.request();
    if (!permission.isGranted) {
      CustomFlutterToast.showErrorToast('请先允许麦克风权限');
      aiCallState.value = 'failed';
      Get.back(result: <String, dynamic>{'state': aiCallState.value});
      return;
    }

    if (chatId.isEmpty || _globalData.currentUserId.isEmpty) {
      aiCallState.value = 'failed';
      CustomFlutterToast.showErrorToast('会话参数不完整，无法发起AI通话');
      Get.back(result: <String, dynamic>{'state': aiCallState.value});
      return;
    }

    _closedByUser = false;
    isAiCalling.value = true;
    isHangingUp.value = false;
    aiCallState.value = 'connecting';
    _interruptSpeechStreak = 0;
    _recentCaptureEnergy.clear();

    _bindWsCallbacks();
    try {
      _deviceId = await AiCallAudioBridge.getDeviceId();
      if (_deviceId.isEmpty) {
        _deviceId = 'android_${DateTime.now().millisecondsSinceEpoch}';
      }
      await _audioPlayer.start();
      await _audioPlayer.setSpeakerOn(isAiSpeakerOn.value);
      await _audioRecorder.start();
      _captureSub?.cancel();
      _captureSub = _audioRecorder.frames.listen(_onCaptureFrame);
      await _connectWithFreshToken();
      _startPingTimer();
    } catch (e) {
      if (kDebugMode) debugPrint('startAiCall failed: $e');
      await _failAndExit(_buildStartCallErrorMessage(e));
    }
  }

  Future<void> endAiCall({String reason = 'user_hangup'}) async {
    if (!isAiCalling.value || isHangingUp.value) return;
    isHangingUp.value = true;
    _closedByUser = true;
    final int durationSeconds = time.value;

    try {
      _sendEvent(
        type: 'session.end',
        payload: <String, dynamic>{'reason': reason},
      );
    } catch (_) {}

    await _disposeCallResources();
    aiCallState.value = 'ended';
    Get.back(result: <String, dynamic>{
      'state': aiCallState.value,
      'duration': durationSeconds,
      'isAiCall': true,
    });
  }

  void onAiInterrupt() {
    _sendEvent(
      type: 'interrupt',
      payload: <String, dynamic>{'reason': 'user_speaking'},
    );
    aiCallState.value = 'listening';
  }

  void onAiWsDisconnected() {
    if (!isAiCalling.value || _closedByUser) return;
    aiCallState.value = 'reconnecting';
    _tryReconnect();
  }

  Future<void> toggleMute() async {
    isAiMuted.value = !isAiMuted.value;
  }

  Future<void> toggleSpeaker() async {
    isAiSpeakerOn.value = !isAiSpeakerOn.value;
    await _audioPlayer.setSpeakerOn(isAiSpeakerOn.value);
  }

  void showExitConfirmDialog(context) {
    CustomDialog.showTipDialog(
      context,
      text: '确定将结束本次AI语音通话，是否继续?',
      onOk: () {
        endAiCall();
        Get.back();
      },
      onCancel: () {},
    );
  }

  void _bindWsCallbacks() {
    _wsService.onEvent = _onWsEvent;
    _wsService.onAudioFrame = _onWsAudioFrame;
    _wsService.onDisconnected = onAiWsDisconnected;
    _wsService.onError = (error) {
      if (kDebugMode) debugPrint('ai call ws error: $error');
    };
  }

  Future<void> _connectWithFreshToken() async {
    aiCallState.value = _isReconnecting ? 'reconnecting' : 'connecting';
    final tokenResp = await _api.createSessionToken(
      chatId: chatId,
      userId: _globalData.currentUserId,
      deviceId: _deviceId,
    );
    _sessionId = tokenResp.sessionId;
    _wsUrl = tokenResp.wsUrl;
    if (_wsUrl.isEmpty) {
      throw Exception('语音网关未返回可用的 WebSocket 地址');
    }
    if (kDebugMode) {
      final wsLog =
          _wsUrl.length > 160 ? '${_wsUrl.substring(0, 160)}...' : _wsUrl;
      debugPrint('ai_call ws connect: $wsLog');
    }
    await _wsService.connect(_wsUrl);
    _sendSessionStart();
  }

  void _sendSessionStart() {
    _sendEvent(
      type: 'session.start',
      payload: <String, dynamic>{
        'chat_id': chatId,
        'user_id': _globalData.currentUserId,
        'device_id': _deviceId,
        'audio': <String, dynamic>{
          'format': 'pcm16',
          'sample_rate': 16000,
          'channels': 1,
          'frame_ms': 20,
        },
        'memory_seed': <String, dynamic>{
          'summary': '',
          'persona_id': 'default',
        },
      },
    );
  }

  void _startPingTimer() {
    _pingTimer?.cancel();
    _pingTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      if (!_wsService.isConnected || _sessionId.isEmpty) return;
      _sendEvent(
        type: 'ping',
        payload: <String, dynamic>{
          'client_ts': DateTime.now().millisecondsSinceEpoch,
        },
      );
    });
  }

  void _startDurationTimerIfNeeded() {
    _durationTimer ??=
        Timer.periodic(const Duration(seconds: 1), (_) => time.value += 1);
  }

  void _onWsEvent(AiCallEvent event) {
    switch (event.type) {
      case 'session.started':
      case 'session.ready':
        aiCallState.value = 'listening';
        _reconnectAttempt = 0;
        _isReconnecting = false;
        _startDurationTimerIfNeeded();
        break;
      case 'transcript.ai.delta':
        aiCallState.value = 'speaking';
        break;
      case 'transcript.ai.done':
      case 'transcript.ai.final':
        aiCallState.value = 'listening';
        break;
      case 'transcript.user':
      case 'transcript.user.delta':
      case 'transcript.user.final':
        aiCallState.value = 'listening';
        break;
      case 'session.ended':
        endAiCall(reason: 'server_ended');
        break;
      case 'error':
        _handleServerError(event.payload);
        break;
      default:
        break;
    }
  }

  Future<void> _onWsAudioFrame(Uint8List frame) async {
    if (!isAiCalling.value || frame.isEmpty) return;
    aiCallState.value = 'speaking';
    _speakingFallbackTimer?.cancel();
    _speakingFallbackTimer = Timer(const Duration(milliseconds: 260), () {
      if (aiCallState.value == 'speaking') aiCallState.value = 'listening';
    });
    await _audioPlayer.write(frame);
  }

  void _onCaptureFrame(Uint8List frame) {
    if (!isAiCalling.value || !_wsService.isConnected) return;
    if (isAiMuted.value) return;
    _wsService.sendAudioFrame(frame);

    final double avgAbs = _frameAvgAbs(frame);
    _rememberCaptureEnergy(avgAbs);

    if (aiCallState.value != 'speaking') {
      _interruptSpeechStreak = 0;
      return;
    }
    if (_shouldInterrupt(avgAbs)) {
      if (_interruptCooldownTimer != null) return;
      onAiInterrupt();
      _interruptSpeechStreak = 0;
      _interruptCooldownTimer = Timer(const Duration(milliseconds: 900), () {
        _interruptCooldownTimer = null;
      });
    }
  }

  bool _shouldInterrupt(double avgAbs) {
    if (avgAbs <= 0) {
      _interruptSpeechStreak = 0;
      return false;
    }

    final double noiseFloor = _estimateCaptureNoiseFloor();
    final double dynamicThreshold = math.max(
      _interruptBaseThreshold,
      noiseFloor * _interruptNoiseMultiplier + _interruptNoiseMargin,
    );

    if (avgAbs >= dynamicThreshold) {
      _interruptSpeechStreak += 1;
    } else {
      _interruptSpeechStreak = 0;
    }
    return _interruptSpeechStreak >= _interruptMinSpeechFrames;
  }

  double _frameAvgAbs(Uint8List frame) {
    if (frame.length < 2) return 0;
    int sumAbs = 0;
    int sampleCount = 0;
    for (int i = 0; i + 1 < frame.length; i += 2) {
      final int sample = _int16Le(frame[i], frame[i + 1]);
      sumAbs += sample.abs();
      sampleCount++;
    }
    if (sampleCount == 0) return 0;
    return sumAbs / sampleCount;
  }

  void _rememberCaptureEnergy(double energy) {
    if (energy <= 0) return;
    _recentCaptureEnergy.addLast(energy);
    while (_recentCaptureEnergy.length > _captureNoiseWindow) {
      _recentCaptureEnergy.removeFirst();
    }
  }

  double _estimateCaptureNoiseFloor() {
    if (_recentCaptureEnergy.isEmpty) return 0;
    final List<double> values = _recentCaptureEnergy.toList()..sort();
    final int rawIndex =
        ((values.length - 1) * _captureNoisePercentile).floor();
    final int index = rawIndex < 0
        ? 0
        : (rawIndex >= values.length ? values.length - 1 : rawIndex);
    return values[index];
  }

  int _int16Le(int low, int high) {
    int value = (high << 8) | low;
    if ((value & 0x8000) != 0) value -= 0x10000;
    return value;
  }

  void _handleServerError(Map<String, dynamic> payload) {
    final code = (payload['code'] ?? '').toString().trim();
    final message = (payload['message'] ?? 'AI语音通话异常').toString();
    final retryable = payload['retryable'] == true;

    if (code == 'SESSION_NOT_STARTED' ||
        code == 'BAD_EVENT' ||
        code == 'BAD_AUDIO_FRAME' ||
        code == 'GATEWAY_DISABLED') {
      _failAndExit(message);
      return;
    }

    if (code == 'INVALID_TOKEN' ||
        code == 'TOKEN_EXPIRED' ||
        code == 'SESSION_NOT_FOUND' ||
        code == 'SESSION_CONFLICT' ||
        code == 'SESSION_TIMEOUT' ||
        code == 'SESSION_FAILED' ||
        retryable ||
        _isKnownRetryCode(code)) {
      if (code == 'INTERNAL_ERROR' && _wsService.isConnected) {
        if (kDebugMode) {
          debugPrint(
              'ai call recoverable turn error while ws connected: $message');
        }
        aiCallState.value = 'listening';
        return;
      }
      onAiWsDisconnected();
      return;
    }

    _failAndExit(message);
  }

  bool _isKnownRetryCode(String code) {
    return code == 'SESSION_TIMEOUT' ||
        code == 'SESSION_FAILED' ||
        code == 'INTERNAL_ERROR' ||
        code == 'TOKEN_EXPIRED';
  }

  String _buildStartCallErrorMessage(Object error) {
    final raw = error.toString().trim();
    if (raw.isEmpty) {
      return '语音连接失败，请稍后重试';
    }
    if (raw.length > 120) {
      return '语音连接失败: ${raw.substring(0, 120)}...';
    }
    return '语音连接失败: $raw';
  }

  Future<void> _tryReconnect() async {
    if (_isReconnecting || _closedByUser) return;
    _isReconnecting = true;

    while (_reconnectAttempt < _reconnectBackoffMs.length &&
        !_closedByUser &&
        isAiCalling.value) {
      final delayMs = _reconnectBackoffMs[_reconnectAttempt];
      _reconnectAttempt += 1;
      aiCallState.value = 'reconnecting';
      await Future<void>.delayed(Duration(milliseconds: delayMs));

      if (_closedByUser || !isAiCalling.value) {
        _isReconnecting = false;
        return;
      }

      try {
        await _connectWithFreshToken();
        _isReconnecting = false;
        return;
      } catch (e) {
        if (kDebugMode)
          debugPrint('ai reconnect failed[$_reconnectAttempt]: $e');
      }
    }

    _isReconnecting = false;
    await _failAndExit('连接失败，请切换文字聊天');
  }

  void _sendEvent({
    required String type,
    Map<String, dynamic>? payload,
  }) {
    if (_sessionId.isEmpty) return;
    _wsService.sendEvent(
      AiCallEvent.create(
        type: type,
        sessionId: _sessionId,
        payload: payload ?? const <String, dynamic>{},
      ),
    );
  }

  Future<void> _failAndExit(String message) async {
    if (!isAiCalling.value) return;
    aiCallState.value = 'failed';
    CustomFlutterToast.showErrorToast(message);
    await _disposeCallResources();
    if (Get.isOverlaysOpen == true || Get.currentRoute == '/ai_voice_call') {
      Get.back(result: <String, dynamic>{'state': aiCallState.value});
    }
  }

  Future<void> _disposeCallResources() async {
    isAiCalling.value = false;
    _pingTimer?.cancel();
    _pingTimer = null;
    _durationTimer?.cancel();
    _durationTimer = null;
    _speakingFallbackTimer?.cancel();
    _speakingFallbackTimer = null;
    _interruptCooldownTimer?.cancel();
    _interruptCooldownTimer = null;
    _interruptSpeechStreak = 0;
    _recentCaptureEnergy.clear();
    await _captureSub?.cancel();
    _captureSub = null;
    await _audioRecorder.stop();
    await _audioPlayer.stop();
    await _wsService.close(manual: true);
  }

  @override
  void onClose() {
    _closedByUser = true;
    _disposeCallResources();
    _audioRecorder.dispose();
    super.onClose();
  }
}
