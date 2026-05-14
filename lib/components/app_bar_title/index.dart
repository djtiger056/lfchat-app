import 'package:flutter/cupertino.dart';
import 'package:linyu_mobile/utils/getx_config/config.dart';

class AppBarTitle extends StatelessThemeWidget {
  final String title;

  const AppBarTitle(this.title, {super.key});

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: TextStyle(
        fontSize: theme.titleLargeFontSize,
        fontWeight: theme.isWechat ? FontWeight.w500 : FontWeight.w400,
      ),
    );
  }
}
