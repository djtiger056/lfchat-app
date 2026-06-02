import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

class MessageDbService {
  static final MessageDbService _instance = MessageDbService._internal();
  factory MessageDbService() => _instance;
  MessageDbService._internal();

  Database? _db;
  String _currentUserId = '';

  /// 初始化数据库（登录后调用一次）
  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = (prefs.getString('userId') ?? 'guest').trim();
    if (userId == _currentUserId && _db != null) return;

    _currentUserId = userId;
    await _db?.close();

    final docDir = await getApplicationDocumentsDirectory();
    final dbPath = join(docDir.path, 'linyu_msg_$userId.db');

    _db = await openDatabase(
      dbPath,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE messages (
            id TEXT PRIMARY KEY,
            target_id TEXT NOT NULL,
            from_id TEXT,
            to_id TEXT,
            source TEXT,
            type TEXT,
            msg_content TEXT NOT NULL,
            create_time INTEGER,
            is_show_time INTEGER DEFAULT 0,
            raw_json TEXT NOT NULL,
            inserted_at INTEGER NOT NULL
          )
        ''');
        await db.execute('''
          CREATE INDEX idx_messages_target_time 
          ON messages(target_id, create_time DESC)
        ''');
        await db.execute('''
          CREATE INDEX idx_messages_target_inserted 
          ON messages(target_id, inserted_at DESC)
        ''');
      },
    );
    if (kDebugMode) print('MessageDbService 初始化完成, userId=$userId');
  }

  Database get _database {
    if (_db == null) throw StateError('MessageDbService 未初始化，请先调用 init()');
    return _db!;
  }

  bool get isInitialized => _db != null;

  Map<String, dynamic> _sanitizeMessage(dynamic message) {
    dynamic sanitizeValue(dynamic value) {
      if (value is Map) {
        final result = <String, dynamic>{};
        value.forEach((key, child) {
          final normalizedKey = key.toString();
          if (normalizedKey.startsWith('_')) return;
          result[normalizedKey] = sanitizeValue(child);
        });
        return result;
      }
      if (value is List) {
        return value.map(sanitizeValue).toList(growable: false);
      }
      return value;
    }

    if (message is! Map) return <String, dynamic>{};
    return Map<String, dynamic>.from(
      sanitizeValue(Map<String, dynamic>.from(message)) as Map,
    );
  }

  /// 批量保存消息
  Future<void> saveMessages(String targetId, List<dynamic> messages) async {
    if (messages.isEmpty || !isInitialized) return;
    final batch = _database.batch();
    final now = DateTime.now().millisecondsSinceEpoch;

    for (final msg in messages) {
      if (msg is! Map) continue;
      final sanitizedMsg = _sanitizeMessage(msg);
      final id = (sanitizedMsg['id'] ?? '').toString();
      if (id.isEmpty) continue;

      final msgContent = sanitizedMsg['msgContent'];
      final msgContentStr =
          msgContent is Map ? jsonEncode(msgContent) : msgContent.toString();

      batch.insert(
        'messages',
        {
          'id': id,
          'target_id': targetId,
          'from_id': (sanitizedMsg['fromId'] ?? '').toString(),
          'to_id': (sanitizedMsg['toId'] ?? '').toString(),
          'source': (sanitizedMsg['source'] ?? '').toString(),
          'type': (sanitizedMsg['type'] ?? '').toString(),
          'msg_content': msgContentStr,
          'create_time': sanitizedMsg['createTime'] ?? 0,
          'is_show_time': sanitizedMsg['isShowTime'] == true ? 1 : 0,
          'raw_json': jsonEncode(sanitizedMsg),
          'inserted_at': now,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  /// 保存单条消息
  Future<void> saveMessage(String targetId, dynamic msg) async {
    if (msg is! Map || !isInitialized) return;
    final sanitizedMsg = _sanitizeMessage(msg);
    final id = (sanitizedMsg['id'] ?? '').toString();
    if (id.isEmpty) return;

    final msgContent = sanitizedMsg['msgContent'];
    final msgContentStr =
        msgContent is Map ? jsonEncode(msgContent) : msgContent.toString();

    await _database.insert(
      'messages',
      {
        'id': id,
        'target_id': targetId,
        'from_id': (sanitizedMsg['fromId'] ?? '').toString(),
        'to_id': (sanitizedMsg['toId'] ?? '').toString(),
        'source': (sanitizedMsg['source'] ?? '').toString(),
        'type': (sanitizedMsg['type'] ?? '').toString(),
        'msg_content': msgContentStr,
        'create_time': sanitizedMsg['createTime'] ?? 0,
        'is_show_time': sanitizedMsg['isShowTime'] == true ? 1 : 0,
        'raw_json': jsonEncode(sanitizedMsg),
        'inserted_at': DateTime.now().millisecondsSinceEpoch,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// 获取最新 N 条消息（首屏加载用）
  Future<List<Map<String, dynamic>>> getLatestMessages(
    String targetId, {
    int limit = 20,
  }) async {
    if (!isInitialized) return [];
    final rows = await _database.query(
      'messages',
      where: 'target_id = ?',
      whereArgs: [targetId],
      orderBy: 'create_time DESC',
      limit: limit,
    );

    return rows.reversed.map((row) {
      try {
        final raw = jsonDecode(row['raw_json'] as String);
        if (raw is Map<String, dynamic>) return _sanitizeMessage(raw);
      } catch (_) {}
      return _rowToMessage(row);
    }).toList();
  }

  /// 获取更早的消息（加载更多用）
  Future<List<Map<String, dynamic>>> getOlderMessages(
    String targetId, {
    required int beforeTime,
    int limit = 20,
  }) async {
    if (!isInitialized) return [];
    final rows = await _database.query(
      'messages',
      where: 'target_id = ? AND create_time < ?',
      whereArgs: [targetId, beforeTime],
      orderBy: 'create_time DESC',
      limit: limit,
    );

    return rows.reversed.map((row) {
      try {
        final raw = jsonDecode(row['raw_json'] as String);
        if (raw is Map<String, dynamic>) return _sanitizeMessage(raw);
      } catch (_) {}
      return _rowToMessage(row);
    }).toList();
  }

  /// 获取本地消息数量
  Future<int> getMessageCount(String targetId) async {
    if (!isInitialized) return 0;
    final result = await _database.rawQuery(
      'SELECT COUNT(*) as cnt FROM messages WHERE target_id = ?',
      [targetId],
    );
    return Sqflite.firstIntValue(result) ?? 0;
  }

  /// 更新消息（撤回场景）
  Future<void> updateMessage(String targetId, dynamic msg) async {
    if (msg is! Map || !isInitialized) return;
    final sanitizedMsg = _sanitizeMessage(msg);
    final id = (sanitizedMsg['id'] ?? '').toString();
    if (id.isEmpty) return;

    final msgContent = sanitizedMsg['msgContent'];
    final msgContentStr =
        msgContent is Map ? jsonEncode(msgContent) : msgContent.toString();

    await _database.update(
      'messages',
      {
        'msg_content': msgContentStr,
        'type': (sanitizedMsg['type'] ?? '').toString(),
        'raw_json': jsonEncode(sanitizedMsg),
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// 删除对话的所有消息
  Future<void> deleteConversation(String targetId) async {
    if (!isInitialized) return;
    await _database.delete(
      'messages',
      where: 'target_id = ?',
      whereArgs: [targetId],
    );
  }

  /// 清理过期消息（可选，定期调用）
  Future<int> cleanOldMessages({int keepDays = 90}) async {
    if (!isInitialized) return 0;
    final cutoff = DateTime.now()
        .subtract(Duration(days: keepDays))
        .millisecondsSinceEpoch;
    return await _database.delete(
      'messages',
      where: 'create_time < ?',
      whereArgs: [cutoff],
    );
  }

  /// 关闭数据库
  Future<void> close() async {
    await _db?.close();
    _db = null;
    _currentUserId = '';
    if (kDebugMode) print('MessageDbService 已关闭');
  }

  Map<String, dynamic> _rowToMessage(Map<String, dynamic> row) {
    Map<String, dynamic> msgContent;
    try {
      msgContent = jsonDecode(row['msg_content'] as String);
    } catch (_) {
      msgContent = {'type': 'text', 'content': row['msg_content']};
    }
    return {
      'id': row['id'],
      'fromId': row['from_id'],
      'toId': row['to_id'],
      'source': row['source'],
      'type': row['type'],
      'msgContent': msgContent,
      'createTime': row['create_time'],
      'isShowTime': row['is_show_time'] == 1,
    };
  }
}
