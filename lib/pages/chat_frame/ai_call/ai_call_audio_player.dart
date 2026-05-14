import 'dart:async';
import 'package:flutter/services.dart';

class AiCallAudioBridge {
  static const MethodChannel _methodChannel =
      MethodChannel('linyu_mobile/ai_call_audio');
  static const EventChannel _recordEventChannel =
      EventChannel('linyu_mobile/ai_call_audio_record');

  static Future<String> getDeviceId() async {
    final id = await _methodChannel.invokeMethod<String>('getDeviceId');
    return (id ?? '').trim();
  }

  static Future<void> setSpeakerOn(bool enabled) async {
    await _methodChannel.invokeMethod<void>(
      'setSpeakerOn',
      <String, dynamic>{'enabled': enabled},
    );
  }

  static Future<void> startPlayback({
    int sampleRate = 16000,
    int channels = 1,
  }) async {
    await _methodChannel.invokeMethod<void>(
      'startPlayback',
      <String, dynamic>{
        'sampleRate': sampleRate,
        'channels': channels,
      },
    );
  }

  static Future<void> writePlaybackFrame(Uint8List frame) async {
    await _methodChannel.invokeMethod<void>(
      'writePlaybackFrame',
      frame,
    );
  }

  static Future<void> stopPlayback() async {
    await _methodChannel.invokeMethod<void>('stopPlayback');
  }

  static Future<void> startCapture({
    int sampleRate = 16000,
    int channels = 1,
    int frameMs = 20,
  }) async {
    await _methodChannel.invokeMethod<void>(
      'startCapture',
      <String, dynamic>{
        'sampleRate': sampleRate,
        'channels': channels,
        'frameMs': frameMs,
      },
    );
  }

  static Future<void> stopCapture() async {
    await _methodChannel.invokeMethod<void>('stopCapture');
  }

  static Stream<Uint8List> recordFrameStream() {
    return _recordEventChannel.receiveBroadcastStream().map<Uint8List>(
      (dynamic event) {
        if (event is Uint8List) return event;
        if (event is List<int>) return Uint8List.fromList(event);
        if (event is ByteData) return event.buffer.asUint8List();
        throw const FormatException('unknown ai record frame event type');
      },
    );
  }
}

class AiCallAudioPlayer {
  Future<void> start({int sampleRate = 16000, int channels = 1}) async {
    await AiCallAudioBridge.startPlayback(
      sampleRate: sampleRate,
      channels: channels,
    );
  }

  Future<void> stop() async {
    await AiCallAudioBridge.stopPlayback();
  }

  Future<void> write(Uint8List frame) async {
    if (frame.isEmpty) return;
    await AiCallAudioBridge.writePlaybackFrame(frame);
  }

  Future<void> setSpeakerOn(bool enabled) async {
    await AiCallAudioBridge.setSpeakerOn(enabled);
  }
}

class AiCallAudioRecorder {
  StreamSubscription<Uint8List>? _subscription;
  final StreamController<Uint8List> _controller =
      StreamController<Uint8List>.broadcast();

  Stream<Uint8List> get frames => _controller.stream;

  Future<void> start({
    int sampleRate = 16000,
    int channels = 1,
    int frameMs = 20,
  }) async {
    await AiCallAudioBridge.startCapture(
      sampleRate: sampleRate,
      channels: channels,
      frameMs: frameMs,
    );
    _subscription?.cancel();
    _subscription = AiCallAudioBridge.recordFrameStream().listen(
      (frame) => _controller.add(frame),
      onError: (error, stackTrace) => _controller.addError(error, stackTrace),
    );
  }

  Future<void> stop() async {
    await AiCallAudioBridge.stopCapture();
    await _subscription?.cancel();
    _subscription = null;
  }

  Future<void> dispose() async {
    await stop();
    await _controller.close();
  }
}
