import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:linyu_mobile/utils/getx_config/global_theme_config.dart';
import 'package:linyu_mobile/utils/media_local_cache_service.dart';
import 'package:linyu_mobile/utils/network_url_resolver.dart';

class CustomPortrait extends StatefulWidget {
  final double size;
  final String url;
  final double radius;
  final VoidCallback? onTap, onDoubleTap, onLongPress;
  final bool? isGreyColor;

  const CustomPortrait({
    super.key,
    this.size = 50,
    required this.url,
    this.radius = -1,
    this.onTap,
    this.isGreyColor = false,
    this.onDoubleTap,
    this.onLongPress,
  });

  @override
  State<CustomPortrait> createState() => _CustomPortraitState();
}

class _CustomPortraitState extends State<CustomPortrait> {
  final MediaLocalCacheService _cacheService = MediaLocalCacheService();
  late String _displayUrl;

  double get _resolvedRadius {
    if (widget.radius >= 0) return widget.radius;
    try {
      final theme = Get.find<GlobalThemeConfig>();
      return theme.avatarRadiusFor(widget.size);
    } catch (_) {
      return widget.size / 2;
    }
  }

  bool get _isNetworkUrl =>
      _displayUrl.startsWith('http://') || _displayUrl.startsWith('https://');

  Future<void> _resolveDisplayUrl() async {
    final rawUrl = await NetworkUrlResolver.normalizeUrl(widget.url.trim());
    if (rawUrl.isEmpty) {
      if (!mounted) return;
      setState(() => _displayUrl = '');
      return;
    }

    final cached = await _cacheService.getCachedLocalPathByUrl(rawUrl);
    if (!mounted) return;

    if (cached.isNotEmpty && cached != _displayUrl) {
      setState(() => _displayUrl = cached);
    }

    _cacheService
        .cacheFileByUrl(rawUrl, cacheKey: 'avatar_${rawUrl.hashCode}')
        .then((path) {
      if (!mounted || path.isEmpty || path == _displayUrl) return;
      setState(() => _displayUrl = path);
    });
  }

  @override
  void initState() {
    super.initState();
    _displayUrl = widget.url.trim();
    _resolveDisplayUrl();
  }

  @override
  void didUpdateWidget(covariant CustomPortrait oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url) {
      _displayUrl = widget.url.trim();
      _resolveDisplayUrl();
    }
  }

  Widget _buildImage() {
    if (_displayUrl.isEmpty) {
      return Container(
        width: widget.size,
        height: widget.size,
        color: Colors.grey[300],
        child: Image.asset('assets/images/default-portrait.jpeg'),
      );
    }

    if (_isNetworkUrl) {
      return CachedNetworkImage(
        imageUrl: _displayUrl,
        width: widget.size,
        height: widget.size,
        fit: BoxFit.cover,
        placeholder: (context, url) => Container(
          width: widget.size,
          height: widget.size,
          color: Colors.grey[300],
          child: const Center(
            child: CircularProgressIndicator(
              color: Color(0xffffffff),
              strokeWidth: 2,
            ),
          ),
        ),
        errorWidget: (context, url, error) => Container(
          width: widget.size,
          height: widget.size,
          color: Colors.grey[300],
          child: Image.asset('assets/images/default-portrait.jpeg'),
        ),
      );
    }

    return Image.file(
      File(_displayUrl),
      width: widget.size,
      height: widget.size,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => Container(
        width: widget.size,
        height: widget.size,
        color: Colors.grey[300],
        child: Image.asset('assets/images/default-portrait.jpeg'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      onDoubleTap: widget.onDoubleTap,
      onLongPress: widget.onLongPress,
      child: Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(_resolvedRadius),
            child: _buildImage(),
          ),
          Opacity(
            opacity: !(widget.isGreyColor ?? false) ? 0 : 0.5,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(_resolvedRadius),
              child: Container(
                width: widget.size,
                height: widget.size,
                color: Colors.grey,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
