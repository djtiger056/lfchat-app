import 'dart:async';

import 'package:linyu_mobile/utils/media_local_cache_service.dart';
import 'package:linyu_mobile/utils/network_url_resolver.dart';

class ChatFramePrefetch {
  final MediaLocalCacheService _mediaCacheService = MediaLocalCacheService();

  static final ChatFramePrefetch _instance = ChatFramePrefetch._internal();

  factory ChatFramePrefetch() => _instance;

  ChatFramePrefetch._internal();

  final Map<String, int> _lastWarmUpAt = <String, int>{};
  static const int _ttlMs = 45 * 1000;

  void warmUpChatList(
    Iterable<dynamic> chats, {
    int maxCount = 10,
  }) {
    final List<dynamic> items = chats.toList();
    if (items.isEmpty) return;
    final int start = items.length > maxCount ? items.length - maxCount : 0;
    final List<String> urls = <String>[];

    for (final chat in items.sublist(start)) {
      if (chat is! Map) continue;
      final portrait = _readString(chat, 'portrait');
      if (_isHttpUrl(portrait)) {
        urls.add(portrait);
      }
    }

    if (urls.isEmpty) return;
    final deduplicated = urls.toSet().toList();
    unawaited(_warmUpUrls(deduplicated));
  }

  void warmUpChat(dynamic chatInfo) {
    if (chatInfo is! Map) return;

    final List<String> urls = <String>[];
    final String portrait = _readString(chatInfo, 'portrait');
    final String background = _readString(chatInfo, 'chatBackground');

    if (_isHttpUrl(portrait)) {
      urls.add(portrait);
    }
    if (_isHttpUrl(background)) {
      urls.add(background);
    }

    if (urls.isEmpty) return;

    final String cacheKey = _buildChatKey(chatInfo);
    if (_inCooldown(cacheKey)) return;

    unawaited(_warmUpUrls(urls.toSet().toList()));
  }

  Future<void> _warmUpUrls(List<String> urls) async {
    final List<String> normalized = [];
    for (final url in urls) {
      final resolved = await NetworkUrlResolver.normalizeUrl(url);
      if (_isHttpUrl(resolved)) {
        normalized.add(resolved);
      }
    }
    if (normalized.isEmpty) return;
    await _mediaCacheService.warmUpUrls(
      normalized,
      maxCount: normalized.length,
    );
  }

  bool _inCooldown(String key) {
    final int now = DateTime.now().millisecondsSinceEpoch;
    final int? last = _lastWarmUpAt[key];
    if (last != null && (now - last) < _ttlMs) {
      return true;
    }
    _lastWarmUpAt[key] = now;
    return false;
  }

  String _buildChatKey(Map chatInfo) {
    final String id = _readString(chatInfo, 'id');
    if (id.isNotEmpty) return 'chat_id_$id';
    final String fromId = _readString(chatInfo, 'fromId');
    if (fromId.isNotEmpty) return 'chat_from_$fromId';
    return 'chat_${chatInfo.hashCode}';
  }

  String _readString(Map data, String key) {
    final dynamic value = data[key];
    if (value == null) return '';
    return value.toString().trim();
  }

  bool _isHttpUrl(String value) {
    return value.startsWith('http://') || value.startsWith('https://');
  }
}
