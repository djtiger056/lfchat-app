import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:linyu_mobile/components/custom_button/index.dart';
import 'package:linyu_mobile/design_system/glass/glass_parameters.dart';
import 'package:linyu_mobile/design_system/glass/glass_wrapper.dart';
import 'package:linyu_mobile/utils/getx_config/global_theme_config.dart';

class CustomDialog {
  static void showTipDialog(BuildContext context,
      {required String text,
      required VoidCallback onOk,
      VoidCallback? onCancel}) {
    GlobalThemeConfig theme = Get.find<GlobalThemeConfig>();
    showGeneralDialog(
      context: context,
      barrierDismissible: false,
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      barrierColor: Colors.black54,
      transitionDuration: const Duration(milliseconds: 250),
      pageBuilder: (context, animation, secondaryAnimation) {
        return const SizedBox.shrink();
      },
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        // Appear: scale 0.8→1.0 with easeOutBack (elastic curve)
        // Disappear: scale 1.0→0.8
        final curvedAnimation = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutBack,
          reverseCurve: Curves.easeIn,
        );
        final scaleAnimation = Tween<double>(
          begin: 0.8,
          end: 1.0,
        ).animate(curvedAnimation);

        return ScaleTransition(
          scale: scaleAnimation,
          child: FadeTransition(
            opacity: animation,
            child: Dialog(
              backgroundColor: Colors.transparent,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12.0),
              ),
              child: GlassWrapper(
                config: GlassConfig(
                  blurSigma: 15.0,
                  backgroundOpacity: 0.25,
                  borderWidth: 1.0,
                  refractionIntensity: 0.2,
                  tintColor: Theme.of(context).brightness == Brightness.dark
                      ? Colors.grey[900]
                      : Colors.white,
                  borderRadius: BorderRadius.circular(12.0),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '提示',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: theme.primaryColor,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(text, textAlign: TextAlign.center),
                      const SizedBox(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          Expanded(
                            child: CustomButton(
                              text: '确定',
                              onTap: () {
                                onOk();
                                Navigator.of(context).pop();
                              },
                              width: 120,
                              height: 34,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: CustomButton(
                              text: '取消',
                              onTap: () {
                                onCancel?.call();
                                Navigator.of(context).pop();
                              },
                              type: 'minor',
                              height: 34,
                              width: 120,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
