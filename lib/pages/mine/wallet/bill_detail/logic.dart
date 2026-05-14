import 'package:get/get.dart';
import 'package:linyu_mobile/services/account_balance_service.dart';

class WalletBillDetailLogic extends GetxController {
  final AccountBalanceService accountBalanceService =
      Get.find<AccountBalanceService>();

  late Map<String, dynamic> bill;

  @override
  void onInit() {
    super.onInit();
    bill = Map<String, dynamic>.from(Get.arguments?['bill'] ?? {});
  }

  String formatAmount(num amount) {
    return accountBalanceService.formatAmount(amount);
  }
}
