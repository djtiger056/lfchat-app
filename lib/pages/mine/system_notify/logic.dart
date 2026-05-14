import 'package:flutter/cupertino.dart';
import 'package:get/get_state_manager/src/simple/get_controllers.dart';
import 'package:linyu_mobile/api/notify_api.dart';

class SystemNotifyLogic extends GetxController {
  final _notifyApi = NotifyApi();
  late List<dynamic> systemNotifyList = [];

  @override
  void onInit() {
    super.onInit();
    onGetSystemNotify();
  }

  void onGetSystemNotify() {
    _notifyApi.systemListNotify().then((res) {
      if (res['code'] == 0) {
        final data = res['data'];
        if (data is List) {
          systemNotifyList = data.where((item) {
            final createTime = item is Map ? item['createTime'] : null;
            final dt = _parseDate(createTime);
            if (dt == null) return true;
            return dt.year != 2024;
          }).toList();
        } else {
          systemNotifyList = [];
        }
        update([const Key('system_notify')]);
      }
    });
  }

  DateTime? _parseDate(dynamic input) {
    if (input == null) return null;
    if (input is int) {
      return DateTime.fromMillisecondsSinceEpoch(input);
    }
    if (input is String && input.isNotEmpty) {
      try {
        return DateTime.parse(input);
      } catch (_) {
        return null;
      }
    }
    return null;
  }
}
