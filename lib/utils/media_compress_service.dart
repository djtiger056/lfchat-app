import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:path_provider/path_provider.dart';
import 'package:video_compress/video_compress.dart';

class VideoCompressionCanceledException implements Exception {
  const VideoCompressionCanceledException();

  @override
  String toString() => '视频压缩已取消';
}

class MediaCompressService {
  static final MediaCompressService _instance =
      MediaCompressService._internal();

  factory MediaCompressService() => _instance;

  MediaCompressService._internal();

  static const int _imageCompressThresholdBytes = 1024 * 1024;
  static const int _imageTargetBytes = 500 * 1024;
  static const int _videoCompressThresholdBytes = 8 * 1024 * 1024;

  static const List<int> _imageQualityLevels = [92, 86, 80, 74, 68, 62, 56, 50];
  static const List<int> _imagePngQualityLevels = [100, 95, 90, 85, 80, 75, 70];
  static const List<int> _imageMaxSideLevels = [
    2160,
    1920,
    1600,
    1440,
    1280,
    1080
  ];

  bool _cancelVideoCompression = false;

  bool isVideoFile(String filePath) {
    final lowerPath = filePath.toLowerCase();
    return lowerPath.endsWith('.mp4') ||
        lowerPath.endsWith('.mov') ||
        lowerPath.endsWith('.m4v') ||
        lowerPath.endsWith('.3gp') ||
        lowerPath.endsWith('.avi') ||
        lowerPath.endsWith('.mkv') ||
        lowerPath.endsWith('.webm');
  }

  bool isImageFile(String filePath) {
    final lowerPath = filePath.toLowerCase();
    return lowerPath.endsWith('.jpg') ||
        lowerPath.endsWith('.jpeg') ||
        lowerPath.endsWith('.png') ||
        lowerPath.endsWith('.webp') ||
        lowerPath.endsWith('.heic');
  }

  Future<File?> _tryCompressImage({
    required File sourceFile,
    required CompressFormat format,
    required String extension,
    required int quality,
    required int maxSide,
  }) async {
    final tempDir = await getTemporaryDirectory();
    final targetPath =
        '${tempDir.path}/img_compress_${DateTime.now().millisecondsSinceEpoch}_q${quality}_s$maxSide$extension';

    final compressedXFile = await FlutterImageCompress.compressAndGetFile(
      sourceFile.absolute.path,
      targetPath,
      quality: quality,
      minWidth: maxSide,
      minHeight: maxSide,
      keepExif: true,
      format: format,
    );

    if (compressedXFile == null) return null;
    final compressedFile = File(compressedXFile.path);
    if (!compressedFile.existsSync()) return null;
    if (compressedFile.lengthSync() <= 0) return null;
    return compressedFile;
  }

  Future<File> compressImageIfNeeded(File sourceFile) async {
    try {
      if (!sourceFile.existsSync()) return sourceFile;

      final sourceSize = sourceFile.lengthSync();
      if (sourceSize <= _imageCompressThresholdBytes) return sourceFile;

      final lowerPath = sourceFile.path.toLowerCase();
      final isPng = lowerPath.endsWith('.png');

      File bestFile = sourceFile;
      int bestSize = sourceSize;

      Future<void> runStrategy({
        required CompressFormat format,
        required String extension,
        required List<int> qualities,
      }) async {
        for (final maxSide in _imageMaxSideLevels) {
          for (final quality in qualities) {
            final compressedFile = await _tryCompressImage(
              sourceFile: sourceFile,
              format: format,
              extension: extension,
              quality: quality,
              maxSide: maxSide,
            );
            if (compressedFile == null) continue;

            final compressedSize = compressedFile.lengthSync();
            if (compressedSize < bestSize) {
              bestFile = compressedFile;
              bestSize = compressedSize;
            }
            if (compressedSize <= _imageTargetBytes) {
              return;
            }
          }
        }
      }

      await runStrategy(
        format: isPng ? CompressFormat.png : CompressFormat.jpeg,
        extension: isPng ? '.png' : '.jpg',
        qualities: isPng ? _imagePngQualityLevels : _imageQualityLevels,
      );

      if (bestSize > _imageTargetBytes && isPng) {
        await runStrategy(
          format: CompressFormat.jpeg,
          extension: '.jpg',
          qualities: _imageQualityLevels,
        );
      }

      if (bestSize <= _imageTargetBytes) {
        return bestFile;
      }

      if (bestSize < (sourceSize * 0.95)) {
        return bestFile;
      }
    } catch (e) {
      if (kDebugMode) print('图片压缩失败，回退原图: $e');
    }

    return sourceFile;
  }

  Future<File> compressVideoIfNeeded(
    File sourceFile, {
    void Function(double progress)? onProgress,
  }) async {
    Subscription? subscription;
    try {
      if (!sourceFile.existsSync()) return sourceFile;

      final sourceSize = sourceFile.lengthSync();
      if (sourceSize <= _videoCompressThresholdBytes) return sourceFile;

      _cancelVideoCompression = false;
      subscription = VideoCompress.compressProgress$.subscribe((progress) {
        var normalized = progress;
        if (normalized > 1) normalized = normalized / 100;
        if (normalized < 0) normalized = 0;
        if (normalized > 1) normalized = 1;
        onProgress?.call(normalized);
      });

      final info = await VideoCompress.compressVideo(
        sourceFile.path,
        quality: VideoQuality.DefaultQuality,
        deleteOrigin: false,
        includeAudio: true,
        frameRate: 30,
      );

      if (_cancelVideoCompression) {
        throw const VideoCompressionCanceledException();
      }

      final compressedFile = info?.file;
      if (compressedFile == null || !compressedFile.existsSync()) {
        return sourceFile;
      }

      final compressedSize = compressedFile.lengthSync();
      if (compressedSize <= 0) return sourceFile;

      if (compressedSize < (sourceSize * 0.95)) {
        return compressedFile;
      }
    } catch (e) {
      if (e is VideoCompressionCanceledException) rethrow;
      if (kDebugMode) print('视频压缩失败，回退原视频: $e');
    } finally {
      try {
        subscription?.unsubscribe();
      } catch (_) {}
    }

    return sourceFile;
  }

  Future<void> cancelVideoCompression() async {
    _cancelVideoCompression = true;
    try {
      await VideoCompress.cancelCompression();
    } catch (e) {
      if (kDebugMode) print('取消视频压缩失败: $e');
    }
  }
}
