import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:linyu_mobile/api/msg_api.dart';
import 'package:linyu_mobile/utils/network_url_resolver.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MediaLocalCacheService {
  final MsgApi _msgApi = MsgApi();
  final Dio _dio = Dio();

  static final MediaLocalCacheService _instance =
      MediaLocalCacheService._internal();

  factory MediaLocalCacheService() => _instance;

  MediaLocalCacheService._internal();

  final Map<String, dynamic> _cacheIndex = {};
  bool _initialized = false;
  String _currentUserCacheKey = 'guest';

  String get _storageKey => 'media_local_cache_v1_$_currentUserCacheKey';

  Future<void> _ensureInitialized() async {
    final prefs = await SharedPreferences.getInstance();
    final userKey =
        (prefs.getString('userId') ?? prefs.getString('account') ?? 'guest')
            .trim();
    final resolvedKey = userKey.isEmpty ? 'guest' : userKey;

    if (_initialized && _currentUserCacheKey == resolvedKey) return;

    _currentUserCacheKey = resolvedKey;
    _cacheIndex.clear();

    final raw = prefs.getString(_storageKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          _cacheIndex.addAll(decoded);
        }
      } catch (_) {}
    }

    _initialized = true;
  }

  Future<void> _persistIndex() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_storageKey, jsonEncode(_cacheIndex));
    } catch (e) {
      if (kDebugMode) print('缓存索引持久化失败: $e');
    }
  }

  Future<Directory> _mediaDirectory() async {
    final directory = await getApplicationDocumentsDirectory();
    final mediaDirectory =
        Directory('${directory.path}/media_cache/$_currentUserCacheKey');
    if (!mediaDirectory.existsSync()) {
      mediaDirectory.createSync(recursive: true);
    }
    return mediaDirectory;
  }

  String _sanitizeFileName(String msgId) {
    if (msgId.isEmpty) return 'unknown_media';
    return msgId.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
  }

  String _extractExtension(String mediaUrl) {
    final noQuery = mediaUrl.split('?').first.split('#').first;
    final dotIndex = noQuery.lastIndexOf('.');
    if (dotIndex < 0 || dotIndex >= noQuery.length - 1) return '.bin';
    final extension = noQuery.substring(dotIndex).toLowerCase();
    if (extension.length > 8 || extension.contains('/')) return '.bin';
    return extension;
  }

  String _entryString(dynamic entry, String key) {
    if (entry is! Map) return '';
    final value = entry[key];
    if (value == null) return '';
    return value.toString();
  }

  bool _isHttpUrl(String url) {
    return url.startsWith('http://') || url.startsWith('https://');
  }

  /// 检测是否是旧版 bug 导致的错误缓存 URL。
  /// 旧版代码替换 host 后保留了预签名参数，导致签名校验失败返回 403。
  /// 判断方法：路径以 /file/ 开头，且 URL 包含 X-Amz-Signature 签名参数。
  Future<bool> _isStaleCachedUrl(String url) async {
    if (url.isEmpty) return false;
    // 如果 URL 还带着 MinIO 预签名参数，说明是旧缓存
    if (url.contains('/file/') && url.contains('X-Amz-Signature')) return true;
    return false;
  }

  String _urlEntryKey(String url) => 'url::${url.trim()}';

  String _stableHash(String value) {
    int hash = 0;
    for (final unit in value.codeUnits) {
      hash = ((hash * 31) + unit) & 0x7fffffff;
    }
    return hash.toRadixString(16);
  }

  String _buildUrlCacheName(String url, {String? cacheKey}) {
    final key = (cacheKey != null && cacheKey.trim().isNotEmpty)
        ? cacheKey.trim()
        : 'url_${_stableHash(url)}';
    return '${_sanitizeFileName(key)}${_extractExtension(url)}';
  }

  String resolveMediaMsgId(dynamic msg) {
    if (msg is! Map) return '';
    final forwardId = msg['fromForwardMsgId'];
    if (forwardId != null && forwardId.toString().isNotEmpty) {
      return forwardId.toString();
    }
    final msgId = msg['id'];
    if (msgId == null) return '';
    return msgId.toString();
  }

  Future<String> getMediaUrlByMsgId(String msgId) async {
    if (msgId.isEmpty) return '';
    await _ensureInitialized();

    final cachedUrl = _entryString(_cacheIndex[msgId], 'url');
    // 如果缓存 URL 存在且不是旧版错误重写的地址，直接使用
    if (cachedUrl.isNotEmpty && !await _isStaleCachedUrl(cachedUrl)) {
      return cachedUrl;
    }
    if (cachedUrl.isNotEmpty) {
      if (kDebugMode) print('[MediaCache] stale cached url, re-fetching: $cachedUrl');
    }

    try {
      final res = await _msgApi.getMedia(msgId);
      if (kDebugMode) print('[MediaCache] getMedia raw data: ${res['data']}');
      if (res['code'] == 0 && res['data'] is String) {
        final mediaUrl =
            await NetworkUrlResolver.normalizeUrl((res['data'] as String).trim());
        if (kDebugMode) print('[MediaCache] normalized mediaUrl: $mediaUrl');
        if (mediaUrl.isEmpty) return '';
        _cacheIndex[msgId] = {
          ...(_cacheIndex[msgId] is Map<String, dynamic>
              ? _cacheIndex[msgId] as Map<String, dynamic>
              : <String, dynamic>{}),
          'url': mediaUrl,
          'updatedAt': DateTime.now().millisecondsSinceEpoch,
        };
        await _persistIndex();
        return mediaUrl;
      }
    } catch (e) {
      if (kDebugMode) print('获取媒体地址失败: $e');
    }
    return '';
  }

  Future<String> getCachedLocalPath(String msgId) async {
    if (msgId.isEmpty) return '';
    await _ensureInitialized();

    final fileName = _entryString(_cacheIndex[msgId], 'fileName');
    if (fileName.isEmpty) return '';

    final mediaDirectory = await _mediaDirectory();
    final file = File('${mediaDirectory.path}/$fileName');
    if (file.existsSync() && file.lengthSync() > 0) {
      return file.path;
    }

    if (_cacheIndex[msgId] is Map<String, dynamic>) {
      final entry = _cacheIndex[msgId] as Map<String, dynamic>;
      entry.remove('fileName');
      _cacheIndex[msgId] = entry;
      await _persistIndex();
    }
    return '';
  }

  Future<String> cacheMediaFileByMsgId(
    String msgId, {
    String? mediaUrl,
    bool forceDownload = false,
  }) async {
    if (msgId.isEmpty) return '';
    await _ensureInitialized();

    final cachedLocalPath = await getCachedLocalPath(msgId);
    if (cachedLocalPath.isNotEmpty && !forceDownload) return cachedLocalPath;

    final String urlToResolve = (mediaUrl != null && mediaUrl.isNotEmpty)
        ? mediaUrl
        : await getMediaUrlByMsgId(msgId);
    final resolvedUrl = await NetworkUrlResolver.normalizeUrl(urlToResolve);
    if (resolvedUrl.isEmpty) return '';

    try {
      final extension = _extractExtension(resolvedUrl);
      final fileName = '${_sanitizeFileName(msgId)}$extension';
      final mediaDirectory = await _mediaDirectory();
      final filePath = '${mediaDirectory.path}/$fileName';
      final targetFile = File(filePath);

      if (targetFile.existsSync() && forceDownload) {
        await targetFile.delete();
      }

      if (!targetFile.existsSync()) {
        if (kDebugMode) print('[MediaCache] downloading: $resolvedUrl');
        await _dio.download(resolvedUrl, filePath);
      }

      if (targetFile.existsSync() && targetFile.lengthSync() > 0) {
        _cacheIndex[msgId] = {
          ...(_cacheIndex[msgId] is Map<String, dynamic>
              ? _cacheIndex[msgId] as Map<String, dynamic>
              : <String, dynamic>{}),
          'url': resolvedUrl,
          'fileName': fileName,
          'updatedAt': DateTime.now().millisecondsSinceEpoch,
        };
        await _persistIndex();
        return targetFile.path;
      }
    } catch (e) {
      if (kDebugMode) print('缓存媒体文件失败: $e');
    }

    return '';
  }

  Future<String> getCachedLocalPathByUrl(String mediaUrl) async {
    final normalizedUrl = await NetworkUrlResolver.normalizeUrl(mediaUrl.trim());
    if (normalizedUrl.isEmpty || !_isHttpUrl(normalizedUrl)) return '';
    await _ensureInitialized();

    final entryKey = _urlEntryKey(normalizedUrl);
    final fileName = _entryString(_cacheIndex[entryKey], 'fileName');
    if (fileName.isEmpty) return '';

    final mediaDirectory = await _mediaDirectory();
    final file = File('${mediaDirectory.path}/$fileName');
    if (file.existsSync() && file.lengthSync() > 0) {
      return file.path;
    }

    if (_cacheIndex[entryKey] is Map<String, dynamic>) {
      final entry = _cacheIndex[entryKey] as Map<String, dynamic>;
      entry.remove('fileName');
      _cacheIndex[entryKey] = entry;
      await _persistIndex();
    }
    return '';
  }

  Future<String> cacheFileByUrl(
    String mediaUrl, {
    String? cacheKey,
    bool forceDownload = false,
  }) async {
    final normalizedUrl = await NetworkUrlResolver.normalizeUrl(mediaUrl.trim());
    if (normalizedUrl.isEmpty) return '';
    if (!_isHttpUrl(normalizedUrl)) return normalizedUrl;
    await _ensureInitialized();

    final cachedPath = await getCachedLocalPathByUrl(normalizedUrl);
    if (cachedPath.isNotEmpty && !forceDownload) return cachedPath;

    try {
      final fileName = _buildUrlCacheName(normalizedUrl, cacheKey: cacheKey);
      final mediaDirectory = await _mediaDirectory();
      final filePath = '${mediaDirectory.path}/$fileName';
      final targetFile = File(filePath);

      if (targetFile.existsSync() && forceDownload) {
        await targetFile.delete();
      }

      if (!targetFile.existsSync()) {
        if (kDebugMode) print('[MediaCache] cacheFileByUrl downloading: $normalizedUrl');
        await _dio.download(normalizedUrl, filePath);
      }

      if (targetFile.existsSync() && targetFile.lengthSync() > 0) {
        _cacheIndex[_urlEntryKey(normalizedUrl)] = {
          'url': normalizedUrl,
          'fileName': fileName,
          'updatedAt': DateTime.now().millisecondsSinceEpoch,
        };
        await _persistIndex();
        return targetFile.path;
      }
    } catch (e) {
      if (kDebugMode) print('缓存网络资源失败: $e');
    }

    return '';
  }

  Future<void> warmUpUrls(
    Iterable<String> urls, {
    int maxCount = 24,
  }) async {
    final List<String> normalizedUrls = [];
    for (final url in urls) {
      final normalized = await NetworkUrlResolver.normalizeUrl(url.trim());
      if (_isHttpUrl(normalized)) {
        normalizedUrls.add(normalized);
      }
    }
    final deduplicated = normalizedUrls.toSet().toList();
    if (deduplicated.isEmpty) return;

    final int start =
        deduplicated.length > maxCount ? deduplicated.length - maxCount : 0;
    final targets = deduplicated.sublist(start);

    for (final url in targets) {
      try {
        await cacheFileByUrl(url);
      } catch (_) {}
    }
  }

  Future<void> warmUpFromMessages(
    List<dynamic> messages, {
    int maxCount = 20,
  }) async {
    if (messages.isEmpty) return;

    final int start =
        messages.length > maxCount ? messages.length - maxCount : 0;
    final recentMessages = messages.sublist(start);

    for (final message in recentMessages) {
      if (message is! Map) continue;
      final msgContent = message['msgContent'];
      if (msgContent is! Map) continue;

      final type = (msgContent['type'] ?? '').toString();
      if (type != 'img' && type != 'voice' && type != 'file') continue;

      final msgId = resolveMediaMsgId(message);
      if (msgId.isEmpty) continue;

      try {
        final mediaUrl = await getMediaUrlByMsgId(msgId);
        if (mediaUrl.isEmpty) continue;

        if (type == 'img' || type == 'voice') {
          await cacheMediaFileByMsgId(msgId, mediaUrl: mediaUrl);
        }
      } catch (_) {}
    }
  }
}
