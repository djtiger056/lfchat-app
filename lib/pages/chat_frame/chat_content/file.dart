import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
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
    final radius = Radius.circular(theme.chatBubbleRadius);
    return SizedBox(
      height: 85,
      child: FutureBuilder<Map<String, String>>(
        future: _fileFuture,
        builder: (context, snapshot) => snapshot.hasData
            ? GestureDetector(
                onTap: () async =>
                    await Get.toNamed('file_details', arguments: {
                  'fileUrl': snapshot.data?['fileUrl'] ?? '',
                  'fileName': content['name'],
                  'fileType': content['type'],
                  'fileSize': content['size'],
                  'localFilePath': snapshot.data?['localPath'] ?? '',
                  'msgId': snapshot.data?['msgId'] ?? '',
                }),
                child: Container(
                  height: 85,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: widget.isRight
                        ? theme.chatBubbleSent
                        : theme.chatBubbleReceived,
                    borderRadius: widget.isRight
                        ? BorderRadius.only(
                            topLeft: radius,
                            bottomLeft: radius,
                            bottomRight: radius,
                          )
                        : BorderRadius.only(
                            bottomLeft: radius,
                            bottomRight: radius,
                            topRight: radius,
                          ),
                  ),
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.of(Get.context!).size.width * 0.6,
                  ),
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
                                  color:
                                      widget.isRight
                                          ? theme.chatBubbleSentTextColor
                                          : null,
                                  overflow: TextOverflow.ellipsis),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              StringUtil.formatSize(content['size']),
                              style: TextStyle(
                                  color:
                                      widget.isRight
                                          ? theme.chatBubbleSentTextColor
                                          : null,
                                  fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Stack(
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
                                  color: widget.isRight
                                      ? theme.chatBubbleSent
                                      : Colors.white,
                                  fontWeight: FontWeight.w700),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              )
            : Container(
                width: MediaQuery.of(Get.context!).size.width * 0.6,
                color: widget.isRight
                    ? theme.chatBubbleSent
                    : theme.chatBubbleReceived,
                height: 85,
                alignment: Alignment.center,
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
    );
  }
}
