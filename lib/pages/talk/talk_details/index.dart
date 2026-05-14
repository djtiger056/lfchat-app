import 'package:flutter/material.dart';
import 'package:linyu_mobile/components/app_bar_title/index.dart';
import 'package:linyu_mobile/components/custom_image_group/index.dart';
import 'package:linyu_mobile/components/custom_portrait/index.dart';
import 'package:linyu_mobile/components/custom_text_button/index.dart';
import 'package:linyu_mobile/utils/date.dart';
import 'package:linyu_mobile/utils/getx_config/config.dart';

import 'logic.dart';

class TalkDetailsPage extends CustomWidget<TalkDetailsLogic> {
  TalkDetailsPage({super.key});

  @override
  Widget buildWidget(BuildContext context) {
    return Scaffold(
      backgroundColor: theme.backgroundColor,
      appBar: AppBar(
        centerTitle: true,
        title: const AppBarTitle('说说详情'),
        backgroundColor: theme.backgroundColor,
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    color: Colors.white,
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CustomPortrait(
                                url:
                                    controller.talkDetails['portrait'] ?? ''),
                            const SizedBox(width: 10),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  controller.talkDetails['remark'] ??
                                      controller.talkDetails['name'] ??
                                      '',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w500,
                                      fontSize: 15),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  DateUtil.formatTime(
                                      controller.talkDetails['time']),
                                  style: TextStyle(
                                      fontSize: 12, color: Colors.grey[600]),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(vertical: 8.0),
                          decoration: BoxDecoration(
                            border: Border(
                              top: BorderSide(
                                  color: theme.dividerColor, width: 1.0),
                              bottom: BorderSide(
                                  color: theme.dividerColor, width: 1.0),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                controller.talkDetails['content']?['text'] ??
                                    '',
                                style:
                                    const TextStyle(fontSize: 14, height: 1.4),
                              ),
                              CustomImageGroup(
                                  imagesList: controller.talkDetails['content']
                                          ?['img'] ??
                                      [],
                                  userId:
                                      controller.talkDetails['userId'] ?? ''),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                GestureDetector(
                                  onTap:
                                      controller.onCreateOrDeleteTalkLike,
                                  child: Row(
                                    children: [
                                      Icon(
                                        controller.isLiked
                                            ? Icons.favorite
                                            : Icons.favorite_border,
                                        size: 18,
                                        color: controller.isLiked
                                            ? Colors.red
                                            : Colors.grey,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        '${controller.talkLikeList.length}',
                                        style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey[600]),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Row(
                                  children: [
                                    Icon(Icons.comment,
                                        size: 18, color: Colors.grey[600]),
                                    const SizedBox(width: 4),
                                    Text(
                                      '${controller.talkCommentList.length}',
                                      style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey[600]),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            if (controller.currentUserId ==
                                controller.talkDetails['userId'])
                              CustomTextButton('删除',
                                  textColor: theme.errorColor,
                                  onTap: () =>
                                      controller.handlerDeleteTalkTip(
                                          context)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  // 点赞列表
                  if (controller.talkLikeList.isNotEmpty)
                    Container(
                      color: Colors.white,
                      margin: const EdgeInsets.only(top: 10),
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('点赞',
                              style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: theme.primaryColor)),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: controller.talkLikeList
                                .map((like) => Row(
                                      mainAxisSize: MainAxisSize.min,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.center,
                                      children: [
                                        CustomPortrait(
                                          url: like['portrait'] ?? '',
                                          size: 16,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          like['remark'] ?? like['name'] ?? '',
                                          style: const TextStyle(fontSize: 12),
                                        ),
                                      ],
                                    ))
                                .toList(),
                          ),
                        ],
                      ),
                    ),
                  // 评论列表
                  if (controller.talkCommentList.isNotEmpty)
                    Container(
                      color: Colors.white,
                      margin: const EdgeInsets.only(top: 10),
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('评论',
                              style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: theme.primaryColor)),
                          const SizedBox(height: 8),
                          ...controller.talkCommentList.map((comment) =>
                              _buildCommentItem(context, comment)),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
          Container(
            color: theme.backgroundColor,
            padding: const EdgeInsets.all(8.0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: controller.commentController,
                    focusNode: controller.commentFocusNode,
                    decoration: InputDecoration(
                      hintText: '写评论...',
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      border: OutlineInputBorder(
                        borderRadius:
                            BorderRadius.circular(theme.searchBoxRadius),
                        borderSide: BorderSide(color: theme.dividerColor),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius:
                            BorderRadius.circular(theme.searchBoxRadius),
                        borderSide: BorderSide(color: theme.dividerColor),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius:
                            BorderRadius.circular(theme.searchBoxRadius),
                        borderSide: BorderSide(color: theme.primaryColor),
                      ),
                      filled: true,
                      fillColor: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: controller.onCreateTalkComment,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: theme.primaryColor,
                      borderRadius:
                          BorderRadius.circular(theme.searchBoxRadius),
                    ),
                    child: const Text(
                      '发送',
                      style: TextStyle(color: Colors.white, fontSize: 14),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCommentItem(BuildContext context, dynamic comment) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: theme.dividerColor,
            width: 1,
          ),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CustomPortrait(
            url: comment['portrait'] ?? '',
            size: 30,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      comment['remark'] ?? comment['name'] ?? '',
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: theme.primaryColor),
                    ),
                    Text(
                      DateUtil.formatTime(comment['createTime']),
                      style: TextStyle(fontSize: 10, color: Colors.grey[500]),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  comment['content'] ?? '',
                  style: const TextStyle(fontSize: 14),
                ),
                if (controller.currentUserId == comment['userId'])
                  Align(
                    alignment: Alignment.centerRight,
                    child: CustomTextButton(
                      '删除',
                      fontSize: 12,
                      textColor: theme.errorColor,
                      onTap: () => controller
                          .onDeleteTalkComment(comment['talkCommentId']),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
