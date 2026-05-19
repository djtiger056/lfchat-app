import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:linyu_mobile/utils/getx_config/global_theme_config.dart';

/// 上传状态枚举
enum UploadStatus {
  /// 上传中
  uploading,

  /// 上传成功
  success,

  /// 上传失败
  failed,
}

/// 图片/文件上传环形进度指示器
/// 实时百分比显示，更新间隔 ≤500ms
/// 上传失败时显示失败图标 + 重试入口
class UploadProgressIndicator extends StatelessWidget {
  /// 上传进度 0.0 - 1.0
  final double progress;

  /// 上传状态
  final UploadStatus status;

  /// 重试回调
  final VoidCallback? onRetry;

  /// 指示器尺寸
  final double size;

  /// 是否为发送方（右侧）
  final bool isRight;

  const UploadProgressIndicator({
    super.key,
    this.progress = 0.0,
    this.status = UploadStatus.uploading,
    this.onRetry,
    this.size = 48,
    this.isRight = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Get.find<GlobalThemeConfig>();

    switch (status) {
      case UploadStatus.uploading:
        return _buildUploadingIndicator(theme);
      case UploadStatus.success:
        return _buildSuccessIndicator(theme);
      case UploadStatus.failed:
        return _buildFailedIndicator(theme);
    }
  }

  /// 上传中：环形进度 + 百分比文字
  Widget _buildUploadingIndicator(GlobalThemeConfig theme) {
    final percentage = (progress * 100).clamp(0, 100).toInt();
    final progressColor = isRight
        ? Colors.white.withOpacity(0.9)
        : theme.primaryColor;
    final trackColor = isRight
        ? Colors.white.withOpacity(0.3)
        : theme.primaryColor.withOpacity(0.2);

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // 环形进度条
          SizedBox(
            width: size,
            height: size,
            child: CircularProgressIndicator(
              value: progress,
              strokeWidth: 3,
              backgroundColor: trackColor,
              valueColor: AlwaysStoppedAnimation<Color>(progressColor),
            ),
          ),
          // 百分比文字
          Text(
            '$percentage%',
            style: TextStyle(
              fontSize: size * 0.22,
              fontWeight: FontWeight.w600,
              color: isRight ? Colors.white : theme.primaryColor,
            ),
          ),
        ],
      ),
    );
  }

  /// 上传成功：对勾图标
  Widget _buildSuccessIndicator(GlobalThemeConfig theme) {
    return SizedBox(
      width: size,
      height: size,
      child: Icon(
        Icons.check_circle,
        size: size * 0.6,
        color: isRight ? Colors.white.withOpacity(0.9) : const Color(0xFF4CAF50),
      ),
    );
  }

  /// 上传失败：错误图标 + 重试按钮
  Widget _buildFailedIndicator(GlobalThemeConfig theme) {
    return GestureDetector(
      onTap: onRetry,
      child: SizedBox(
        width: size,
        height: size,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: size * 0.5,
              color: theme.errorColor,
            ),
            const SizedBox(height: 2),
            Text(
              '重试',
              style: TextStyle(
                fontSize: size * 0.18,
                color: theme.errorColor,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 带动画的上传进度指示器（用于覆盖在图片/文件消息上方）
class UploadProgressOverlay extends StatelessWidget {
  /// 上传进度 0.0 - 1.0
  final double progress;

  /// 上传状态
  final UploadStatus status;

  /// 重试回调
  final VoidCallback? onRetry;

  /// 是否为发送方
  final bool isRight;

  const UploadProgressOverlay({
    super.key,
    this.progress = 0.0,
    this.status = UploadStatus.uploading,
    this.onRetry,
    this.isRight = true,
  });

  @override
  Widget build(BuildContext context) {
    if (status == UploadStatus.success) {
      return const SizedBox.shrink();
    }

    return Positioned.fill(
      child: Container(
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(
            status == UploadStatus.failed ? 0.5 : 0.35,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        alignment: Alignment.center,
        child: UploadProgressIndicator(
          progress: progress,
          status: status,
          onRetry: onRetry,
          size: 52,
          isRight: true, // 覆盖层始终使用白色风格
        ),
      ),
    );
  }
}
