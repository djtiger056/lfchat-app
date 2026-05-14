import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:linyu_mobile/utils/media_local_cache_service.dart';
import 'package:linyu_mobile/utils/network_url_resolver.dart';

class CustomImage extends StatefulWidget {
  final String url;
  final String? viewerUrl;

  const CustomImage({
    super.key,
    required this.url,
    this.viewerUrl,
  });

  @override
  State<CustomImage> createState() => _CustomImageState();
}

class _CustomImageState extends State<CustomImage> {
  final MediaLocalCacheService _cacheService = MediaLocalCacheService();
  late String _displayUrl;
  late String _viewerUrl;

  bool get _isNetworkUrl =>
      _displayUrl.startsWith('http://') || _displayUrl.startsWith('https://');

  Future<void> _resolveUrls() async {
    final resolvedUrl = await NetworkUrlResolver.normalizeUrl(widget.url.trim());
    final resolvedViewerUrl = await NetworkUrlResolver.normalizeUrl(
      (widget.viewerUrl ?? widget.url).trim(),
    );

    if (resolvedUrl.isEmpty) {
      if (!mounted) return;
      setState(() {
        _displayUrl = '';
        _viewerUrl = resolvedViewerUrl;
      });
      return;
    }

    final cached = await _cacheService.getCachedLocalPathByUrl(resolvedUrl);
    if (!mounted) return;

    setState(() {
      _viewerUrl = resolvedViewerUrl;
      if (cached.isNotEmpty) {
        _displayUrl = cached;
      } else {
        _displayUrl = resolvedUrl;
      }
    });

    _cacheService
        .cacheFileByUrl(resolvedUrl, cacheKey: 'image_${resolvedUrl.hashCode}')
        .then((path) {
      if (!mounted || path.isEmpty || path == _displayUrl) return;
      setState(() => _displayUrl = path);
    });
  }

  void onOpenImage() {
    Get.toNamed('/image_viewer_update', arguments: {
      'imageUrl': _viewerUrl,
      'isUpdate': false,
    });
  }

  @override
  void initState() {
    super.initState();
    _displayUrl = widget.url.trim();
    _viewerUrl = (widget.viewerUrl ?? widget.url).trim();
    _resolveUrls();
  }

  @override
  void didUpdateWidget(covariant CustomImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url || oldWidget.viewerUrl != widget.viewerUrl) {
      _displayUrl = widget.url.trim();
      _viewerUrl = (widget.viewerUrl ?? widget.url).trim();
      _resolveUrls();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_displayUrl.isEmpty) {
      return Image.asset('assets/images/empty-bg.png', fit: BoxFit.cover);
    }

    return GestureDetector(
      onTap: onOpenImage,
      child: ClipRRect(
        borderRadius: const BorderRadius.all(Radius.circular(5)),
        child: _isNetworkUrl
            ? CachedNetworkImage(
                width: double.infinity,
                imageUrl: _displayUrl,
                fit: BoxFit.cover,
                placeholder: (context, imageUrl) => Container(
                  color: Colors.grey[300],
                  child: const Center(
                    child: CircularProgressIndicator(
                      color: Color(0xffffffff),
                      strokeWidth: 2,
                    ),
                  ),
                ),
                errorWidget: (context, imageUrl, error) =>
                    Image.asset('assets/images/empty-bg.png', fit: BoxFit.cover),
              )
            : Image.file(
                File(_displayUrl),
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) =>
                    Image.asset('assets/images/empty-bg.png', fit: BoxFit.cover),
              ),
      ),
    );
  }
}
