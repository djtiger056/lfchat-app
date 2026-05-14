import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:linyu_mobile/components/app_bar_title/index.dart';
import 'package:linyu_mobile/components/custom_image_group/index.dart';
import 'package:linyu_mobile/components/custom_portrait/index.dart';
import 'package:linyu_mobile/components/custom_text_button/index.dart';
import 'package:linyu_mobile/utils/string.dart';
import 'package:linyu_mobile/utils/date.dart';
import 'package:linyu_mobile/utils/getx_config/config.dart';

import 'logic.dart';

class TalkPage extends CustomWidget<TalkLogic> {
  TalkPage({super.key});

  @override
  Widget buildWidget(BuildContext context) {
    final pageTitle = StringUtil.isNotNullOrEmpty(controller.title)
        ? controller.title
        : (theme.isWechat ? '朋友圈' : '说说');
    return Scaffold(
      backgroundColor: theme.backgroundColor,
      appBar: AppBar(
        centerTitle: true,
        title: AppBarTitle(pageTitle),
        backgroundColor: theme.backgroundColor,
        actions: [
          if (StringUtil.isNullOrEmpty(controller.targetUserId))
            CustomTextButton('发表',
                onTap: () => Get.toNamed('/talk_create'),
                padding:
                    const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                fontSize: 14),
        ],
      ),
      body: Padding(
        padding: EdgeInsets.symmetric(horizontal: theme.isWechat ? 0 : 16.0),
        child: RefreshIndicator(
          onRefresh: controller.refreshData,
          color: theme.primaryColor,
          child: ListView.builder(
            controller: controller.scrollController,
            itemCount: controller.talkList.length + 1,
            itemBuilder: (context, index) {
              if (index < controller.talkList.length) {
                return _buildTalkItem(context, controller.talkList[index]);
              } else {
                return _buildFooter();
              }
            },
          ),
        ),
      ),
    );
  }

  Widget _buildFooter() {
    if (controller.isLoading) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Center(
          child: SizedBox(
            width: 30.0,
            height: 30.0,
            child: CircularProgressIndicator(
              strokeWidth: 4,
              color: theme.primaryColor,
            ),
          ),
        ),
      );
    } else if (!controller.hasMore) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 30),
        child: Center(
          child: Text(
            '没有更多内容了~',
            style: TextStyle(color: Colors.grey[600], fontSize: 12),
          ),
        ),
      );
    }
    return const SizedBox.shrink();
  }

  Widget _buildTalkItem(context, dynamic talk) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10.0),
      child: Material(
        borderRadius: BorderRadius.zero,
        color: Colors.white,
        child: InkWell(
          onTap: () => Get.toNamed('/talk_details',
              arguments: {'talkId': talk['talkId']}),
          borderRadius: BorderRadius.zero,
          splashColor: theme.primaryColor.withOpacity(0.08),
          highlightColor: theme.primaryColor.withOpacity(0.04),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 12.0),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: theme.dividerColor,
                  width: 1,
                ),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CustomPortrait(url: talk['portrait'] ?? ''),
                      const SizedBox(width: 10),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            talk['remark'] ?? talk['name'],
                            style: const TextStyle(
                                fontWeight: FontWeight.w500, fontSize: 15),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            DateUtil.formatTime(talk['time']),
                            style: TextStyle(
                                fontSize: 12, color: Colors.grey[600]),
                          )
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 8.0),
                    decoration: BoxDecoration(
                      border: Border(
                        top: BorderSide(color: theme.dividerColor, width: 1.0),
                        bottom:
                            BorderSide(color: theme.dividerColor, width: 1.0),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          talk['content']['text'] ?? '',
                          style: const TextStyle(fontSize: 14, height: 1.4),
                        ),
                        CustomImageGroup(
                            imagesList: talk['content']['img'] ?? [],
                            userId: talk['userId']),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Text("点赞（${talk['likeNum'] ?? 0}）",
                              style: const TextStyle(
                                  fontSize: 12, color: Color(0xFF666666))),
                          const SizedBox(width: 4),
                          Text("评论（${talk['commentNum'] ?? 0}）",
                              style: const TextStyle(
                                  fontSize: 12, color: Color(0xFF666666))),
                        ],
                      ),
                      if (controller.currentUserId == talk['userId'])
                        CustomTextButton('删除',
                            textColor: theme.errorColor,
                            onTap: () => controller.handlerDeleteTalkTip(
                                context, talk['talkId'])),
                    ],
                  ),
                  const SizedBox(height: 6),
                  CustomTextButton(
                    '查看更多内容',
                    onTap: () => Get.toNamed('/talk_details',
                        arguments: {'talkId': talk['talkId']}),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
