import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:get/get.dart';
import 'package:linyu_mobile/components/custom_animated_dots_text/index.dart';
import 'package:linyu_mobile/components/custom_portrait/index.dart';
import 'package:linyu_mobile/design_system/animation/curves.dart';
import 'package:linyu_mobile/design_system/glass/glass_parameters.dart';
import 'package:linyu_mobile/design_system/glass/glass_wrapper.dart';
import 'package:linyu_mobile/pages/video_chat/logic.dart';
import 'package:linyu_mobile/utils/string.dart';
import 'package:linyu_mobile/utils/date.dart';
import 'package:linyu_mobile/utils/getx_config/config.dart';

class VideoChatPage extends CustomWidget<VideoChatLogic> {
  VideoChatPage({super.key});

  @override
  Widget buildWidget(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, result) {
          if (didPop) return;
          controller.showExitConfirmDialog(context);
        },
        child: Scaffold(
          body: Stack(
            children: [
              // 背景：模糊化联系人头像（blur ≥20px）- Req 14.1
              _buildBlurredAvatarBackground(),
              // 主体内容
              Positioned.fill(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (!controller.toUserIsReady ||
                        (controller.isOnlyAudio && controller.toUserIsReady))
                      buildAudioContent(),
                    if (controller.toUserIsReady && !controller.isOnlyAudio)
                      buildVideoContent(),
                  ],
                ),
              ),
              // 固定在底部的液态玻璃控制面板 - Req 14.1
              Positioned(
                bottom: 60,
                left: 0,
                right: 0,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: _AudioCallControlPanel(
                    controller: controller,
                    theme: theme,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 构建模糊化联系人头像背景 - Req 14.1
  /// 模糊半径 ≥20px
  Widget _buildBlurredAvatarBackground() {
    return Stack(
      children: [
        // 联系人头像全屏背景
        StringUtil.isNotNullOrEmpty(controller.userInfo['portrait'] ?? '')
            ? Image.network(
                controller.userInfo['portrait'] ?? '',
                fit: BoxFit.cover,
                height: double.infinity,
                width: double.infinity,
              )
            : Container(color: Colors.black),
        // 模糊效果 blur ≥20px (sigmaX/Y = 20)
        BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 25, sigmaY: 25),
          child: Container(
            color: Colors.black.withOpacity(0.4),
          ),
        ),
      ],
    );
  }

  /// 构建音频页面的内容
  Widget buildAudioContent() {
    return Column(
      children: [
        CustomPortrait(
          url: controller.userInfo['portrait'] ?? '',
          size: 100,
        ),
        const SizedBox(height: 16),
        Text(
          StringUtil.isNullOrEmpty(controller.userInfo['remark'])
              ? controller.userInfo['name'] ?? ''
              : controller.userInfo['remark'] ?? '',
          style: const TextStyle(color: Colors.white, fontSize: 20),
        ),
        const SizedBox(height: 10),
        if (controller.toUserIsReady && controller.isOnlyAudio)
          const CustomAnimatedDotsText(text: '正在语音通话中'),
        if (!controller.toUserIsReady)
          CustomAnimatedDotsText(
              text: controller.isSender ? '等待对方接听' : "对方请求通话"),
        const SizedBox(height: 60),
      ],
    );
  }

  /// 构建视频页面的内容
  Widget buildVideoContent() {
    return Expanded(
      child: Stack(
        children: [
          Obx(
            () => RTCVideoView(
              controller.isRemoteFullScreen.value
                  ? controller.localRenderer
                  : controller.remoteRenderer,
              objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
              mirror: true,
            ),
          ),
          Obx(() {
            return Positioned(
              left: controller.smallWindowOffset.value.dx,
              top: controller.smallWindowOffset.value.dy,
              child: GestureDetector(
                onPanUpdate: (details) {
                  controller.updateSmallWindowPosition(details.delta);
                },
                onTap: () {
                  controller.isRemoteFullScreen.value =
                      !controller.isRemoteFullScreen.value;
                },
                child: SizedBox(
                  width: 100,
                  height: 150,
                  child: RTCVideoView(
                    controller.isRemoteFullScreen.value
                        ? controller.remoteRenderer
                        : controller.localRenderer,
                    objectFit:
                        RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
                    mirror: true,
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}

/// 音频通话液态玻璃控制面板
///
/// 实现功能：
/// - 液态玻璃效果面板（半透明背景，模糊 ≥10px，圆角边框）- Req 14.1
/// - 通话控制按钮（挂断、静音、免提）液态玻璃圆形样式 - Req 14.2
/// - 按钮按压弹性缩放动画（缩小至 90%，释放恢复，200-400ms）- Req 14.2
/// - 通话连接成功脉冲动画（1-2 次脉冲环，≤1000ms）- Req 14.3
/// - 通话结束控制面板收缩消失动画（缩小至 0 + 淡出，200-500ms）- Req 14.4
class _AudioCallControlPanel extends StatefulWidget {
  final VideoChatLogic controller;
  final dynamic theme;

  const _AudioCallControlPanel({
    required this.controller,
    required this.theme,
  });

  @override
  State<_AudioCallControlPanel> createState() => _AudioCallControlPanelState();
}

class _AudioCallControlPanelState extends State<_AudioCallControlPanel>
    with TickerProviderStateMixin {
  /// 脉冲动画控制器 - Req 14.3
  late final AnimationController _pulseController;
  late final Animation<double> _pulseScaleAnimation;
  late final Animation<double> _pulseOpacityAnimation;

  /// 第二次脉冲动画控制器
  late final AnimationController _pulse2Controller;
  late final Animation<double> _pulse2ScaleAnimation;
  late final Animation<double> _pulse2OpacityAnimation;

  /// 面板退出动画控制器 - Req 14.4
  late final AnimationController _exitController;
  late final Animation<double> _exitScaleAnimation;
  late final Animation<double> _exitOpacityAnimation;

  /// 是否已播放脉冲动画
  bool _hasPulsed = false;

  /// 是否正在退出
  bool _isExiting = false;

  /// 上一次的 toUserIsReady 状态
  bool _previousToUserIsReady = false;

  @override
  void initState() {
    super.initState();
    _initPulseAnimation();
    _initExitAnimation();
    _previousToUserIsReady = widget.controller.toUserIsReady;
  }

  /// 初始化脉冲动画 - Req 14.3
  /// 1-2 次脉冲环，总持续时间 ≤1000ms
  void _initPulseAnimation() {
    // 第一次脉冲 (0-500ms)
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _pulseScaleAnimation = Tween<double>(begin: 1.0, end: 2.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeOut),
    );
    _pulseOpacityAnimation = Tween<double>(begin: 0.6, end: 0.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeOut),
    );

    // 第二次脉冲 (延迟200ms后开始, 0-500ms)
    _pulse2Controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _pulse2ScaleAnimation = Tween<double>(begin: 1.0, end: 2.5).animate(
      CurvedAnimation(parent: _pulse2Controller, curve: Curves.easeOut),
    );
    _pulse2OpacityAnimation = Tween<double>(begin: 0.4, end: 0.0).animate(
      CurvedAnimation(parent: _pulse2Controller, curve: Curves.easeOut),
    );
  }

  /// 初始化退出动画 - Req 14.4
  /// 面板从当前尺寸缩小至 0 并淡出，动画持续时间 200-500ms
  void _initExitAnimation() {
    _exitController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );
    _exitScaleAnimation = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(parent: _exitController, curve: LinyuCurves.fastOutSlowIn),
    );
    _exitOpacityAnimation = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(parent: _exitController, curve: Curves.easeIn),
    );
  }

  /// 播放连接成功脉冲动画 - Req 14.3
  void _playPulseAnimation() {
    if (_hasPulsed) return;
    _hasPulsed = true;

    // 第一次脉冲立即开始
    _pulseController.forward();

    // 第二次脉冲延迟 200ms 开始
    Future.delayed(const Duration(milliseconds: 200), () {
      if (mounted) {
        _pulse2Controller.forward();
      }
    });
  }

  /// 播放退出动画 - Req 14.4
  void playExitAnimation() {
    if (_isExiting) return;
    _isExiting = true;
    _exitController.forward();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _pulse2Controller.dispose();
    _exitController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // 检测通话连接状态变化，触发脉冲动画
    if (widget.controller.toUserIsReady && !_previousToUserIsReady) {
      _previousToUserIsReady = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _playPulseAnimation();
      });
    }

    return AnimatedBuilder(
      animation: Listenable.merge([_exitController]),
      builder: (context, child) {
        return Opacity(
          opacity: _isExiting ? _exitOpacityAnimation.value : 1.0,
          child: Transform.scale(
            scale: _isExiting ? _exitScaleAnimation.value : 1.0,
            child: child,
          ),
        );
      },
      child: Stack(
        alignment: Alignment.center,
        children: [
          // 脉冲动画环 - Req 14.3
          _buildPulseRings(),
          // 液态玻璃控制面板 - Req 14.1
          _buildGlassControlPanel(),
        ],
      ),
    );
  }

  /// 构建脉冲动画环 - Req 14.3
  Widget _buildPulseRings() {
    return AnimatedBuilder(
      animation: Listenable.merge([_pulseController, _pulse2Controller]),
      builder: (context, _) {
        return Stack(
          alignment: Alignment.center,
          children: [
            // 第一个脉冲环
            if (_pulseController.isAnimating || _pulseController.isCompleted)
              Transform.scale(
                scale: _pulseScaleAnimation.value,
                child: Opacity(
                  opacity: _pulseOpacityAnimation.value,
                  child: Container(
                    width: 200,
                    height: 80,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(40),
                      border: Border.all(
                        color: Colors.white,
                        width: 2,
                      ),
                    ),
                  ),
                ),
              ),
            // 第二个脉冲环
            if (_pulse2Controller.isAnimating || _pulse2Controller.isCompleted)
              Transform.scale(
                scale: _pulse2ScaleAnimation.value,
                child: Opacity(
                  opacity: _pulse2OpacityAnimation.value,
                  child: Container(
                    width: 200,
                    height: 80,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(40),
                      border: Border.all(
                        color: Colors.white,
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  /// 构建液态玻璃控制面板 - Req 14.1
  Widget _buildGlassControlPanel() {
    return GlassWrapper(
      config: const GlassConfig(
        blurSigma: 15.0,
        backgroundOpacity: 0.2,
        borderWidth: 1.0,
        borderRadius: BorderRadius.all(Radius.circular(24)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // 通话时长
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Obx(() => Text(
                    DateUtil.formatTimingTime(widget.controller.time.value),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                    ),
                  )),
            ),
            const SizedBox(height: 16),
            // 控制按钮行 - Req 14.2
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // 静音按钮
                Obx(
                  () => _GlassCircleButton(
                    icon: widget.controller.isAudioEnabled.value
                        ? const IconData(0xe654, fontFamily: 'IconFont')
                        : const IconData(0xe653, fontFamily: 'IconFont'),
                    onTap: widget.controller.toggleAudio,
                    size: 52,
                    iconSize: 24,
                  ),
                ),
                const SizedBox(width: 24),
                // 挂断按钮
                Obx(
                  () => Opacity(
                    opacity: widget.controller.isHangingUp.value ? 0.5 : 1.0,
                    child: AbsorbPointer(
                      absorbing: widget.controller.isHangingUp.value,
                      child: _GlassCircleButton(
                        icon: const IconData(0xe640, fontFamily: 'IconFont'),
                        onTap: () {
                          playExitAnimation();
                          widget.controller.onHangup();
                        },
                        size: 64,
                        iconSize: 28,
                        isDestructive: true,
                      ),
                    ),
                  ),
                ),
                // 接听按钮（仅接收方未接听时显示）
                if (!widget.controller.isSender &&
                    !widget.controller.toUserIsReady) ...[
                  const SizedBox(width: 24),
                  _GlassCircleButton(
                    icon: const IconData(0xe641, fontFamily: 'IconFont'),
                    onTap: widget.controller.onAccept,
                    size: 64,
                    iconSize: 28,
                    isAccept: true,
                  ),
                ],
                const SizedBox(width: 24),
                // 免提/视频按钮
                if (!widget.controller.isOnlyAudio)
                  Obx(
                    () => _GlassCircleButton(
                      icon: widget.controller.isVideoEnabled.value
                          ? const IconData(0xeca6, fontFamily: 'IconFont')
                          : const IconData(0xeca5, fontFamily: 'IconFont'),
                      onTap: widget.controller.toggleVideo,
                      size: 52,
                      iconSize: 24,
                    ),
                  )
                else
                  _GlassCircleButton(
                    icon: const IconData(0xe60c, fontFamily: 'IconFont'),
                    onTap: () {
                      // 免提功能 placeholder
                    },
                    size: 52,
                    iconSize: 24,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// 液态玻璃圆形按钮 - Req 14.2
///
/// 通话控制按钮使用液态玻璃圆形样式，
/// 按压时播放弹性缩放动画（按下缩小至原始尺寸的 90%，释放后恢复，200-400ms）
class _GlassCircleButton extends StatefulWidget {
  final IconData icon;
  final VoidCallback onTap;
  final double size;
  final double iconSize;
  final bool isDestructive;
  final bool isAccept;

  const _GlassCircleButton({
    required this.icon,
    required this.onTap,
    this.size = 52,
    this.iconSize = 24,
    this.isDestructive = false,
    this.isAccept = false,
  });

  @override
  State<_GlassCircleButton> createState() => _GlassCircleButtonState();
}

class _GlassCircleButtonState extends State<_GlassCircleButton>
    with SingleTickerProviderStateMixin {
  /// 按压弹性缩放动画控制器 - Req 14.2
  /// 缩小至 90%，释放恢复，200-400ms
  late final AnimationController _pressController;
  late final Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _pressController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 250), // 200-400ms range
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.90).animate(
      CurvedAnimation(
        parent: _pressController,
        curve: LinyuCurves.spring,
      ),
    );
  }

  @override
  void dispose() {
    _pressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => _pressController.forward(),
      onTapUp: (_) {
        _pressController.reverse();
        widget.onTap();
      },
      onTapCancel: () => _pressController.reverse(),
      child: AnimatedBuilder(
        animation: _scaleAnimation,
        builder: (context, child) {
          return Transform.scale(
            scale: _scaleAnimation.value,
            child: child,
          );
        },
        child: _buildButtonContent(),
      ),
    );
  }

  Widget _buildButtonContent() {
    // 挂断按钮使用红色背景
    if (widget.isDestructive) {
      return Container(
        width: widget.size,
        height: widget.size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: const Color(0xFFFF4C4C),
          border: Border.all(
            color: Colors.white.withOpacity(0.3),
            width: 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFFF4C4C).withOpacity(0.3),
              blurRadius: 12,
              spreadRadius: 2,
            ),
          ],
        ),
        child: Icon(
          widget.icon,
          size: widget.iconSize,
          color: Colors.white,
        ),
      );
    }

    // 接听按钮使用绿色背景
    if (widget.isAccept) {
      return Container(
        width: widget.size,
        height: widget.size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: const Color(0xFF4CAF50),
          border: Border.all(
            color: Colors.white.withOpacity(0.3),
            width: 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF4CAF50).withOpacity(0.3),
              blurRadius: 12,
              spreadRadius: 2,
            ),
          ],
        ),
        child: Icon(
          widget.icon,
          size: widget.iconSize,
          color: Colors.white,
        ),
      );
    }

    // 普通按钮使用液态玻璃圆形样式 - Req 14.2
    return ClipOval(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          width: widget.size,
          height: widget.size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withOpacity(0.15),
            border: Border.all(
              color: Colors.white.withOpacity(0.3),
              width: 1.0,
            ),
          ),
          child: Icon(
            widget.icon,
            size: widget.iconSize,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}
