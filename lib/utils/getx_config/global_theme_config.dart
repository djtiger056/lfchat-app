import 'package:flutter/cupertino.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

class GlobalThemeConfig extends GetxController {
  static const List<String> _supportedThemeModes = [
    'blue',
    'pink',
    'wechat',
  ];

  late RxString themeMode = 'wechat'.obs;

  void changeThemeMode(String mode) {
    final targetMode = _supportedThemeModes.contains(mode) ? mode : 'blue';
    if (themeMode.value == targetMode) return;
    themeMode.value = targetMode;
    _saveThemeMode(targetMode);
    update();
  }

  Future<void> _saveThemeMode(String mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('themeMode', mode);
  }

  Future<void> _loadThemeMode() async {
    final prefs = await SharedPreferences.getInstance();
    final savedMode = prefs.getString('themeMode');
    if (savedMode == null || !_supportedThemeModes.contains(savedMode)) return;
    themeMode.value = savedMode;
    update();
  }

  @override
  void onInit() {
    super.onInit();
    _loadThemeMode();
  }

  bool get isWechat => themeMode.value == 'wechat';

  String get assetThemeMode => themeMode.value;

  //主题色
  Color get primaryColor {
    switch (themeMode.value) {
      case 'blue':
        return const Color(0xFF4C9BFF);
      case 'pink':
        return const Color(0xFFFFA0CF);
      case 'wechat':
        return const Color(0xFF4C9BFF);
      default:
        return const Color(0xFF4C9BFF);
    }
  }

  Color get boldColor {
    switch (themeMode.value) {
      case 'blue':
        return const Color(0xFF0060D9);
      case 'pink':
        return const Color(0xFFFF53A8);
      case 'wechat':
        return const Color(0xFF2B7DE9);
      default:
        return const Color(0xFF0060D9);
    }
  }

  Color get minorColor {
    switch (themeMode.value) {
      case 'blue':
        return const Color(0xFFDFF4FF);
      case 'pink':
        return const Color(0xFFFBEBFF);
      case 'wechat':
        return const Color(0xFFE8F2FF);
      default:
        return const Color(0xFFDFF4FF);
    }
  }

  Color get qrColor {
    switch (themeMode.value) {
      case 'blue':
        return const Color(0xFFA0D9F6);
      case 'pink':
        return const Color(0xFFF5CFFF);
      case 'wechat':
        return const Color(0xFF7FBFFF);
      default:
        return const Color(0xFFA0D9F6);
    }
  }

  //搜索框背景色
  Color get searchBarColor {
    switch (themeMode.value) {
      case 'blue':
        return const Color(0xFFE3ECFF);
      case 'pink':
        return const Color(0xFFFBEDFF);
      case 'wechat':
        return const Color(0xFFF0F4F8);
      default:
        return const Color(0xFFE3ECFF);
    }
  }

  Color get backgroundColor {
    switch (themeMode.value) {
      case 'wechat':
        return const Color(0xFFF5F7FA);
      default:
        return const Color(0xFFF9FBFF);
    }
  }

  Color get panelBackgroundColor {
    switch (themeMode.value) {
      case 'wechat':
        return const Color(0xFFF5F7FA);
      default:
        return const Color(0xFFEDF2F9);
    }
  }

  Color get navigationBarColor {
    switch (themeMode.value) {
      case 'wechat':
        return const Color(0xFFF5F7FA);
      default:
        return const Color(0xFFEDF2F9);
    }
  }

  Color get dividerColor {
    switch (themeMode.value) {
      case 'wechat':
        return const Color(0xFFF0F2F5);
      default:
        return const Color(0xFFE5EAF0);
    }
  }

  Color get chatBubbleSent {
    switch (themeMode.value) {
      case 'wechat':
        return const Color(0xFF4C9BFF);
      default:
        return primaryColor;
    }
  }

  Color get chatBubbleReceived {
    return const Color(0xFFFFFFFF);
  }

