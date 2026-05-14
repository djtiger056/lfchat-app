import 'package:flutter/material.dart';
import 'package:linyu_mobile/utils/getx_config/config.dart';

class TimeContent extends StatelessThemeWidget {
  final dynamic value;

  const TimeContent({super.key, required this.value});

  @override
  Widget build(BuildContext context) => Column(
        children: [
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 8),
            decoration: BoxDecoration(
              color: theme.isWechat
                  ? Colors.transparent
                  : const Color(0xFFFFFFFF),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              value,
              style: const TextStyle(fontSize: 12, color: Color(0xFF999999)),
            ),
          ),
        ],
      );
}
