import 'package:flutter/material.dart';
import 'package:linyu_mobile/components/custom_label_value_button/index.dart';
import 'package:linyu_mobile/components/custom_portrait/index.dart';
import 'package:linyu_mobile/utils/getx_config/config.dart';

import 'logic.dart';

class ChatSettingPage extends CustomView<ChatSettingLogic> {
  ChatSettingPage({super.key});

  @override
  Widget buildView(BuildContext context) => Scaffold(
        backgroundColor: theme.backgroundColor,
        appBar: AppBar(
          title: Text(
            '聊天设置',
            style: TextStyle(fontSize: theme.titleFontSize),
          ),
          centerTitle: true,
          backgroundColor: theme.backgroundColor,
        ),
        body: Padding(
          padding: EdgeInsets.symmetric(
              horizontal: theme.pageHorizontalPadding + 4),
          child: ListView(
            children: [
              SizedBox(
                child: CustomLabelValueButton(
                  iconShowCenter: true,
                  onTap: controller.goToChatDetailPage,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      CustomPortrait(
                        url: controller.chatInfo['portrait'],
                        size: 50,
                      ),
                      const SizedBox(width: 10),
                      SizedBox(
                        width: 85.5,
                        height: 20,
                        child: Text(
                          controller.chatInfo['name'],
                          style: TextStyle(
                              fontSize: theme.bodyFontSize,
                              color: Colors.black87),
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(theme.cardRadius),
                ),
                child: Row(
                  children: [
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '设为置顶',
                        style: TextStyle(
                            fontSize: theme.bodyFontSize + 2,
                            color: Colors.black87),
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                    ),
                    SizedBox(
                      child: Switch(
                        trackOutlineColor: WidgetStateColor.transparent,
                        activeTrackColor: theme.primaryColor,
                        inactiveThumbColor: Colors.white,
                        value: controller.isTop,
                        onChanged: controller.onSetChatTop,
                      ),
                    ),
                    const SizedBox(width: 5),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                child: CustomLabelValueButton(
                  onTap: controller.selectPicture,
                  child: Text(
                    '设置当前聊天背景',
                    style: TextStyle(
                        fontSize: theme.bodyFontSize + 2,
                        color: Colors.black87),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
}
