import 'package:flutter/material.dart';
import 'package:linyu_mobile/components/app_bar_title/index.dart';
import 'package:linyu_mobile/pages/mine/wallet/bill_detail/logic.dart';
import 'package:linyu_mobile/utils/getx_config/config.dart';

class WalletBillDetailPage extends CustomWidget<WalletBillDetailLogic> {
  WalletBillDetailPage({super.key});

  @override
  Widget buildWidget(BuildContext context) {
    final bill = controller.bill;
    final double amount = ((bill['amount'] as num?) ?? 0).toDouble();
    final bool isIncome = amount >= 0;
    final String prefix = isIncome ? '+' : '-';

    return Scaffold(
      backgroundColor: theme.backgroundColor,
      appBar: AppBar(
        title: const AppBarTitle('账单详情'),
        centerTitle: true,
        backgroundColor: theme.backgroundColor,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  (bill['title'] ?? '').toString(),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  '$prefix${controller.formatAmount(amount.abs())}',
                  style: TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.w700,
                    color: isIncome
                        ? const Color(0xFF4C9BFF)
                        : const Color(0xFF1F1F1F),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                _buildInfoRow('类型', (bill['bizType'] ?? '').toString()),
                _buildInfoRow('时间', (bill['timeText'] ?? '').toString()),
                _buildInfoRow('币种', '人民币（CNY）'),
                _buildInfoRow(
                  '变动后余额',
                  controller.formatAmount(
                      ((bill['balanceAfter'] as num?) ?? 0).toDouble()),
                ),
                _buildInfoRow('账单编号', (bill['id'] ?? '').toString()),
                _buildInfoRow('关联单号', (bill['relatedId'] ?? '').toString()),
                _buildInfoRow('备注', (bill['description'] ?? '').toString()),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: theme.dividerColor, width: 1),
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 88,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 14,
                color: Color(0xFF7A7A7A),
              ),
            ),
          ),
          Expanded(
            child: Text(
              value.isEmpty ? '-' : value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 14,
                color: Color(0xFF1F1F1F),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
