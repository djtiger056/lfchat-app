import 'dart:convert';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:linyu_mobile/utils/getx_config/config.dart';

class FinancialMessage extends StatelessThemeWidget {
  final dynamic value;
  final bool isRight;

  const FinancialMessage({
    super.key,
    required this.value,
    required this.isRight,
  });

  @override
  Widget build(BuildContext context) {
    final String type = (value['msgContent']?['type'] ?? '').toString();
    final Map<String, dynamic> content =
        _decode(value['msgContent']?['content']);
    final double amount = ((content['amount'] as num?) ?? 0).toDouble();
    final String note = (content['note'] ?? '').toString();
    final String status = (content['status'] ?? 'wait_receive').toString();
    final bool received = status == 'received';

    final bool isRedPacket = type == 'red_packet';
    final Color cardColor = isRedPacket
        ? const Color(0xFFFA9D3B)
        : (isRight ? const Color(0xFF4E8CF8) : const Color(0xFF5B6B88));
    const Color textColor = Colors.white;
    final radius = Radius.circular(theme.chatBubbleRadius);
    final borderRadius = isRight
        ? BorderRadius.only(
            topLeft: radius,
            bottomLeft: radius,
            bottomRight: radius,
          )
        : BorderRadius.only(
            bottomLeft: radius,
            bottomRight: radius,
            topRight: radius,
          );

    return ClipRRect(
      borderRadius: borderRadius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12.0, sigmaY: 12.0),
        child: Container(
          width: 220,
          decoration: BoxDecoration(
            color: cardColor.withOpacity(0.9),
            borderRadius: borderRadius,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: const Color(0x26FFFFFF),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        isRedPacket ? Icons.redeem : Icons.currency_exchange,
                        color: textColor,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isRedPacket
                                ? '红包 ${_formatAmount(amount)}'
                                : '转账 ${_formatAmount(amount)}',
                            style: const TextStyle(
                              color: textColor,
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if (note.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              note,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: textColor.withOpacity(0.95),
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(
                  color: const Color(0x1A000000),
                  borderRadius: BorderRadius.only(
                    bottomLeft: radius,
                    bottomRight: radius,
                  ),
                ),
                child: Text(
                  received ? '已领取，点击查看账单详情' : '点击查看详情',
                  style: TextStyle(
                    color: textColor.withOpacity(0.96),
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Map<String, dynamic> _decode(dynamic content) {
    if (content is Map<String, dynamic>) return content;
    if (content is String && content.isNotEmpty) {
      final dynamic json = jsonDecode(content);
      if (json is Map<String, dynamic>) return json;
    }
    return <String, dynamic>{};
  }

  String _formatAmount(num amount) {
    return '¥${amount.toStringAsFixed(2)}';
  }
}
