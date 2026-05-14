import 'package:get/get.dart';
import 'package:linyu_mobile/services/account_balance_service.dart';

class WalletLogic extends GetxController {
  final AccountBalanceService accountBalanceService =
      Get.find<AccountBalanceService>();

  RxDouble get balance => accountBalanceService.balance;

  RxList<Map<String, dynamic>> get records => accountBalanceService.billRecords;

  String formatAmount(num amount) {
    return accountBalanceService.formatAmount(amount);
  }

  void onTapBill(Map<String, dynamic> bill) {
    Get.toNamed('/wallet_bill_detail', arguments: {
      'bill': Map<String, dynamic>.from(bill),
    });
  }
}
