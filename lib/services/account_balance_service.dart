import 'package:get/get.dart';

class AccountBalanceService extends GetxController {
  final RxDouble balance = 1288.66.obs;
  final RxList<Map<String, dynamic>> billRecords = <Map<String, dynamic>>[].obs;

  @override
  void onInit() {
    super.onInit();
    _initSeedBills();
  }

  Future<double> getBalance() async {
    return balance.value;
  }

  Future<List<Map<String, dynamic>>> getBills() async {
    return billRecords.map((item) => Map<String, dynamic>.from(item)).toList();
  }

  Map<String, dynamic>? getBillById(String billId) {
    for (final bill in billRecords) {
      if ((bill['id'] ?? '').toString() == billId) {
        return Map<String, dynamic>.from(bill);
      }
    }
    return null;
  }

  Future<Map<String, dynamic>> increaseBalance({
    required double amount,
    required String title,
    String bizType = 'manual_in',
    String description = '',
    String relatedId = '',
  }) async {
    final normalized = amount.abs();
    balance.value += normalized;
    return _appendBill(
      title: title,
      amount: normalized,
      bizType: bizType,
      description: description,
      relatedId: relatedId,
    );
  }

  Future<Map<String, dynamic>?> decreaseBalance({
    required double amount,
    required String title,
    String bizType = 'manual_out',
    String description = '',
    String relatedId = '',
  }) async {
    final normalized = amount.abs();
    if (normalized <= 0) return null;
    if (balance.value < normalized) return null;
    balance.value -= normalized;
    return _appendBill(
      title: title,
      amount: -normalized,
      bizType: bizType,
      description: description,
      relatedId: relatedId,
    );
  }

  Future<Map<String, dynamic>?> sendTransfer({
    required double amount,
    required String targetName,
    String note = '',
    String relatedId = '',
  }) async {
    return decreaseBalance(
      amount: amount,
      title: '转账给$targetName',
      bizType: 'transfer_out',
      description: note,
      relatedId: relatedId,
    );
  }

  Future<Map<String, dynamic>?> sendRedPacket({
    required double amount,
    required String targetName,
    String blessing = '',
    String relatedId = '',
  }) async {
    return decreaseBalance(
      amount: amount,
      title: '发红包给$targetName',
      bizType: 'red_packet_out',
      description: blessing,
      relatedId: relatedId,
    );
  }

  Future<Map<String, dynamic>> receiveTransfer({
    required double amount,
    required String fromName,
    String relatedId = '',
  }) async {
    return increaseBalance(
      amount: amount,
      title: '收到$fromName的转账',
      bizType: 'transfer_in',
      description: '',
      relatedId: relatedId,
    );
  }

  Future<Map<String, dynamic>> receiveRedPacket({
    required double amount,
    required String fromName,
    String relatedId = '',
  }) async {
    return increaseBalance(
      amount: amount,
      title: '领取$fromName的红包',
      bizType: 'red_packet_in',
      description: '',
      relatedId: relatedId,
    );
  }

  Future<Map<String, dynamic>> refund({
    required double amount,
    required String title,
    String relatedId = '',
    String description = '发送失败自动退回',
  }) async {
    return increaseBalance(
      amount: amount,
      title: title,
      bizType: 'refund',
      description: description,
      relatedId: relatedId,
    );
  }

  String formatAmount(num amount) {
    return '¥${amount.toStringAsFixed(2)}';
  }

  Map<String, dynamic> _appendBill({
    required String title,
    required double amount,
    required String bizType,
    required String description,
    String relatedId = '',
  }) {
    final now = DateTime.now();
    final bill = <String, dynamic>{
      'id': now.microsecondsSinceEpoch.toString(),
      'title': title,
      'amount': amount,
      'currency': 'CNY',
      'bizType': bizType,
      'description': description,
      'relatedId': relatedId,
      'timeMillis': now.millisecondsSinceEpoch,
      'timeText': _formatTime(now),
      'balanceAfter': balance.value,
    };
    billRecords.insert(0, bill);
    return bill;
  }

  String _formatTime(DateTime dateTime) {
    String two(int value) => value.toString().padLeft(2, '0');
    return '${dateTime.year}-${two(dateTime.month)}-${two(dateTime.day)} '
        '${two(dateTime.hour)}:${two(dateTime.minute)}';
  }

  void _initSeedBills() {
    if (billRecords.isNotEmpty) return;
    final now = DateTime.now();
    final seed = <Map<String, dynamic>>[
      {
        'title': '咖啡消费',
        'amount': -26.50,
        'bizType': 'consume',
        'description': '线下门店消费',
        'time': now.subtract(const Duration(hours: 3, minutes: 20)),
      },
      {
        'title': '工资入账',
        'amount': 3200.00,
        'bizType': 'income',
        'description': '月度收入',
        'time': now.subtract(const Duration(days: 1, hours: 2)),
      },
      {
        'title': '会员订阅',
        'amount': -38.00,
        'bizType': 'subscription',
        'description': '自动扣费',
        'time': now.subtract(const Duration(days: 1, hours: 11)),
      },
      {
        'title': '扫码收款',
        'amount': 66.00,
        'bizType': 'income',
        'description': '商户付款',
        'time': now.subtract(const Duration(days: 3, hours: 1)),
      },
      {
        'title': '转账给好友',
        'amount': -120.00,
        'bizType': 'transfer_out',
        'description': '生活往来',
        'time': now.subtract(const Duration(days: 4, hours: 4)),
      },
    ];

    var runningBalance = balance.value;
    for (final item in seed) {
      final amount = (item['amount'] as num).toDouble();
      final time = item['time'] as DateTime;
      final bill = <String, dynamic>{
        'id': time.microsecondsSinceEpoch.toString(),
        'title': item['title'],
        'amount': amount,
        'currency': 'CNY',
        'bizType': item['bizType'],
        'description': item['description'],
        'relatedId': '',
        'timeMillis': time.millisecondsSinceEpoch,
        'timeText': _formatTime(time),
        'balanceAfter': runningBalance,
      };
      runningBalance -= amount;
      billRecords.add(bill);
    }
  }
}
