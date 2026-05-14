import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:linyu_mobile/api/user_api.dart';
import 'package:linyu_mobile/components/custom_flutter_toast/index.dart';
import 'package:linyu_mobile/utils/encrypt.dart';

class RegisterPageLogic extends GetxController {
  final _useApi = UserApi();

  //用户名
  final usernameController = TextEditingController();

  //账号
  final accountController = TextEditingController();

  //密码
  final passwordController = TextEditingController();

  int _userTextLength = 0;

  int get userTextLength => _userTextLength;

  set userTextLength(int value) {
    _userTextLength = value;
    update([const Key("register")]);
  }

  int _accountTextLength = 0;

  int get accountTextLength => _accountTextLength;

  set accountTextLength(int value) {
    _accountTextLength = value;
    update([const Key("register")]);
  }

  int _passwordTextLength = 0;

  int get passwordTextLength => _passwordTextLength;

  set passwordTextLength(int value) {
    _passwordTextLength = value;
    update([const Key("register")]);
  }

  //用户名输入长度
  void onUserTextChanged(String value) {
    userTextLength = value.length;
    if (userTextLength >= 30) userTextLength = 30;
  }

  //用户账号输入长度
  void onAccountTextChanged(String value) {
    accountTextLength = value.length;
    if (accountTextLength >= 30) accountTextLength = 30;
  }

  //用户密码输入长度
  void onPasswordTextChanged(String value) {
    passwordTextLength = value.length;
    if (passwordTextLength >= 16) passwordTextLength = 16;
  }

  //注册
  void onRegister() async {
    String username = usernameController.text;
    String account = accountController.text;
    String password = passwordController.text;
    if (username.isEmpty || account.isEmpty || password.isEmpty) {
      CustomFlutterToast.showErrorToast("不能为空，请填写完整！");
    } else {
      final encryptedPassword = await passwordEncrypt(password);
      assert(encryptedPassword != "-1");
      final registerResult =
          await _useApi.register(username, account, encryptedPassword);
      if (registerResult['code'] == 0) {
        CustomFlutterToast.showSuccessToast(registerResult['msg']);
        Get.back();
      } else {
        CustomFlutterToast.showErrorToast(registerResult['msg']);
      }
    }
  }

  @override
  void onClose() {
    usernameController.dispose();
    accountController.dispose();
    passwordController.dispose();
    super.onClose();
  }
}
