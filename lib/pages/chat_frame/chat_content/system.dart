import 'dart:convert';

import 'package:flutter/material.dart';

import 'package:linyu_mobile/utils/getx_config/config.dart';

class SystemMessage extends StatelessThemeWidget {
  final dynamic value;

  const SystemMessage({super.key, this.value});

  @override
  Widget build(BuildContext context) {
    List<dynamic> systemMsgList = jsonDecode(value['content'] ?? '[]');
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
      decoration: BoxDecoration(
        color: theme.isWechat
            ? const Color(0xFFF2F2F2)
            : const Color(0xFFFFFFFF),
        borderRadius: BorderRadius.circular(4.0),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: systemMsgList.map((msg) {
          final isEmphasize = msg['isEmphasize'] as bool? ?? false;
          final content = msg['content'] as String? ?? '';
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 4.0),
            child: Text(
              content,
              style: TextStyle(
                fontSize: 12,
                color: isEmphasize
                    ? theme.primaryColor
                    : const Color(0xFF666666),
                fontWeight: isEmphasize ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
