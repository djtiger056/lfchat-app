import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:linyu_mobile/components/custom_portrait/index.dart';
import 'package:linyu_mobile/utils/getx_config/config.dart';

import 'logic.dart';

class MinePage extends CustomWidget<MineLogic> {
  MinePage({super.key});

  @override
  void init(BuildContext context) {
    super.init(context);
    controller.init();
  }

  @override
  Widget buildWidget(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          child: Column(
            children: [
              // 顶部标题
              const Padding(
                padding: EdgeInsets.only(top: 16, bottom: 8),
                child: Text(
                  '个人中心',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1A2233),
                  ),
                ),
              ),
              // 个人信息头部卡片
              _buildProfileCard(),
              const SizedBox(height: 12),
              // 主要功能区
              _buildSectionCard(
                children: [
                  _buildMenuItem(
                    icon: CupertinoIcons.chat_bubble_2,
                    title: '我的说说',
                    onTap: () => Get.toNamed('/talk', arguments: {
                      'userId': globalData.currentUserId,
                      'title': '我的说说'
                    }),
                  ),
                  _buildDivider(),
                  _buildMenuItem(
                    icon: CupertinoIcons.bell,
                    title: '系统通知',
                    onTap: () => Get.toNamed('/system_notify'),
                  ),
                  _buildDivider(),
                  _buildMenuItem(
                    icon: CupertinoIcons.money_dollar_circle,
                    title: '账户余额',
                    onTap: () => Get.toNamed('/wallet'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              // 设置功能区
              _buildSectionCard(
                children: [
                  _buildMenuItem(
                    icon: CupertinoIcons.lock_shield,
                    title: '修改密码',
                    onTap: () => Get.toNamed('/update_password'),
                  ),
                  _buildDivider(),
                  _buildMenuItem(
                    icon: CupertinoIcons.info_circle,
                    title: '关于我们',
                    onTap: () => Get.toNamed('/about'),
                  ),
                  _buildDivider(),
                  _buildMenuItem(
                    icon: CupertinoIcons.settings,
                    title: '设置',
                    onTap: () => Get.toNamed('/network_config'),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              // 底部操作按钮
              _buildActionButtons(),
              // 底部留白
              const SizedBox(height: 120),
            ],
          ),
        ),
      ),
    );
  }

  /// 个人信息卡片
  Widget _buildProfileCard() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 16,
            offset: const Offset(0, 4),
            spreadRadius: 0,
          ),
        ],
      ),
      child: Row(
        children: [
          // 头像
          GestureDetector(
            onTap: () => Get.toNamed('/edit_mine'),
            child: Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: const Color(0xFFF0F2F5),
                  width: 1.5,
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(13),
                child: CustomPortrait(
                  url: controller.currentUserInfo['portrait'] ?? '',
                  size: 60,
                  radius: 13,
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          // 用户信息
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  controller.currentUserInfo['name'] ?? '',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1A2233),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '账号：${controller.currentUserInfo['account'] ?? ''}',
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFF8E99A4),
                  ),
                ),
              ],
            ),
          ),
          // 二维码/换头像按钮
          GestureDetector(
            onTap: () => Get.toNamed('/mine_qr_code'),
            child: Column(
              children: [
                Icon(
                  CupertinoIcons.qrcode_viewfinder,
                  size: 24,
                  color: const Color(0xFF4C9BFF),
                ),
                const SizedBox(height: 4),
                const Text(
                  '换头像',
                  style: TextStyle(
                    fontSize: 10,
                    color: Color(0xFF8E99A4),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// 功能区卡片容器
  Widget _buildSectionCard({required List<Widget> children}) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 16,
            offset: const Offset(0, 4),
            spreadRadius: 0,
          ),
        ],
      ),
      child: Column(children: children),
    );
  }

  /// 菜单项 - 无图标背景色，直接显示图标
  Widget _buildMenuItem({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Row(
            children: [
              // 图标 - 无背景
              Icon(
                icon,
                size: 22,
                color: const Color(0xFF3D4A5C),
              ),
              const SizedBox(width: 14),
              // 标题
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w400,
                    color: Color(0xFF1A2233),
                  ),
                ),
              ),
              // 箭头
              const Icon(
                CupertinoIcons.chevron_right,
                size: 14,
                color: Color(0xFFBFC6D0),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 分割线
  Widget _buildDivider() {
    return Padding(
      padding: const EdgeInsets.only(left: 56, right: 20),
      child: Container(
        height: 0.5,
        color: const Color(0xFFF0F2F5),
      ),
    );
  }

  /// 底部操作按钮
  Widget _buildActionButtons() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 16,
              offset: const Offset(0, 4),
              spreadRadius: 0,
            ),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: _buildActionButton(
                title: '切换账号',
                color: const Color(0xFF4C9BFF),
                onTap: controller.handlerSwitchAccount,
              ),
            ),
            Container(width: 0.5, height: 44, color: const Color(0xFFF0F2F5)),
            Expanded(
              child: _buildActionButton(
                title: '退出登录',
                color: const Color(0xFFFF6B6B),
                onTap: controller.handlerLogout,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 单个操作按钮
  Widget _buildActionButton({
    required String title,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          height: 50,
          alignment: Alignment.center,
          child: Text(
            title,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: color,
            ),
          ),
        ),
      ),
    );
  }
}
