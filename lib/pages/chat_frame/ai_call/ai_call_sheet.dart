import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:linyu_mobile/components/custom_animated_dots_text/index.dart';
import 'package:linyu_mobile/components/custom_icon_button/index.dart';
import 'package:linyu_mobile/components/custom_portrait/index.dart';
import 'package:linyu_mobile/pages/chat_frame/ai_call/ai_call_controller.dart';
import 'package:linyu_mobile/utils/date.dart';
import 'package:linyu_mobile/utils/getx_config/config.dart';
import 'package:linyu_mobile/utils/string.dart';

class AiCallSheetPage extends CustomWidget<AiCallController> {
  AiCallSheetPage({super.key});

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
              StringUtil.isNotNullOrEmpty(controller.targetPortrait)
                  ? Image.network(
                      controller.targetPortrait,
                      fit: BoxFit.cover,
                      height: double.infinity,
                      width: double.infinity,
                    )
                  : Container(color: Colors.black),
              BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 50, sigmaY: 50),
                child: Container(color: Colors.black.withOpacity(0.52)),
              ),
              Positioned.fill(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CustomPortrait(
                      url: controller.targetPortrait,
                      size: 100,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      controller.targetName,
                      style: const TextStyle(color: Colors.white, fontSize: 20),
                    ),
                    const SizedBox(height: 10),
                    Obx(() {
                      final state = controller.aiCallState.value;
                      final text = controller.stateText;
                      if (state == 'connecting' || state == 'reconnecting') {
                        return CustomAnimatedDotsText(text: text);
                      }
                      return Text(
                        text,
                        style: const TextStyle(
                            color: Colors.white70, fontSize: 14),
                      );
                    }),
                    const SizedBox(height: 56),
                  ],
                ),
              ),
              Positioned(
                bottom: 60,
                left: 0,
                right: 0,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: _buildActionButtons(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActionButtons() {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.2),
            borderRadius: const BorderRadius.all(Radius.circular(5)),
          ),
          child: Obx(
            () => Text(
              DateUtil.formatTimingTime(controller.time.value),
              style: const TextStyle(color: Colors.white),
            ),
          ),
        ),
        const SizedBox(height: 20),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Obx(
              () => CustomIconButton(
                icon: controller.isAiMuted.value ? Icons.mic_off : Icons.mic,
                onTap: controller.toggleMute,
                color: Colors.black.withOpacity(0.2),
                iconColor: Colors.white,
                iconSize: 22,
                width: 44,
                height: 44,
                radius: 44,
              ),
            ),
            const SizedBox(width: 20),
            Obx(
              () => Opacity(
                opacity: controller.isHangingUp.value ? 0.5 : 1.0,
                child: AbsorbPointer(
                  absorbing: controller.isHangingUp.value,
                  child: CustomIconButton(
                    icon: const IconData(0xe640, fontFamily: 'IconFont'),
                    onTap: controller.endAiCall,
                    color: theme.errorColor,
                    iconColor: Colors.white,
                    width: 52,
                    height: 52,
                    radius: 18,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 20),
            Obx(
              () => CustomIconButton(
                icon: controller.isAiSpeakerOn.value
                    ? Icons.volume_up
                    : Icons.hearing_disabled,
                onTap: controller.toggleSpeaker,
                color: Colors.black.withOpacity(0.2),
                iconColor: Colors.white,
                iconSize: 22,
                width: 44,
                height: 44,
                radius: 44,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
