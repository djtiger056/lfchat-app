import 'package:flutter/material.dart';
import 'package:linyu_mobile/components/custom_portrait/index.dart';

class CustomUpdatePortrait extends StatelessWidget {
  final String url;
  final double size;
  final double radius;
  final GestureTapCallback onTap;
  final bool isEdit;

  const CustomUpdatePortrait(
      {super.key,
      required this.url,
      this.size = 70,
      this.radius = 35,
      required this.onTap,
      this.isEdit = true});

  double get _wechatCornerRadius {
    final double adaptiveRadius = size * 0.18;
    return adaptiveRadius.clamp(4.0, 10.0).toDouble();
  }

  double get _resolvedRadius {
    if (radius <= 0) return _wechatCornerRadius;
    return radius.clamp(4.0, _wechatCornerRadius).toDouble();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        CustomPortrait(
          onTap: onTap,
          url: url,
          size: size,
          radius: _resolvedRadius,
        ),
        if (isEdit)
          GestureDetector(
            onTap: onTap,
            child: Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.3),
                borderRadius: BorderRadius.circular(_resolvedRadius),
              ),
              alignment: Alignment.center,
              child: const Icon(
                Icons.camera_alt,
                color: Colors.white,
                size: 20,
              ),
            ),
          ),
      ],
    );
  }
}
