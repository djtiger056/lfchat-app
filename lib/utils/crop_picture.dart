import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import 'getx_config/global_theme_config.dart';

typedef UploadPictureCallback = Future<void> Function(File picture);

//图片剪切
Future cropPicture(ImageSource? type, UploadPictureCallback uploadPicture,
    {isVariable = false}) async {
  final GlobalThemeConfig theme = GetInstance().find<GlobalThemeConfig>();
  final ImagePicker picker = ImagePicker();
  final XFile? pickedFile =
      await picker.pickImage(source: type ?? ImageSource.gallery);

  if (pickedFile == null) return;

  CroppedFile? croppedFile = await ImageCropper().cropImage(
    sourcePath: pickedFile.path,
    aspectRatio: isVariable ? null : const CropAspectRatio(ratioX: 1, ratioY: 1),
    uiSettings: [
      AndroidUiSettings(
        toolbarTitle: '剪切',
        toolbarWidgetColor: theme.primaryColor,
        dimmedLayerColor: Colors.black54,
        cropFrameColor: theme.primaryColor,
        activeControlsWidgetColor: theme.primaryColor,
        initAspectRatio: CropAspectRatioPreset.original,
        lockAspectRatio: !isVariable,
      ),
      IOSUiSettings(
        title: '剪切',
      ),
    ],
  );
  if (croppedFile != null) {
    uploadPicture(File(croppedFile.path));
  }
}
