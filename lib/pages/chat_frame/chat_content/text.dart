import 'package:flutter/material.dart';
import 'package:linyu_mobile/pages/chat_frame/chat_content/chat_bubble_wrapper.dart';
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
    return ChatBubbleWrapper(
      isRight: isRight,
      padding: const EdgeInsets.all(10),
      maxWidth: MediaQuery.sizeOf(context).width * 0.7,
      child: Text(
        value['msgContent']['content'],
        style: TextStyle(
            color: isRight ? theme.chatBubbleSentTextColor : null, fontSize: 14),
      ),
    );
  }
}
