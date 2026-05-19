/// 卡顿检测器
///
/// 监控帧渲染时间，当检测到连续卡顿帧时触发降级回调，
/// 当性能恢复后触发恢复回调。
///
/// 设计为可测试：支持注入时间源（clock）以便单元测试中控制时间。
class JankDetector {
  /// 单帧渲染时间超过此阈值即视为卡顿帧（毫秒）
  static const int jankThresholdMs = 18;

  /// 连续卡顿帧数达到此阈值触发降级
  static const int consecutiveJankThreshold = 5;

  /// 恢复窗口：连续无卡顿帧持续此时长后恢复
  static const Duration recoveryWindow = Duration(seconds: 3);

  /// 降级回调
  final void Function()? onDegrade;

  /// 恢复回调
  final void Function()? onRecover;

  /// 可注入的时间源，用于测试
  final DateTime Function() _clock;

  int _consecutiveJankFrames = 0;
  DateTime? _lastJankTime;
  bool _isDegraded = false;

  /// 当前是否处于降级状态
  bool get isDegraded => _isDegraded;

  /// 连续卡顿帧计数（用于测试/调试）
  int get consecutiveJankFrames => _consecutiveJankFrames;

  /// 最后一次卡顿时间（用于测试/调试）
  DateTime? get lastJankTime => _lastJankTime;

  /// 创建卡顿检测器
  ///
  /// [onDegrade] - 触发降级时的回调
  /// [onRecover] - 恢复正常时的回调
  /// [clock] - 可选的时间源注入，默认使用 DateTime.now
  JankDetector({
    this.onDegrade,
    this.onRecover,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  /// 报告一帧的渲染时间
  ///
  /// 当帧时间超过 [jankThresholdMs] 时计为卡顿帧，
  /// 连续 [consecutiveJankThreshold] 帧卡顿触发降级。
  /// 当帧时间正常时重置连续计数，并检查是否满足恢复条件。
  void reportFrameTime(Duration frameTime) {
    if (frameTime.inMilliseconds > jankThresholdMs) {
      _consecutiveJankFrames++;
      _lastJankTime = _clock();
      if (_consecutiveJankFrames >= consecutiveJankThreshold && !_isDegraded) {
        _triggerDegradation();
      }
    } else {
      _consecutiveJankFrames = 0;
      _checkRecovery();
    }
  }

  /// 触发降级
  void _triggerDegradation() {
    _isDegraded = true;
    onDegrade?.call();
  }

  /// 检查是否满足恢复条件
  ///
  /// 条件：已处于降级状态，且距离最后一次卡顿已超过 [recoveryWindow]
  void _checkRecovery() {
    if (!_isDegraded) return;
    if (_lastJankTime == null) return;

    final now = _clock();
    final elapsed = now.difference(_lastJankTime!);
    if (elapsed >= recoveryWindow) {
      _isDegraded = false;
      _lastJankTime = null;
      onRecover?.call();
    }
  }

  /// 重置检测器状态
  void reset() {
    _consecutiveJankFrames = 0;
    _lastJankTime = null;
    _isDegraded = false;
  }
}
