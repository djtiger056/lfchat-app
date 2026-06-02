import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:linyu_mobile/components/custom_image/index.dart';
import 'package:linyu_mobile/pages/chat_frame/chat_content/upload_progress_indicator.dart';
import 'package:linyu_mobile/pages/chat_frame/logic.dart';
import 'package:linyu_mobile/utils/getx_config/global_theme_config.dart';
import 'package:linyu_mobile/utils/media_local_cache_service.dart';

class _ImageRenderData {
  final String displayUrl;
  final String viewerUrl;
  final double width;
  final double height;

  const _ImageRenderData({
    required this.displayUrl,
    required this.viewerUrl,
    required this.width,
    required this.height,
  });

  bool get hasImage => displayUrl.isNotEmpty;
}

class ImageMessage extends StatefulWidget {
  final _mediaCacheService = MediaLocalCacheService();
  final dynamic value;
  final bool isRight;

  ImageMessage({
    super.key,
    required this.value,
    required this.isRight,
  });

  @override
  State<ImageMessage> createState() => _ImageMessageState();
}

class _ImageMessageState extends State<ImageMessage> {
  Future<_ImageRenderData>? _imageFuture;
  bool _hasReportedVisualReady = false;

  String _resolveMsgId() {
    final msgId = widget._mediaCacheService.resolveMediaMsgId(widget.value);
    return msgId;
  }

  Future<Size> _resolveImageSize(String imageUrl) async {
    if (imageUrl.isEmpty) return const Size(1080, 1080);

    final bool isNetwork =
        imageUrl.startsWith('http://') || imageUrl.startsWith('https://');
    final ImageProvider provider =
        isNetwork ? NetworkImage(imageUrl) : FileImage(File(imageUrl));
    final completer = Completer<Size>();
    final stream = provider.resolve(const ImageConfiguration());
    late final ImageStreamListener listener;
    listener = ImageStreamListener(
      (ImageInfo info, bool synchronousCall) {
        if (!completer.isCompleted) {
          completer.complete(
            Size(
              info.image.width.toDouble(),
              info.image.height.toDouble(),
            ),
          );
        }
        stream.removeListener(listener);
      },
      onError: (_, __) {
        if (!completer.isCompleted) {
          completer.complete(const Size(1080, 1080));
        }
        stream.removeListener(listener);
      },
    );
    stream.addListener(listener);

    return completer.future.timeout(
      const Duration(seconds: 5),
      onTimeout: () {
        stream.removeListener(listener);
        return const Size(1080, 1080);
      },
    );
  }

  Future<_ImageRenderData> _onGetImg() async {
    try {
      final msgId = _resolveMsgId();
      if (msgId.isEmpty) {
        return const _ImageRenderData(
          displayUrl: '',
          viewerUrl: '',
          width: 0,
          height: 0,
        );
      }

      final mediaUrl =
          await widget._mediaCacheService.getMediaUrlByMsgId(msgId);
      if (mediaUrl.isEmpty) {
        return const _ImageRenderData(
          displayUrl: '',
          viewerUrl: '',
          width: 0,
          height: 0,
        );
      }

      final localPath = await widget._mediaCacheService
          .cacheMediaFileByMsgId(msgId, mediaUrl: mediaUrl);
      final displayUrl = localPath.isNotEmpty ? localPath : mediaUrl;
      final size = await _resolveImageSize(displayUrl);

      return _ImageRenderData(
        displayUrl: displayUrl,
        viewerUrl: mediaUrl,
        width: size.width,
        height: size.height,
      );
    } catch (e) {
      if (kDebugMode) print('获取图片时出错: $e');
    }

    return const _ImageRenderData(
      displayUrl: '',
      viewerUrl: '',
      width: 0,
      height: 0,
    );
  }

  Size _calcBubbleSize(BuildContext context, _ImageRenderData data) {
    final screenWidth = MediaQuery.of(context).size.width;
    final maxWidth = screenWidth * 0.42;
    final maxHeight = screenWidth * 0.62;
    final minWidth = screenWidth * 0.2;
    final minHeight = screenWidth * 0.2;

    double width = data.width <= 0 ? maxWidth : data.width;
    double height = data.height <= 0 ? maxWidth : data.height;

    final shrinkScale = math.min(maxWidth / width, maxHeight / height);
    if (shrinkScale < 1) {
      width *= shrinkScale;
      height *= shrinkScale;
    }

    final growScale = math.max(minWidth / width, minHeight / height);
    if (growScale > 1) {
      width *= growScale;
      height *= growScale;
    }

    final finalScale = math.min(maxWidth / width, maxHeight / height);
    if (finalScale < 1) {
      width *= finalScale;
      height *= finalScale;
    }

    return Size(width, height);
  }

