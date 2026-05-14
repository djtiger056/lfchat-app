import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import 'ai_call_event.dart';

class AiCallWsService {
  WebSocketChannel? _channel;
  StreamSubscription? _subscription;
  bool _manualClose = false;

  void Function(AiCallEvent event)? onEvent;
  void Function(Uint8List frame)? onAudioFrame;
  void Function()? onDisconnected;
  void Function(Object error)? onError;

  bool get isConnected => _channel != null;

  Future<void> connect(String wsUrl) async {
    await close(manual: true);
    _manualClose = false;
    final channel = WebSocketChannel.connect(Uri.parse(wsUrl));
    _channel = channel;
    _subscription = channel.stream.listen(
      (dynamic message) {
        if (message is String) {
          final event = AiCallEvent.tryDecode(message);
          if (event != null) onEvent?.call(event);
          return;
        }
        if (message is Uint8List) {
          onAudioFrame?.call(message);
          return;
        }
        if (message is List<int>) {
          onAudioFrame?.call(Uint8List.fromList(message));
        }
      },
      onDone: () {
        final shouldNotifyDisconnect = !_manualClose;
        _clearInternal();
        if (shouldNotifyDisconnect) onDisconnected?.call();
      },
      onError: (Object error) {
        if (kDebugMode) debugPrint('AiCallWsService onError: $error');
        final shouldNotifyDisconnect = !_manualClose;
        _clearInternal();
        onError?.call(error);
        if (shouldNotifyDisconnect) onDisconnected?.call();
      },
      cancelOnError: true,
    );
  }

  void sendEvent(AiCallEvent event) {
    _channel?.sink.add(event.encode());
  }

  void sendAudioFrame(Uint8List frame) {
    _channel?.sink.add(frame);
  }

  Future<void> close({bool manual = true}) async {
    _manualClose = manual;
    final sub = _subscription;
    _subscription = null;
    await sub?.cancel();
    final channel = _channel;
    _channel = null;
    await channel?.sink.close();
  }

  void _clearInternal() {
    _subscription = null;
    _channel = null;
  }
}
