import 'package:flutter/material.dart';
import 'package:linyu_mobile/utils/getx_config/config.dart';

class RetractionMessage extends StatelessThemeWidget {
  final bool isRight;
  final String? userName;

  const RetractionMessage({
    super.key,
    this.isRight = false,
    this.userName,
  });

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 6),
        alignment: Alignment.center,
        height: 24,
        constraints: const BoxConstraints(minHeight: 24),
        child: Text(
          isRight
              ? "你撤回了一条消息"
              : userName != null
                  ? "$userName 撤回了一条消息"
                  : " 对方撤回了一条消息",
          style: TextStyle(
            fontSize: 12,
            color: theme.isWechat
                ? const Color(0xFF999999)
                : Colors.black54,
          ),
        ),
      );
}
