import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import 'adaptive_degrader.dart';

class PerformanceSampler {
  static final Stopwatch _appLaunchWatch = Stopwatch();
  static bool _appLaunchStarted = false;
  static bool _firstFrameReady = false;

  /// 帧时间采样（最近 60 帧）
  static final List<int> _frameTimeSamplesMs = <int>[];

  /// 卡顿帧计数
  static int _jankFrameCount = 0;

  static final Stopwatch _navigationSwitchWatch = Stopwatch();
  static int? _navigationFrom;
  static final List<int> _navigationSamplesMs = <int>[];

  static final Stopwatch _chatFrameSwitchWatch = Stopwatch();
  static final List<int> _chatFrameSamplesMs = <int>[];

  static final Stopwatch _chatListScrollWatch = Stopwatch();
  static bool _chatListScrollActive = false;
  static double _chatListScrollStartOffset = 0;
  static final List<_ScrollSample> _chatListScrollSamples = <_ScrollSample>[];

  static void markAppLaunchStart() {
    if (_appLaunchStarted) return;
    _appLaunchStarted = true;
    _appLaunchWatch
      ..reset()
      ..start();
  }

  static void markFirstFrameReady() {
    if (!_appLaunchStarted || _firstFrameReady) return;
    _firstFrameReady = true;
    _appLaunchWatch.stop();
    _log('首屏渲染 ${_appLaunchWatch.elapsedMilliseconds}ms');
  }

  static void startNavigationSwitch({required int from, required int to}) {
    _navigationFrom = from;
    _navigationSwitchWatch
      ..reset()
      ..start();
  }

  static void finishNavigationSwitch({required int to}) {
    if (!_navigationSwitchWatch.isRunning) return;
    _navigationSwitchWatch.stop();
    final int elapsedMs = _navigationSwitchWatch.elapsedMilliseconds;
    _appendIntSample(_navigationSamplesMs, elapsedMs);
    _log('底栏切换 ${_navigationFrom ?? '-'}->$to ${elapsedMs}ms，均值 ${_avgInt(_navigationSamplesMs).toStringAsFixed(1)}ms');
    _navigationFrom = null;
  }

  static void startChatFrameSwitch() {
    _chatFrameSwitchWatch
      ..reset()
      ..start();
  }

  static void finishChatFrameSwitch() {
    if (!_chatFrameSwitchWatch.isRunning) return;
    _chatFrameSwitchWatch.stop();
    final int elapsedMs = _chatFrameSwitchWatch.elapsedMilliseconds;
    _appendIntSample(_chatFrameSamplesMs, elapsedMs);
    _log('聊天页切换 ${elapsedMs}ms，均值 ${_avgInt(_chatFrameSamplesMs).toStringAsFixed(1)}ms');
  }

  static void cancelChatFrameSwitch() {
    if (!_chatFrameSwitchWatch.isRunning) return;
    _chatFrameSwitchWatch
      ..stop()
      ..reset();
  }

  static void onRouteChanged(String route) {
    if (route.startsWith('/chat_frame')) {
      finishChatFrameSwitch();
    }
  }

  static void startChatListScroll(double offset) {
    if (_chatListScrollActive) return;
    _chatListScrollActive = true;
    _chatListScrollStartOffset = offset;
    _chatListScrollWatch
      ..reset()
      ..start();
  }

  static void finishChatListScroll(double offset) {
    if (!_chatListScrollActive || !_chatListScrollWatch.isRunning) return;
    _chatListScrollActive = false;
    _chatListScrollWatch.stop();
    final int elapsedMs = _chatListScrollWatch.elapsedMilliseconds;
    final double distance = (offset - _chatListScrollStartOffset).abs();
    final double speed = elapsedMs <= 0 ? 0 : (distance * 1000 / elapsedMs);
    _appendScrollSample(
      _ScrollSample(durationMs: elapsedMs, distancePx: distance, speedPxPerSec: speed),
    );

    final List<int> durations =
        _chatListScrollSamples.map((item) => item.durationMs).toList();
    final List<double> speeds =
        _chatListScrollSamples.map((item) => item.speedPxPerSec).toList();

    _log(
      '聊天列表滚动 ${elapsedMs}ms / ${distance.toStringAsFixed(1)}px / ${speed.toStringAsFixed(1)}px/s，均值 ${_avgInt(durations).toStringAsFixed(1)}ms / ${_avgDouble(speeds).toStringAsFixed(1)}px/s',
    );
  }

