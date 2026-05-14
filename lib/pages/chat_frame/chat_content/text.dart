import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:linyu_mobile/utils/getx_config/config.dart';

class TextMessage extends StatelessThemeWidget {
  final dynamic value;
  final bool isRight;

  const TextMessage({
    super.key,
    required this.value,
    required this.isRight,
  });

  @override
  Widget build(BuildContext context) {
    final radius = Radius.circular(theme.chatBubbleRadius);
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: isRight ? theme.chatBubbleSent : theme.chatBubbleReceived,
        borderRadius: isRight
            ? BorderRadius.only(
                topLeft: radius,
                bottomLeft: radius,
                bottomRight: radius,
              )
            : BorderRadius.only(
                bottomLeft: radius,
                bottomRight: radius,
                topRight: radius,
              ),
      ),
      constraints: BoxConstraints(
        maxWidth: MediaQuery.of(Get.context!).size.width * 0.7,
      ),
      child: Text(
        value['msgContent']['content'],
        style: TextStyle(
            color: isRight ? theme.chatBubbleSentTextColor : null, fontSize: 14),
      ),
    );
  }
}
