import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:linyu_mobile/utils/getx_config/global_theme_config.dart';
import 'package:linyu_mobile/design_system/tokens/colors.dart';
import 'package:linyu_mobile/design_system/glass/glass_parameters.dart';

void main() {
  late GlobalThemeConfig config;

  setUp(() {
    Get.reset();
    SharedPreferences.setMockInitialValues({});
    config = GlobalThemeConfig();
    Get.put<GlobalThemeConfig>(config, permanent: true);
  });

  tearDown(() {
    Get.reset();
  });

  group('isDarkMode field', () {
    test('defaults to false', () {
      expect(config.isDarkMode.value, isFalse);
    });

    test('is reactive (RxBool)', () {
      expect(config.isDarkMode, isA<RxBool>());
    });
  });

  group('toggleDarkMode()', () {
    test('toggles isDarkMode from false to true', () async {
      expect(config.isDarkMode.value, isFalse);
      await config.toggleDarkMode();
      expect(config.isDarkMode.value, isTrue);
    });

    test('toggles isDarkMode from true to false', () async {
      config.isDarkMode.value = true;
      await config.toggleDarkMode();
      expect(config.isDarkMode.value, isFalse);
    });

    test('toggles back and forth correctly', () async {
      expect(config.isDarkMode.value, isFalse);
      await config.toggleDarkMode();
      expect(config.isDarkMode.value, isTrue);
      await config.toggleDarkMode();
      expect(config.isDarkMode.value, isFalse);
    });
  });

  group('colors getter', () {
    test('returns lightBlue when not dark mode and themeMode is wechat', () {
      config.isDarkMode.value = false;
      config.themeMode.value = 'wechat';
      expect(config.colors, equals(LinyuColors.lightBlue));
    });

    test('returns lightBlue when not dark mode and themeMode is blue', () {
      config.isDarkMode.value = false;
      config.themeMode.value = 'blue';
      expect(config.colors, equals(LinyuColors.lightBlue));
    });

    test('returns lightPink when not dark mode and themeMode is pink', () {
      config.isDarkMode.value = false;
      config.themeMode.value = 'pink';
      expect(config.colors, equals(LinyuColors.lightPink));
    });

    test('returns darkBlue when dark mode and themeMode is wechat', () {
      config.isDarkMode.value = true;
      config.themeMode.value = 'wechat';
      expect(config.colors, equals(LinyuColors.darkBlue));
    });

    test('returns darkBlue when dark mode and themeMode is blue', () {
      config.isDarkMode.value = true;
      config.themeMode.value = 'blue';
      expect(config.colors, equals(LinyuColors.darkBlue));
    });

    test('returns darkPink when dark mode and themeMode is pink', () {
      config.isDarkMode.value = true;
      config.themeMode.value = 'pink';
      expect(config.colors, equals(LinyuColors.darkPink));
    });
  });

  group('glassConfig getter', () {
    test('returns base GlassConfig when not dark mode', () {
      config.isDarkMode.value = false;
      final glass = config.glassConfig;
      expect(glass, equals(const GlassConfig()));
      expect(glass.blurSigma, 10.0);
      expect(glass.backgroundOpacity, 0.2);
      expect(glass.borderWidth, 1.0);
      expect(glass.refractionIntensity, 0.3);
    });

    test('returns adapted GlassConfig when dark mode', () {
      config.isDarkMode.value = true;
      final glass = config.glassConfig;
      // adaptForDarkMode: opacity * 0.7, blur * 1.2
      expect(glass.backgroundOpacity, closeTo(0.2 * 0.7, 0.001));
      expect(glass.blurSigma, closeTo(10.0 * 1.2, 0.001));
      expect(glass.borderWidth, 1.0); // unchanged
      expect(glass.refractionIntensity, 0.3); // unchanged
    });

    test('dark mode glass config is valid', () {
      config.isDarkMode.value = true;
      expect(config.glassConfig.isValid, isTrue);
    });

    test('light mode glass config is valid', () {
      config.isDarkMode.value = false;
      expect(config.glassConfig.isValid, isTrue);
    });
  });

  group('colors getter reacts to toggleDarkMode', () {
    test('colors change after toggleDarkMode', () async {
      config.themeMode.value = 'blue';
      expect(config.colors, equals(LinyuColors.lightBlue));

      await config.toggleDarkMode();
      expect(config.colors, equals(LinyuColors.darkBlue));
    });

    test('colors change after themeMode change', () {
      config.isDarkMode.value = true;
      config.themeMode.value = 'blue';
      expect(config.colors, equals(LinyuColors.darkBlue));

      config.themeMode.value = 'pink';
      expect(config.colors, equals(LinyuColors.darkPink));
    });
  });
}
