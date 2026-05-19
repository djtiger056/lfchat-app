import 'dart:io';
import 'dart:ui';

import 'package:chat_bottom_container/panel_container.dart';
import 'package:chat_bottom_container/typedef.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:linyu_mobile/components/app_bar_title/index.dart';
import 'package:linyu_mobile/components/custom_button/index.dart';
import 'package:linyu_mobile/components/custom_icon_button/index.dart';
import 'package:linyu_mobile/components/custom_text_field/index.dart';
import 'package:linyu_mobile/components/custom_voice_record_buttom/index.dart';
import 'package:linyu_mobile/pages/chat_frame/chat_content/message_appear.dart';
import 'package:linyu_mobile/pages/chat_frame/chat_content/msg.dart';
import 'package:linyu_mobile/pages/chat_frame/logic.dart';
import 'package:linyu_mobile/utils/string.dart';
import 'package:linyu_mobile/utils/emoji.dart';
import 'package:linyu_mobile/utils/getx_config/config.dart';

enum PanelType {
  none,
  keyboard,
  emoji,
  tool,
}

class ChatFramePage extends CustomView<ChatFrameLogic>
    with WidgetsBindingObserver {
  ChatFramePage({super.key});

  final panelController = new ChatBottomPanelContainerController<PanelType>();

  IconData get _panelImageIcon => theme.isWechat
      ? CupertinoIcons.photo
      : const IconData(0xe9f4, fontFamily: 'IconFont');

  IconData get _panelCameraIcon => theme.isWechat
      ? CupertinoIcons.camera
      : const IconData(0xe9f3, fontFamily: 'IconFont');

  IconData get _panelFileIcon => theme.isWechat
      ? CupertinoIcons.folder
      : const IconData(0xeac4, fontFamily: 'IconFont');

  IconData get _panelVideoIcon => theme.isWechat
      ? CupertinoIcons.videocam
      : const IconData(0xe9f5, fontFamily: 'IconFont');

  IconData get _panelRedPacketIcon =>
      theme.isWechat ? CupertinoIcons.gift : Icons.redeem;

  IconData get _panelTransferIcon => theme.isWechat
      ? CupertinoIcons.money_dollar_circle
      : Icons.currency_exchange;

  IconData get _panelVoiceCallIcon => theme.isWechat
      ? CupertinoIcons.phone
      : const IconData(0xe969, fontFamily: 'IconFont');

  IconData get _panelAiVoiceCallIcon => theme.isWechat
      ? CupertinoIcons.dot_radiowaves_left_right
      : Icons.smart_toy;

  IconData get _inputKeyboardIcon => theme.isWechat
      ? CupertinoIcons.keyboard
      : const IconData(0xe661, fontFamily: 'IconFont');

  IconData get _inputMicIcon => theme.isWechat
      ? CupertinoIcons.mic
      : const IconData(0xe7e2, fontFamily: 'IconFont');

  IconData get _inputEmojiIcon => theme.isWechat
      ? CupertinoIcons.smiley
      : const IconData(0xe632, fontFamily: 'IconFont');

  IconData get _inputPlusIcon => theme.isWechat
      ? CupertinoIcons.add_circled
      : const IconData(0xe636, fontFamily: 'IconFont');

  ImageProvider? _buildChatBackgroundProvider(String imagePathOrUrl) {
    final source = imagePathOrUrl.trim();
    if (source.isEmpty) return null;

    if (source.startsWith('http://') || source.startsWith('https://')) {
      return NetworkImage(source);
    }

    final file = File(source);
    if (file.existsSync()) return FileImage(file);
    return null;
  }

  Decoration? _buildChatBackgroundDecoration(String imagePathOrUrl) {
    final provider = _buildChatBackgroundProvider(imagePathOrUrl);
    if (provider != null) {
      return BoxDecoration(
        image: DecorationImage(
          fit: BoxFit.cover,
          image: provider,
        ),
      );
    }
    // 渐变背景：固定角度，色差 ≤10% 明度偏移，深色模式自动切换
    return BoxDecoration(
      gradient: _buildChatGradient(),
    );
  }

  /// 构建聊天背景渐变
  /// 渐变角度固定（从上到下），色差范围在主题色基础上偏移不超过10%明度
  /// 深色模式自动切换为对应的深色配色方案 (Req 8.8)
  LinearGradient _buildChatGradient() {
    if (theme.isDarkMode.value) {
      // 深色模式渐变：根据主题色调提供不同的深色渐变
      switch (theme.themeMode.value) {
        case 'pink':
          return const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF1E1520), // 深色粉色顶部，略带暖调
              Color(0xFF121212), // 深色底部，标准深色背景
            ],
            stops: [0.0, 1.0],
          );
        case 'wechat':
        case 'blue':
        default:
          return const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF1A1A2E), // 深色蓝色顶部，略带蓝调
              Color(0xFF121212), // 深色底部，标准深色背景
            ],
            stops: [0.0, 1.0],
          );
      }
    }
    // 亮色模式渐变：基于页面背景色的微妙明度偏移（≤10%）
    switch (theme.themeMode.value) {
      case 'pink':
        return const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFFFFF8FB), // 粉色主题顶部，略亮
            Color(0xFFFFF0F5), // 粉色主题底部，略暖
          ],
          stops: [0.0, 1.0],
        );
      case 'wechat':
      case 'blue':
      default:
        return const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFFF5F9FF), // 蓝色主题顶部，略亮
            Color(0xFFEDF4FF), // 蓝色主题底部，略带蓝调
          ],
          stops: [0.0, 1.0],
        );
    }
  }

  /// 构建新消息提示浮动按钮
  Widget _buildNewMessageIndicator() {
    return Obx(() {
      if (!controller.showNewMessageIndicator.value) {
        return const SizedBox.shrink();
      }
      final count = controller.unreadNewMessageCount;
      return Positioned(
        bottom: 12,
        right: 4,
        child: GestureDetector(
          onTap: controller.scrollToBottomAndDismiss,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: theme.isDarkMode.value
                  ? const Color(0xFF2A2A2A)
                  : Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.12),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
              border: Border.all(
                color: theme.primaryColor.withOpacity(0.3),
                width: 0.5,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 18,
                  color: theme.primaryColor,
                ),
                const SizedBox(width: 4),
                Text(
                  count > 0 ? '$count条新消息' : '新消息',
                  style: TextStyle(
                    fontSize: 12,
                    color: theme.primaryColor,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    });
  }

  Widget _buildPanelContainer() {
    // 添加错误处理
    try {
      // FocusNode 已释放时不构建面板，避免崩溃
      if (controller.isFocusNodeDisposed) {
        return const SizedBox.shrink();
      }
      return ChatBottomPanelContainer<PanelType>(
        controller: panelController,
        inputFocusNode: controller.focusNode,
        otherPanelWidget: (type) {
          // 提前处理type为null的情况，减少代码嵌套
          if (type == null) return const SizedBox.shrink();
          // 使用Map来简化case的切换
          final panelBuilder = {
            PanelType.emoji: _buildEmoji,
            PanelType.tool: _buildMoreOperation,
          };
          return panelBuilder[type]?.call() ?? const SizedBox.shrink();
        },
        panelBgColor: theme.panelBackgroundColor,
        changeKeyboardPanelHeight: (height) => height,
      );
    } catch (e) {
      // 错误处理，可以根据需要进行日志记录或用户友好的提示
      if (kDebugMode) print('构建面板时发生错误: $e');
      return const SizedBox.shrink(); // 返回空组件，避免崩溃
    }
  }

  void hidePanel() {
    if (!controller.isFocusNodeDisposed && controller.focusNode.hasFocus) {
      controller.focusNode.unfocus();
    }
    controller.isReadOnly.value = false;
    panelController.updatePanelType(ChatBottomPanelType.none);
  }

  Widget _buildEmoji() {
    double height = 300;
    final keyboardHeight = panelController.keyboardHeight;
    if (keyboardHeight != 0) height = keyboardHeight;
    return Builder(
      builder: (context) => SizedBox(
        height: height,
        child: Column(
          children: [
            const SizedBox(height: 10),
            Expanded(
              child: Container(
                width: MediaQuery.sizeOf(context).width,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: theme.panelBackgroundColor,
                  border: Border(
                    top: BorderSide(
                      color: theme.dividerColor,
                      width: 1.0,
                    ),
                  ),
                ),
                alignment: Alignment.center,
                child: Stack(
                  children: [
                    SingleChildScrollView(
                      child: Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 10,
                        runSpacing: 10,
                        children: Emoji.emojis
                            .map(
                              (emoji) => GestureDetector(
                                onTap: () => controller.onEmojiTap(emoji),
                                child: Text(
                                  emoji,
                                  style: const TextStyle(fontSize: 24),
                                ),
                              ),
                            )
                            .toList(),
                      ),
                    ),
                    if (controller.msgContentController.text.isNotEmpty)
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: Column(
                          children: [
                            GestureDetector(
                              onTap: controller.removeChar,
                              child: Container(
                                width: 60,
                                height: 34,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(8),
                                  color: Colors.white,
                                  border: Border.all(
                                      color: theme.dividerColor, width: 1),
                                ),
                                child: const Icon(Icons.backspace),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMoreOperation() {
    double height = 300;
    final keyboardHeight = panelController.keyboardHeight;
    if (keyboardHeight != 0) height = keyboardHeight;
    return Builder(
      builder: (context) => SizedBox(
        height: height,
        child: Column(
          children: [
            const SizedBox(height: 10),
            Expanded(
              child: Container(
                height: height,
                width: MediaQuery.sizeOf(context).width,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: theme.panelBackgroundColor,
                  border: Border(
                    top: BorderSide(
                      color: theme.dividerColor,
                      width: 1.0,
                    ),
                  ),
                ),
                child: GridView.count(
                  shrinkWrap: true,
                  crossAxisCount: 4,
                  mainAxisSpacing: 10,
                  children: [
                    _buildIconButton2('图片', _panelImageIcon,
                        () => controller.cropChatPicture(null)),
                    _buildIconButton2(
                      '拍照',
                      _panelCameraIcon,
                      () => controller.cropChatPicture(ImageSource.camera),
                    ),
                    _buildIconButton2(
                      '文件',
                      _panelFileIcon,
                      () => controller.selectFile(),
                    ),
                    _buildIconButton2(
                      '视频',
                      _panelVideoIcon,
                      () => controller.selectVideo(),
                    ),
                    _buildIconButton2(
                      '红包',
                      _panelRedPacketIcon,
                      () => controller.onTapSendRedPacket(),
                    ),
                    _buildIconButton2(
                      '转账',
                      _panelTransferIcon,
                      () => controller.onTapSendTransfer(),
                    ),
                    if (controller.chatInfo['type'] == 'user')
                      _buildIconButton2(
                        'AI语音电话',
                        _panelAiVoiceCallIcon,
                        controller.startAiCall,
                      ),
                    if (controller.chatInfo['type'] == 'user')
                      _buildIconButton2(
                        '语音通话',
                        _panelVoiceCallIcon,
                        () => controller.onInviteVideoChat(true),
                      ),
                    if (controller.chatInfo['type'] == 'user')
                      _buildIconButton2(
                        '视频通话',
                        _panelVideoIcon,
                        () => controller.onInviteVideoChat(false),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildIconButton1(iconData, onTap, {Key? key}) => CustomIconButton(
        key: key,
        onTap: onTap,
        icon: iconData,
        width: 36,
        height: 36,
        iconSize: 26,
        iconColor: Colors.black,
        color: Colors.transparent,
      );

  Widget _buildIconButton2(text, iconData, onTap) => CustomIconButton(
        onTap: onTap,
        icon: iconData,
        width: 50,
        height: 50,
        radius: theme.toolButtonRadius,
        iconSize: 26,
        text: text,
        color: Colors.white,
        iconColor: const Color(0xFF1F1F1F),
      );

  @override
  void init(BuildContext context) {
    super.init(context);
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeMetrics() {
    super.didChangeMetrics();
    // 防止 controller 已释放后继续访问
    if (controller.isClosed || controller.isFocusNodeDisposed) return;
    final view = WidgetsBinding.instance.platformDispatcher.views.first;
    final keyboardHeight = view.viewInsets.bottom / view.devicePixelRatio;
    controller.onKeyboardMetricsChanged(keyboardHeight);
  }

  @override
  Widget buildView(BuildContext context) => GestureDetector(
        onTap: () => controller.panelType.value = 'none',
        // Req 2.2: 主题切换时 300ms 内完成颜色过渡动画
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
          color: theme.backgroundColor,
          child: Scaffold(
            resizeToAvoidBottomInset: false,
            backgroundColor: Colors.transparent,
            appBar: AppBar(
              centerTitle: true,
              title: AppBarTitle(
                  StringUtil.isNotNullOrEmpty(controller.chatInfo['remark'])
                      ? controller.chatInfo['remark']
                      : controller.chatInfo['name'] ?? ''),
              backgroundColor: Colors.transparent,
              actions: [
                if (controller.chatInfo['type'] != 'group')
                  Container(
                    margin: const EdgeInsets.only(right: 6),
                    width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8F4FD),
                    borderRadius: BorderRadius.circular(11),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF4C9BFF).withOpacity(0.12),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                        spreadRadius: -1,
                      ),
                    ],
                  ),
                  child: IconButton(
                    padding: EdgeInsets.zero,
                    onPressed: controller.startAiCall,
                    icon: Icon(
                      theme.isWechat
                          ? CupertinoIcons.dot_radiowaves_left_right
                          : Icons.smart_toy,
                      size: 16,
                      color: const Color(0xFF4C9BFF),
                    ),
                  ),
                ),
              if (controller.chatInfo['type'] != 'group')
                Container(
                  margin: const EdgeInsets.only(right: 6),
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8F4FD),
                    borderRadius: BorderRadius.circular(11),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF4C9BFF).withOpacity(0.12),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                        spreadRadius: -1,
                      ),
                    ],
                  ),
                  child: IconButton(
                    padding: EdgeInsets.zero,
                    onPressed: () => controller.onInviteVideoChat(true),
                    icon: Icon(
                      theme.isWechat ? CupertinoIcons.phone : Icons.call,
                      size: 16,
                      color: const Color(0xFF4C9BFF),
                    ),
                  ),
                ),
              Container(
                margin: const EdgeInsets.only(right: 12),
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F4FD),
                  borderRadius: BorderRadius.circular(11),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF4C9BFF).withOpacity(0.12),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                      spreadRadius: -1,
                    ),
                  ],
                ),
                child: IconButton(
                  padding: EdgeInsets.zero,
                  onPressed: controller.toChatSetting,
                  icon: Icon(
                    theme.isWechat
                        ? CupertinoIcons.ellipsis
                        : Icons.more_horiz,
                    size: 16,
                    color: const Color(0xFF4C9BFF),
                  ),
                ),
              ),
            ],
          ),
          //先用Container包裹一下，以后添加聊天背景
          body: Stack(
            children: [
              Container(
                //聊天背景
                decoration: _buildChatBackgroundDecoration(
                  controller.chatBackgroundDisplay,
                ),
                child: Column(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () => hidePanel(),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: GetBuilder<ChatFrameLogic>(
                            id: const Key('chat_frame'),
                            builder: (controller) => Stack(
                              children: [
                                ListView.builder(
                                  cacheExtent: 800,
                                  controller: controller.scrollController,
                                  physics: const AlwaysScrollableScrollPhysics(
                                    parent: BouncingScrollPhysics(),
                                  ),
                                  addAutomaticKeepAlives: true,
                                  addRepaintBoundaries: true,
                                  addSemanticIndexes: true,
                                  itemCount: controller.msgList.length +
                                      (controller.hasMore ? 0 : 1),
                                  itemBuilder: (context, index) {
                                    if (!controller.hasMore && index == 0) {
                                      return Padding(
                                        padding: const EdgeInsets.all(8.0),
                                        child: Center(
                                          child: Text(
                                            theme.isWechat
                                                ? '没有更多消息'
                                                : '没有更多消息了',
                                            style: const TextStyle(
                                              color: Colors.grey,
                                              fontSize: 12,
                                            ),
                                          ),
                                        ),
                                      );
                                    }

                                    final messageIndex =
                                        index - (controller.hasMore ? 0 : 1);
                                    final msg =
                                        controller.msgList[messageIndex];

                                    return MessageAppear(
                                      key: ValueKey('appear_${msg['id']}'),
                                      enabled:
                                          controller.hasInitialMessageLoaded &&
                                              msg['_appear'] == true,
                                      child: ChatMessage(
                                        key: ValueKey(msg['id']),
                                        onTapChatPortrait:
                                            controller.onTapAvatar,
                                        onTapRepost: (data) =>
                                            controller.onRepostMsg(msg),
                                        reEdit: () => controller.reEditMsg(msg),
                                        onTapMsg: () =>
                                            controller.onTapMsg(msg),
                                        onTapVoiceToText: (data) =>
                                            controller.onVoiceToTxt(msg),
                                        onTapVoiceHiddenText: (data) =>
                                            controller.onHideText(msg),
                                        onTapCopy: (data) => Clipboard.setData(
                                            ClipboardData(
                                                text: msg['msgContent']
                                                    ['content'])),
                                        onTapRetract: (data) =>
                                            controller.retractMsg(msg),
                                        msg: msg,
                                        chatPortrait:
                                            controller.chatInfo['portrait'],
                                        chatInfo: controller.chatInfo,
                                        member:
                                            controller.members[msg['fromId']],
                                        onRetryMsg: controller.retryTextMsg,
                                      ),
                                    );
                                  },
                                ),
                                if (controller.isLoading)
                                  const Positioned(
                                    top: 0,
                                    left: 0,
                                    right: 0,
                                    child: Center(
                                      child: Padding(
                                        padding: EdgeInsets.all(8.0),
                                        child: CupertinoActivityIndicator(),
                                      ),
                                    ),
                                  ),
                                // 新消息提示标识 (Req 8.9)
                                _buildNewMessageIndicator(),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    controller.chatInfo['name'] == null &&
                            controller.chatInfo['type'] == 'group'
                        ? ClipRect(
                            child: BackdropFilter(
                              filter: ImageFilter.blur(
                                sigmaX: 20.0,
                                sigmaY: 20.0,
                              ),
                              child: Container(
                                color: theme.panelBackgroundColor
                                    .withOpacity(0.72),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10.0, vertical: 10),
                                child: const Row(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text('该群已解散',
                                        style: TextStyle(
                                            fontSize: 14, color: Colors.grey))
                                  ],
                                ),
                              ),
                            ),
                          )
                        : !controller.isFriend
                            ? ClipRect(
                                child: BackdropFilter(
                                  filter: ImageFilter.blur(
                                    sigmaX: 20.0,
                                    sigmaY: 20.0,
                                  ),
                                  child: Container(
                                    color: theme.panelBackgroundColor
                                        .withOpacity(0.72),
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10.0, vertical: 10),
                                    child: const Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.center,
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Text('Ta已不是好友',
                                            style: TextStyle(
                                                fontSize: 14,
                                                color: Colors.grey))
                                      ],
                                    ),
                                  ),
                                ),
                              )
                            : Obx(() => ClipRect(
                                  child: BackdropFilter(
                                    filter: ImageFilter.blur(
                                      sigmaX: 20.0,
                                      sigmaY: 20.0,
                                    ),
                                    child: Container(
                                      color: theme.panelBackgroundColor
                                          .withOpacity(0.72),
                                      padding: EdgeInsets.only(
                                        left: 10.0,
                                        right: 10.0,
                                        top: 10.0,
                                        bottom: 10.0 +
                                            MediaQuery.of(context)
                                                .padding
                                                .bottom,
                                      ),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                      Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.center,
                                        children: [
                                          controller.isRecording.value
                                              ? _buildIconButton1(
                                                  _inputKeyboardIcon,
                                                  () {
                                                    controller.isRecording
                                                        .value = false;
                                                    WidgetsBinding.instance
                                                        .addPostFrameCallback(
                                                            (_) {
                                                              if (!controller.isFocusNodeDisposed) {
                                                                controller.focusNode.requestFocus();
                                                              }
                                                            });
                                                  },
                                                )
                                              : _buildIconButton1(
                                                  _inputMicIcon,
                                                  () {
                                                    controller.isRecording
                                                        .value = true;
                                                    hidePanel();
                                                  },
                                                ),
                                          const SizedBox(width: 5),
                                          Expanded(
                                            child: AnimatedSwitcher(
                                              duration:
                                                  theme.motionDurationPanel,
                                              switchInCurve:
                                                  theme.motionCurveEnter,
                                              switchOutCurve:
                                                  theme.motionCurveExit,
                                              transitionBuilder:
                                                  (child, animation) {
                                                return FadeTransition(
                                                  opacity: animation,
                                                  child: ScaleTransition(
                                                    scale: Tween<double>(
                                                            begin: 0.95,
                                                            end: 1.0)
                                                        .animate(
                                                            CurvedAnimation(
                                                      parent: animation,
                                                      curve: theme
                                                          .motionCurveEnter,
                                                    )),
                                                    child: child,
                                                  ),
                                                );
                                              },
                                              child:
                                                  controller.isRecording.value
                                                      ? SizedBox(
                                                          key: const ValueKey(
                                                              'voice_record_panel'),
                                                          child: CustomVoiceRecordButton(
                                                              onFinish: controller
                                                                  .onSendVoiceMsg),
                                                        )
                                                      : SizedBox(
                                                          key: const ValueKey(
                                                              'text_input_panel'),
                                                          child: Obx(
                                                            () => AnimatedSize(
                                                              duration: theme
                                                                  .motionDurationPanel,
                                                              curve: theme
                                                                  .motionCurveEnter,
                                                              alignment:
                                                                  Alignment
                                                                      .topCenter,
                                                              child:
                                                                  CustomTextField(
                                                                controller:
                                                                    controller
                                                                        .msgContentController,
                                                                maxLines: 3,
                                                                minLines: 1,
                                                                readOnly:
                                                                    controller
                                                                        .isReadOnly
                                                                        .value,
                                                                hintTextColor: theme
                                                                    .primaryColor,
                                                                hintText: '',
                                                                vertical: 8,
                                                                focusNode:
                                                                    controller
                                                                        .focusNode,
                                                                fillColor:
                                                                    Colors
                                                                        .white,
                                                                borderColor: theme
                                                                    .dividerColor,
                                                                borderRadius: 6,
                                                                onTap: () {
                                                                  controller
                                                                      .isReadOnly
                                                                      .value = false;
                                                                  WidgetsBinding
                                                                      .instance
                                                                      .addPostFrameCallback(
                                                                          (_) =>
                                                                              panelController.updatePanelType(ChatBottomPanelType.keyboard));
                                                                  // 输入框点击时立即滚动到底部
                                                                  controller.scheduleScrollBottom(
                                                                      delayMs:
                                                                          0,
                                                                      animated:
                                                                          false);
                                                                },
                                                                onChanged: (value) => controller
                                                                        .isSend
                                                                        .value =
                                                                    value
                                                                        .trim()
                                                                        .isNotEmpty,
                                                              ),
                                                            ),
                                                          ),
                                                        ),
                                            ),
                                          ),
                                          const SizedBox(width: 5),
                                          if (!controller.isRecording.value)
                                            _buildIconButton1(
                                              _inputEmojiIcon,
                                              () {
                                                controller.isReadOnly.value =
                                                    true;
                                                WidgetsBinding.instance
                                                    .addPostFrameCallback((_) =>
                                                        panelController.updatePanelType(
                                                            ChatBottomPanelType
                                                                .other,
                                                            data:
                                                                PanelType.emoji,
                                                            forceHandleFocus:
                                                                ChatBottomHandleFocus
                                                                    .requestFocus));
                                                // 表情面板打开时立即滚动到底部
                                                controller.scheduleScrollBottom(
                                                    delayMs: 0,
                                                    animated: false);
                                              },
                                            ),
                                          AnimatedSwitcher(
                                            duration: theme.motionDurationPanel,
                                            switchInCurve:
                                                theme.motionCurveEnter,
                                            switchOutCurve:
                                                theme.motionCurveExit,
                                            transitionBuilder: (Widget child,
                                                Animation<double> animation) {
                                              return FadeTransition(
                                                opacity: animation,
                                                child: ScaleTransition(
                                                  scale: Tween<double>(
                                                          begin: 0.90, end: 1.0)
                                                      .animate(CurvedAnimation(
                                                    parent: animation,
                                                    curve:
                                                        theme.motionCurveEnter,
                                                  )),
                                                  child: child,
                                                ),
                                              );
                                            },
                                            child: controller.isSend.value
                                                ? CustomButton(
                                                    key: const ValueKey(
                                                        'send_button'),
                                                    text: '发送',
                                                    onTap:
                                                        controller.sendTextMsg,
                                                    enablePressFeedback: true,
                                                    width: 58,
                                                    textSize: 13,
                                                    height: 34,
                                                    borderRadius: 6,
                                                  )
                                                : _buildIconButton1(
                                                    _inputPlusIcon,
                                                    () => WidgetsBinding
                                                        .instance
                                                        .addPostFrameCallback(
                                                            (_) {
                                                      panelController
                                                          .updatePanelType(
                                                              ChatBottomPanelType
                                                                  .other,
                                                              data: PanelType
                                                                  .tool);
                                                      // 工具面板打开时立即滚动到底部
                                                      controller
                                                          .scheduleScrollBottom(
                                                              delayMs: 0,
                                                              animated: false);
                                                    }),
                                                    key: const ValueKey(
                                                        'tool_button'),
                                                  ),
                                          ),
                                        ],
                                      ),
                                      _buildPanelContainer(),
                                    ],
                                  ),
                                ),
                              ),
                            )),
                  ],
                ),
              ),
              if (!controller.isLoading && !controller.isFriend)
                Container(
                  height: 35,
                  color: Colors.white,
                  decoration: BoxDecoration(
                    border: Border(
                      top: BorderSide(color: theme.dividerColor, width: 1),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Expanded(
                        child: GestureDetector(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                theme.isWechat
                                    ? CupertinoIcons.xmark_shield
                                    : Icons.block_flipped,
                                size: 18,
                              ),
                              const Text('加入黑名单'),
                            ],
                          ),
                        ),
                      ),
                      //竖线
                      const VerticalDivider(
                        width: 1,
                        color: Color(0xFFE5E5E5),
                      ),
                      Expanded(
                        child: GestureDetector(
                          onTap: controller.onTapAddFriend,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                theme.isWechat
                                    ? CupertinoIcons.person_add
                                    : Icons.person_add_alt_1_outlined,
                                size: 18,
                              ),
                              const Text('添加为好友'),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              GetBuilder<ChatFrameLogic>(
                id: const Key('chat_frame'),
                builder: (controller) {
                  if (!controller.isVideoCompressing.value) {
                    return const SizedBox.shrink();
                  }

                  final percent = (controller.videoCompressProgress.value * 100)
                      .clamp(0, 100)
                      .toStringAsFixed(0);

                  return Positioned.fill(
                    child: Container(
                      color: Colors.black.withOpacity(0.45),
                      alignment: Alignment.center,
                      child: Container(
                        width: 260,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text(
                              '正在压缩视频',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 12),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: LinearProgressIndicator(
                                minHeight: 8,
                                value: controller.videoCompressProgress.value
                                    .clamp(0.0, 1.0),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '$percent%',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 13,
                                color: Colors.black54,
                              ),
                            ),
                            const SizedBox(height: 12),
                            CustomButton(
                              text: '取消压缩',
                              type: 'minor',
                              height: 36,
                              onTap: controller.cancelVideoCompress,
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
        ),
      );

  @override
  void close(BuildContext context) {
    super.close(context);
    WidgetsBinding.instance.removeObserver(this);
  }
}