  Color get chatBubbleSentTextColor {
    switch (themeMode.value) {
      case 'wechat':
        return const Color(0xFFFFFFFF);
      default:
        return const Color(0xFFFFFFFF);
    }
  }

  double get chatBubbleRadius {
    switch (themeMode.value) {
      case 'wechat':
        return 16;
      default:
        return 10;
    }
  }

  double get toolButtonRadius {
    switch (themeMode.value) {
      case 'wechat':
        return 12;
      default:
        return 15;
    }
  }

  double get searchBoxRadius {
    switch (themeMode.value) {
      case 'wechat':
        return 12;
      default:
        return 10;
    }
  }

  double get popupMenuRadius {
    switch (themeMode.value) {
      case 'wechat':
        return 12;
      default:
        return 5;
    }
  }

  double get pageHorizontalPadding {
    switch (themeMode.value) {
      case 'wechat':
        return 16;
      default:
        return 16;
    }
  }

  double get pageVerticalPadding {
    switch (themeMode.value) {
      case 'wechat':
        return 6;
      default:
        return 8;
    }
  }

  double get listItemHorizontalPadding {
    switch (themeMode.value) {
      case 'wechat':
        return 16;
      default:
        return 12;
    }
  }

  double get listItemVerticalPadding {
    switch (themeMode.value) {
      case 'wechat':
        return 12;
      default:
        return 10;
    }
  }

  double get sectionTitleFontSize {
    switch (themeMode.value) {
      case 'wechat':
        return 12;
      default:
        return 12;
    }
  }

  double get titleLargeFontSize {
    switch (themeMode.value) {
      case 'wechat':
        return 17;
      default:
        return 20;
    }
  }

  double get titleFontSize {
    switch (themeMode.value) {
      case 'wechat':
        return 16;
      default:
        return 16;
    }
  }

  double get bodyFontSize {
    switch (themeMode.value) {
      case 'wechat':
        return 14;
      default:
        return 14;
    }
  }

  double get secondaryFontSize {
    switch (themeMode.value) {
      case 'wechat':
        return 13;
      default:
        return 13;
    }
  }

  double get captionFontSize {
    switch (themeMode.value) {
      case 'wechat':
        return 12;
      default:
        return 12;
    }
  }

  double get tinyFontSize {
    switch (themeMode.value) {
      case 'wechat':
        return 10;
      default:
        return 10;
    }
  }

  Duration get motionDurationFast {
    switch (themeMode.value) {
      case 'wechat':
        return const Duration(milliseconds: 160);
      default:
        return const Duration(milliseconds: 180);
    }
  }

  Duration get motionDurationMedium {
    switch (themeMode.value) {
      case 'wechat':
        return const Duration(milliseconds: 220);
      default:
        return const Duration(milliseconds: 240);
    }
  }

  Duration get motionDurationPanel {
    switch (themeMode.value) {
      case 'wechat':
        return const Duration(milliseconds: 200);
      default:
        return const Duration(milliseconds: 220);
    }
  }

  Curve get motionCurveEnter {
    return Curves.easeOutCubic;
  }

  Curve get motionCurveExit {
    return Curves.easeInCubic;
  }

  Curve get motionCurveStandard {
    return Curves.easeOut;
  }

  Color get errorColor {
    return const Color(0xFFFF4C4C);
  }

  // 卡片圆角
  double get cardRadius {
    switch (themeMode.value) {
      case 'wechat':
        return 16;
      default:
        return 10;
    }
  }

  // 头像圆角（统一使用圆角矩形）
  double avatarRadiusFor(double size) {
    switch (themeMode.value) {
      case 'wechat':
        return (size * 0.25).clamp(6.0, 16.0);
      default:
        return size / 2;
    }
  }

  // 语音气泡最小宽度
  double get voiceBubbleMinWidth {
    return 80;
  }

  // 语音气泡最大宽度
  double get voiceBubbleMaxWidth {
    return 200;
  }

  // 语音气泡每秒增加宽度
  double get voiceBubbleWidthPerSecond {
    return 4;
  }
}
