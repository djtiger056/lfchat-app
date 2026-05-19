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

  /// 在线状态指示器
  ///
  /// - `true`: 在线（绿色 #4CAF50）
  /// - `false`: 离线（灰色）
  /// - `null`: 不显示指示器
  final bool? isOnline;

  const CustomPortrait({
    super.key,
    this.size = 50,
    required this.url,
    this.radius = -1,
    this.onTap,
    this.isGreyColor = false,
    this.onDoubleTap,
    this.onLongPress,
    this.isOnline,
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
        clipBehavior: Clip.none,
        children: [
          // 液态玻璃边框效果
          _buildGlassBorderAvatar(),
          // 灰色遮罩层（用于已删除/禁用状态）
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
          // 在线状态指示器
          if (widget.isOnline != null) _buildOnlineIndicator(),
        ],
      ),
    );
  }

  /// 构建带液态玻璃边框效果的头像
  ///
  /// 头像边框应用液态玻璃效果：薄的半透明边框 + 轻微模糊（Req 12.3）
  Widget _buildGlassBorderAvatar() {
    final borderWidth = 1.5;
    final totalSize = widget.size;

    return Container(
      width: totalSize,
      height: totalSize,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(_resolvedRadius),
        border: Border.all(
          color: Colors.white.withOpacity(0.4),
          width: borderWidth,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.white.withOpacity(0.15),
            blurRadius: 4,
            spreadRadius: 0.5,
          ),
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 2,
            spreadRadius: 0,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(
          (_resolvedRadius - borderWidth).clamp(0, double.infinity),
        ),
        child: _buildImage(),
      ),
    );
  }

  /// 构建在线状态指示器
  ///
  /// 圆形指示器，尺寸为头像尺寸的 20%-25%，定位于头像右下角。
  /// 在线状态显示绿色（#4CAF50），离线状态显示灰色。（Req 12.3）
  Widget _buildOnlineIndicator() {
    // 指示器尺寸为头像尺寸的 22%（在 20%-25% 范围内）
    final indicatorSize = widget.size * 0.22;
    // 白色边框宽度，使指示器与头像有清晰分隔
    final borderWidth = indicatorSize * 0.2;

    final indicatorColor = widget.isOnline == true
        ? const Color(0xFF4CAF50) // 在线绿色
        : Colors.grey;            // 离线灰色

    return Positioned(
      right: 0,
      bottom: 0,
      child: Container(
        width: indicatorSize,
        height: indicatorSize,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: indicatorColor,
          border: Border.all(
            color: Colors.white,
            width: borderWidth,
          ),
          boxShadow: [
            BoxShadow(
              color: indicatorColor.withOpacity(0.3),
              blurRadius: 3,
              spreadRadius: 0.5,
            ),
          ],
        ),
      ),
    );
  }
}
