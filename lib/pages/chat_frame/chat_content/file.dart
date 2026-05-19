import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:linyu_mobile/pages/chat_frame/chat_content/chat_bubble_wrapper.dart';
import 'package:linyu_mobile/pages/chat_frame/chat_content/upload_progress_indicator.dart';
import 'package:linyu_mobile/pages/chat_frame/logic.dart';
import 'package:linyu_mobile/utils/string.dart';
import 'package:linyu_mobile/utils/getx_config/global_theme_config.dart';
import 'package:linyu_mobile/utils/media_local_cache_service.dart';

class FileMessage extends StatefulWidget {
  final _mediaCacheService = MediaLocalCacheService();
  final dynamic value;
  final bool isRight;

  FileMessage({
    super.key,
    required this.value,
    required this.isRight,
  });

  @override
  State<FileMessage> createState() => _FileMessageState();
}

class _FileMessageState extends State<FileMessage> {
  Future<Map<String, String>>? _fileFuture;

  String _resolveMsgId() {
    return widget._mediaCacheService.resolveMediaMsgId(widget.value);
  }

  Future<Map<String, String>> onGetFile() async {
    try {
      final msgId = _resolveMsgId();
      if (msgId.isEmpty) {
        return {'fileUrl': '', 'localPath': '', 'msgId': ''};
      }
      final mediaUrl = await widget._mediaCacheService.getMediaUrlByMsgId(msgId);
      final localPath = await widget._mediaCacheService.getCachedLocalPath(msgId);
      return {
        'fileUrl': mediaUrl,
        'localPath': localPath,
        'msgId': msgId,
      };
    } catch (e) {
      // 处理错误，您可以记录日志或执行其他操作
      if (kDebugMode) print('获取图片时出错: $e');
    }
    return {'fileUrl': '', 'localPath': '', 'msgId': ''};
  }

  void _resetFuture() {
    _fileFuture = onGetFile();
  }

  @override
  void initState() {
    super.initState();
    _resetFuture();
  }

  @override
  void didUpdateWidget(covariant FileMessage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) {
      _resetFuture();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = GetInstance().find<GlobalThemeConfig>();
    dynamic content = jsonDecode(widget.value['msgContent']['content']);
    final String msgId = _resolveMsgId();

    return SizedBox(
      height: 85,
      child: FutureBuilder<Map<String, String>>(
        future: _fileFuture,
        builder: (context, snapshot) => snapshot.hasData
            ? _buildFileContent(theme, content, snapshot.data!, msgId)
              : ChatBubbleWrapper(
                isRight: widget.isRight,
                width: MediaQuery.sizeOf(context).width * 0.6,
                height: 85,
                child: Center(
                  child: SizedBox(
                    height: 26,
                    width: 26,
                    child: CircularProgressIndicator(
                      color: theme.isWechat
                          ? const Color(0xFF888888)
                          : const Color(0xffffffff),
                      strokeWidth: 2,
                    ),
                  ),
                ),
              ),
      ),
    );
  }

  /// 构建文件内容，带上传进度覆盖层
  Widget _buildFileContent(
    GlobalThemeConfig theme,
    dynamic content,
    Map<String, String> fileData,
    String msgId,
  ) {
    final fileWidget = GestureDetector(
      onTap: () async => await Get.toNamed('file_details', arguments: {
        'fileUrl': fileData['fileUrl'] ?? '',
        'fileName': content['name'],
        'fileType': content['type'],
        'fileSize': content['size'],
        'localFilePath': fileData['localPath'] ?? '',
        'msgId': fileData['msgId'] ?? '',
      }),
      child: ChatBubbleWrapper(
        isRight: widget.isRight,
        height: 85,
        padding: const EdgeInsets.all(10),
        maxWidth: MediaQuery.sizeOf(context).width * 0.6,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    maxLines: 2,
                    content['name'],
                    style: TextStyle(
                        color: widget.isRight
                            ? theme.chatBubbleSentTextColor
                            : null,
                        overflow: TextOverflow.ellipsis),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    StringUtil.formatSize(content['size']),
                    style: TextStyle(
                        color: widget.isRight
                            ? theme.chatBubbleSentTextColor
                            : null,
                        fontSize: 12),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            _buildFileIcon(theme, content),
          ],
        ),
      ),
    );

    // 添加上传进度覆盖层 (Req 8.6, 8.7)
    if (msgId.isEmpty || !widget.isRight) return fileWidget;

    try {
      final logic = Get.find<ChatFrameLogic>();
      final statusStr = logic.getUploadStatus(msgId);
      if (statusStr == 'success') return fileWidget;

      final progress = logic.getUploadProgress(msgId);
      final status = statusStr == 'failed'
          ? UploadStatus.failed
          : UploadStatus.uploading;

      return Stack(
        children: [
          fileWidget,
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(
                  status == UploadStatus.failed ? 0.5 : 0.35,
                ),
                borderRadius: BorderRadius.circular(
                    theme.chatBubbleRadius),
              ),
              alignment: Alignment.center,
              child: UploadProgressIndicator(
                progress: progress,
                status: status,
                onRetry: status == UploadStatus.failed
                    ? () => logic.retryUpload(msgId)
                    : null,
                size: 48,
                isRight: true,
              ),
            ),
          ),
        ],
      );
    } catch (_) {
      return fileWidget;
    }
  }

  /// 构建文件图标
  Widget _buildFileIcon(GlobalThemeConfig theme, dynamic content) {
    return Stack(
      alignment: Alignment.center,
      children: [
        Image.asset(
          widget.isRight
              ? 'assets/images/file-white.png'
              : 'assets/images/file-${theme.assetThemeMode}.png',
          width: 50,
        ),
        Transform.translate(
          offset: const Offset(-2, 2),
          child: Text(
            content['type'].toUpperCase(),
            style: TextStyle(
                color: widget.isRight ? theme.chatBubbleSent : Colors.white,
                fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}
