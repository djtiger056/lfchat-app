import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:linyu_mobile/utils/db/message_db_service.dart';
import 'package:linyu_mobile/utils/getx_config/global_data.dart';
import 'package:linyu_mobile/utils/web_socket.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MineLogic extends GetxController {
  late dynamic currentUserInfo = {};
  final _wsManager = Get.find<WebSocketUtil>();
  final _globalData = Get.find<GlobalData>();
  final SharedPreferences _prefs = Get.find<SharedPreferences>();

  void init() async {
    currentUserInfo['name'] = _prefs.getString('username');
    currentUserInfo['portrait'] = _prefs.getString('portrait');
    currentUserInfo['account'] = _prefs.getString('account');
    currentUserInfo['sex'] = _prefs.getString('sex');
    update([const Key("mine")]);
  }

  void handlerLogout() async {
    await MessageDbService().close();
    await _prefs.remove('x-token');
    await _prefs.remove('username');
    await _prefs.remove('userId');
    await _prefs.remove('account');
    await _prefs.remove('portrait');
    await _prefs.remove('sex');
    const bool isLogout = true;
    _globalData.currentToken = null;
    _wsManager.disconnect();
    if (kDebugMode) debugPrint('logout success: $isLogout');
    if (isLogout) Get.offAllNamed('/login');
  }

  void handlerSwitchAccount() async {
    await MessageDbService().close();
    await _prefs.remove('x-token');
    await _prefs.remove('username');
    await _prefs.remove('userId');
    await _prefs.remove('account');
    await _prefs.remove('portrait');
    await _prefs.remove('sex');
    _globalData.currentToken = null;
    _wsManager.disconnect();
    if (kDebugMode) debugPrint('switch account success');
    Get.offAllNamed('/login');
  }

  @override
  void onInit() {
    init();
    if (kDebugMode) debugPrint('currentToken: ${_globalData.currentToken}');
    super.onInit();
  }
}
