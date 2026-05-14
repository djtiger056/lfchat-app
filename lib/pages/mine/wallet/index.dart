import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:linyu_mobile/components/app_bar_title/index.dart';
import 'package:linyu_mobile/pages/mine/wallet/logic.dart';
import 'package:linyu_mobile/utils/getx_config/config.dart';

class WalletPage extends CustomWidget<WalletLogic> {
  WalletPage({super.key});

  @override
  Widget buildWidget(BuildContext context) {
    final isWechat = theme.isWechat;
    return Scaffold(
      backgroundColor: theme.backgroundColor,
      appBar: AppBar(
        title: const AppBarTitle('账户余额'),
        centerTitle: true,
        backgroundColor: theme.backgroundColor,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
            decoration: BoxDecoration(
              color: theme.primaryColor,
              borderRadius: BorderRadius.circular(isWechat ? 12 : 14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '账户余额（人民币）',
                  style: TextStyle(
                    color: Color(0xEFFFFFFF),
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 10),
                Obx(
                  () => Text(
                    controller.formatAmount(controller.balance.value),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 34,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  '账单明细可查看每一笔余额变动',
                  style: TextStyle(
                    color: Color(0xDFFFFFFF),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              children: [
                Obx(
                  () => Column(
                    children: controller.records
                        .map(
                          (record) => _buildRecordItem(record),
                        )
                        .toList(),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecordItem(Map<String, dynamic> record) {
    final String title = (record['title'] ?? '').toString();
    final String time = (record['timeText'] ?? '').toString();
    final double amount = ((record['amount'] as num?) ?? 0).toDouble();
    final bool isIncome = amount >= 0;
    final String prefix = isIncome ? '+' : '-';
    return InkWell(
      onTap: () => controller.onTapBill(record),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(color: theme.dividerColor, width: 1),
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    time,
                    style: TextStyle(
                      color: Colors.grey[600],
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              '$prefix${controller.formatAmount(amount.abs())}',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: isIncome
                    ? const Color(0xFF4C9BFF)
                    : const Color(0xFF1F1F1F),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
