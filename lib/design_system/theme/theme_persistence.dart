import 'package:shared_preferences/shared_preferences.dart';

/// 持久化到 SharedPreferences 的主题偏好数据模型
///
/// 包含主题模式（themeMode）和深色模式开关（isDarkMode）。
/// 支持序列化到 SharedPreferences 和反序列化读取。
class ThemePreference {
  /// 支持的主题模式列表
  static const List<String> supportedThemeModes = ['blue', 'pink', 'wechat'];

  /// 主题模式: 'blue' | 'pink' | 'wechat'
  final String themeMode;

  /// 是否为深色模式
  final bool isDarkMode;

  const ThemePreference({
    required this.themeMode,
    required this.isDarkMode,
  });

  /// 默认偏好（首次启动或数据丢失时使用）
  /// 亮色模式 + wechat 主色调
  static const defaultPreference = ThemePreference(
    themeMode: 'wechat',
    isDarkMode: false,
  );

  /// 序列化到 SharedPreferences
  ///
  /// 返回 true 表示两个字段都写入成功。
  /// 如果写入失败，调用方应保持内存状态不变。
  Future<bool> persist(SharedPreferences prefs) async {
    final r1 = await prefs.setString('themeMode', themeMode);
    final r2 = await prefs.setBool('isDarkMode', isDarkMode);
    return r1 && r2;
  }

  /// 从 SharedPreferences 反序列化
  ///
  /// 如果读取到的 themeMode 不在支持列表中，回退到默认值 'wechat'。
  /// 如果 SharedPreferences 中无已保存的值，使用默认偏好。
  static ThemePreference load(SharedPreferences prefs) {
    final savedMode = prefs.getString('themeMode');
    final validMode =
        (savedMode != null && supportedThemeModes.contains(savedMode))
            ? savedMode
            : defaultPreference.themeMode;
    final savedDarkMode = prefs.getBool('isDarkMode');
    return ThemePreference(
      themeMode: validMode,
      isDarkMode: savedDarkMode ?? defaultPreference.isDarkMode,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ThemePreference &&
          other.themeMode == themeMode &&
          other.isDarkMode == isDarkMode;

  @override
  int get hashCode => Object.hash(themeMode, isDarkMode);

  @override
  String toString() =>
      'ThemePreference(themeMode: $themeMode, isDarkMode: $isDarkMode)';
}