  void _resetFuture() {
    _hasReportedVisualReady = false;
    _imageFuture = _onGetImg();
  }

  void _reportVisualReadyOnce() {
    if (_hasReportedVisualReady) return;
    _hasReportedVisualReady = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !Get.isRegistered<ChatFrameLogic>()) return;
      Get.find<ChatFrameLogic>().onMessageVisualReady();
    });
  }

  @override
  void initState() {
    super.initState();
    _resetFuture();
  }

  @override
  void didUpdateWidget(covariant ImageMessage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) {
      _resetFuture();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = GetInstance().find<GlobalThemeConfig>();
    final radius = Radius.circular(theme.chatBubbleRadius);
    final bubbleRadius = widget.isRight
        ? BorderRadius.only(
            topLeft: radius,
            bottomLeft: radius,
            bottomRight: radius,
          )
        : BorderRadius.only(
            bottomLeft: radius,
            bottomRight: radius,
            topRight: radius,
          );

    const placeholderSize = 120.0;

    return FutureBuilder<_ImageRenderData>(
      future: _imageFuture,
      builder: (context, snapshot) {
        final data = snapshot.data;
        if (data != null && data.hasImage) {
          _reportVisualReadyOnce();
          final bubbleSize = _calcBubbleSize(context, data);
          return _buildWithUploadOverlay(
            msgId: _resolveMsgId(),
            isRight: widget.isRight,
            child: Container(
              height: bubbleSize.height,
              width: bubbleSize.width,
              decoration: BoxDecoration(
                color: Colors.black,
                borderRadius: bubbleRadius,
              ),
              child: ClipRRect(
                borderRadius: bubbleRadius,
                child: CustomImage(
                  url: data.displayUrl,
                  viewerUrl: data.viewerUrl,
                ),
              ),
            ),
          );
        }

        // 加载中占位 - 使用玻璃效果
        return ClipRRect(
          borderRadius: bubbleRadius,
          child: BackdropFilter(
            filter: ImageFilter.blur(
              sigmaX: widget.isRight ? 15.0 : 12.0,
              sigmaY: widget.isRight ? 15.0 : 12.0,
            ),
            child: Container(
              width: placeholderSize,
              height: placeholderSize,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: widget.isRight
                    ? Color.lerp(theme.chatBubbleSent, Colors.white, 0.15)
                    : (theme.isDarkMode.value
                        ? Colors.white.withOpacity(0.12)
                        : Colors.white.withOpacity(0.75)),
                borderRadius: bubbleRadius,
              ),
              child: SizedBox(
                width: 26,
                height: 26,
                child: CircularProgressIndicator(
                  color: theme.isWechat
                      ? const Color(0xFF888888)
                      : const Color(0xffffffff),
                  strokeWidth: 2,
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  /// 构建带上传进度覆盖层的图片消息
  /// Req 8.6: 环形进度指示器，实时百分比，更新间隔 ≤500ms
  /// Req 8.7: 上传失败状态图标 + 重试入口
  Widget _buildWithUploadOverlay({
    required String msgId,
    required bool isRight,
    required Widget child,
  }) {
    if (msgId.isEmpty || !isRight) return child;

    // 尝试获取 ChatFrameLogic 来读取上传状态
    try {
      final logic = Get.find<ChatFrameLogic>();
      final statusStr = logic.getUploadStatus(msgId);
      if (statusStr == 'success') return child;

      final progress = logic.getUploadProgress(msgId);
      final status =
          statusStr == 'failed' ? UploadStatus.failed : UploadStatus.uploading;

      return Stack(
        children: [
          child,
          UploadProgressOverlay(
            progress: progress,
            status: status,
            isRight: isRight,
            onRetry: status == UploadStatus.failed
                ? () => logic.retryUpload(msgId)
                : null,
          ),
        ],
      );
    } catch (_) {
      // ChatFrameLogic 不可用时直接返回子组件
      return child;
    }
  }
}
