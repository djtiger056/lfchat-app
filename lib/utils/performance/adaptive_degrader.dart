import 'package:get/get.dart';

import '../../design_system/glass/glass_parameters.dart';
import 'jank_detector.dart';

/// 自适应降级器
///
/// 基于 [JankDetector] 的卡顿检测结果，自动降级或恢复液态玻璃效果。
/// 当检测到连续卡顿帧时，降低模糊半径并关闭折射效果以减轻 GPU 负载；
/// 当性能恢复后自动恢复完整效果。
///
/// 降级策略（Requirements 13.5）：
/// - 模糊半径降至原值的 50%
/// - 折射强度归零
///
/// 恢复策略（Requirements 13.6）：
/// - 连续 3 秒无卡顿帧后恢复完整效果
class AdaptiveDegrader extends GetxController {
  /// 当前是否处于降级状态
  final RxBool isDegraded = false.obs;

  /// 内部卡顿检测器
  late final JankDetector _jankDetector;

  /// 可选的时间源注入（用于测试）
  final DateTime Function()? _clock;

  /// 创建自适应降级器
  ///
  /// [clock] - 可选的时间源注入，传递给内部 JankDetector
  AdaptiveDegrader({DateTime Function()? clock}) : _clock = clock;

  @override
  void onInit() {
    super.onInit();
    _jankDetector = JankDetector(
      onDegrade: _onDegrade,
      onRecover: _onRecover,
      clock: _clock,
    );
  }

  /// 降级回调：JankDetector 检测到连续卡顿时触发
  void _onDegrade() {
    isDegraded.value = true;
  }

  /// 恢复回调：JankDetector 检测到性能恢复时触发
  void _onRecover() {
    isDegraded.value = false;
  }

  /// 降级玻璃配置
  ///
  /// 将模糊半径降至 50%，折射强度归零。
  /// 用于在性能不足时减轻渲染负载。
  GlassConfig degrade(GlassConfig config) => config.copyWith(
        blurSigma: config.blurSigma * 0.5,
        refractionIntensity: 0.0,
      );

  /// 根据当前降级状态应用配置
  ///
  /// 如果当前处于降级状态，返回降级后的配置；
  /// 否则返回原始配置。
  GlassConfig applyConfig(GlassConfig config) {
    if (isDegraded.value) {
      return degrade(config);
    }
    return config;
  }

  /// 报告帧渲染时间
  ///
  /// 将帧时间委托给内部 [JankDetector] 进行分析。
  /// 应在每帧渲染完成后调用此方法。
  void reportFrameTime(Duration frameTime) {
    _jankDetector.reportFrameTime(frameTime);
  }

  /// 获取内部 JankDetector 的降级状态（用于调试）
  bool get jankDetectorIsDegraded => _jankDetector.isDegraded;

  /// 获取连续卡顿帧计数（用于调试）
  int get consecutiveJankFrames => _jankDetector.consecutiveJankFrames;

  /// 重置降级器状态
  void reset() {
    _jankDetector.reset();
    isDegraded.value = false;
  }

  @override
  void onClose() {
    reset();
    super.onClose();
  }
}