  /// 报告帧渲染时间
  ///
  /// 记录帧时间采样数据，并将帧时间转发给 [AdaptiveDegrader]
  /// 以触发自适应降级/恢复逻辑。
  static void reportFrameTime(Duration frameTime) {
    final int ms = frameTime.inMilliseconds;
    _appendFrameTimeSample(ms);
    if (ms > 18) {
      _jankFrameCount++;
    }

    // 转发给 AdaptiveDegrader（如果已注册）
    try {
      if (Get.isRegistered<AdaptiveDegrader>()) {
        Get.find<AdaptiveDegrader>().reportFrameTime(frameTime);
      }
    } catch (_) {
      // AdaptiveDegrader 未注册时忽略
    }
  }

  /// 获取平均帧时间（毫秒）
  static double get averageFrameTimeMs => _avgInt(_frameTimeSamplesMs);

  /// 获取估算平均帧率
  static double get averageFps {
    final double avgMs = averageFrameTimeMs;
    if (avgMs <= 0) return 60.0;
    return 1000.0 / avgMs;
  }

  /// 获取卡顿帧计数
  static int get jankFrameCount => _jankFrameCount;

  /// 获取卡顿帧占比
  static double get jankRatio {
    if (_frameTimeSamplesMs.isEmpty) return 0.0;
    return _frameTimeSamplesMs.where((ms) => ms > 18).length /
        _frameTimeSamplesMs.length;
  }

  static String getSummary() {
    final String firstFrame = _firstFrameReady
        ? '${_appLaunchWatch.elapsedMilliseconds}ms'
        : '未采样';
    final String navigation = _navigationSamplesMs.isEmpty
        ? '未采样'
        : '${_avgInt(_navigationSamplesMs).toStringAsFixed(1)}ms';
    final String chatFrame = _chatFrameSamplesMs.isEmpty
        ? '未采样'
        : '${_avgInt(_chatFrameSamplesMs).toStringAsFixed(1)}ms';
    final String chatList = _chatListScrollSamples.isEmpty
        ? '未采样'
        : '${_avgDouble(_chatListScrollSamples.map((item) => item.speedPxPerSec).toList()).toStringAsFixed(1)}px/s';
    final String frameTime = _frameTimeSamplesMs.isEmpty
        ? '未采样'
        : '${averageFrameTimeMs.toStringAsFixed(1)}ms (${averageFps.toStringAsFixed(1)}fps, jank:$_jankFrameCount)';
    return '首屏:$firstFrame, 底栏切换:$navigation, 聊天页切换:$chatFrame, 聊天列表滚动:$chatList, 帧时间:$frameTime';
  }

  static void _appendIntSample(List<int> list, int value) {
    if (list.length >= 20) {
      list.removeAt(0);
    }
    list.add(value);
  }

  static void _appendFrameTimeSample(int value) {
    if (_frameTimeSamplesMs.length >= 60) {
      _frameTimeSamplesMs.removeAt(0);
    }
    _frameTimeSamplesMs.add(value);
  }

  static void _appendScrollSample(_ScrollSample value) {
    if (_chatListScrollSamples.length >= 20) {
      _chatListScrollSamples.removeAt(0);
    }
    _chatListScrollSamples.add(value);
  }

  static double _avgInt(List<int> values) {
    if (values.isEmpty) return 0;
    final int total = values.fold<int>(0, (sum, value) => sum + value);
    return total / values.length;
  }

  static double _avgDouble(List<double> values) {
    if (values.isEmpty) return 0;
    final double total = values.fold<double>(0, (sum, value) => sum + value);
    return total / max(values.length, 1);
  }

  static void _log(String message) {
    if (kDebugMode || kProfileMode) {
      debugPrint('[Perf] $message');
    }
  }
}

class _ScrollSample {
  final int durationMs;
  final double distancePx;
  final double speedPxPerSec;

  const _ScrollSample({
    required this.durationMs,
    required this.distancePx,
    required this.speedPxPerSec,
  });
}
