import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:linyu_mobile/main.dart';
import 'package:linyu_mobile/pages/chat_list/index.dart';
import 'package:linyu_mobile/pages/chat_list/logic.dart';
import 'package:linyu_mobile/pages/chat_frame/index.dart';
import 'package:linyu_mobile/pages/chat_frame/logic.dart';
import 'package:linyu_mobile/pages/contacts/index.dart';
import 'package:linyu_mobile/pages/contacts/logic.dart';
import 'package:linyu_mobile/pages/navigation/index.dart';
import 'package:linyu_mobile/pages/navigation/logic.dart';
import 'package:linyu_mobile/services/account_balance_service.dart';
import 'package:linyu_mobile/utils/getx_config/global_data.dart';
import 'package:linyu_mobile/utils/getx_config/global_theme_config.dart';
import 'package:linyu_mobile/utils/web_socket.dart';

class _TestNavigationLogic extends NavigationLogic {
  @override
  // ignore: must_call_super
  void onInit() {}

  @override
  void onClose() {}
}

class _TestContactsLogic extends ContactsLogic {
  @override
  void init() {
    tabs = ['我的群聊', '我的好友', '好友通知'];
    selectedIndex = 1;
    currentUserId = '';
    friendList = [];
    chatGroupList = [];
    notifyFriendList = [];
    friendSearchList = [];
    groupSearchList = [];
    update([const Key('contacts')]);
  }

  @override
  // ignore: must_call_super
  void onInit() {}

  @override
  void onSearch(String searchInfo) {
    final value = searchInfo.trim();
    if (value.isEmpty) {
      friendSearchList = [];
      groupSearchList = [];
      update([const Key('contacts')]);
      return;
    }
    friendSearchList = [];
    groupSearchList = [];
    update([const Key('contacts')]);
  }

  @override
  void onClose() {}
}

class _TestChatListLogic extends ChatListLogic {
  @override
  // ignore: must_call_super
  void onInit() {}

  @override
  void onGetChatList() {
    topList = [];
    otherList = [];
    friendSearchList = [];
    groupSearchList = [];
    update([const Key('chat_list')]);
  }

  @override
  void onSearch(String searchInfo) {
    final value = searchInfo.trim();
    if (value.isEmpty) {
      topList = [];
      otherList = [];
      friendSearchList = [];
      groupSearchList = [];
      update([const Key('chat_list')]);
      return;
    }
    topList = [];
    otherList = [];
    friendSearchList = [];
    groupSearchList = [];
    update([const Key('chat_list')]);
  }

  @override
  void onClose() {}
}

class _TestChatFrameLogic extends ChatFrameLogic {
  @override
  // ignore: must_call_super
  void onInit() {
    chatInfo = {
      'id': 'chat_test',
      'fromId': 'friend_1',
      'type': 'user',
      'name': '测试好友',
      'portrait': '',
      'chatBackground': '',
    };
    hasMore = false;
    isLoading = false;
    msgList = [];
    isFriend = true;
    isRecording.value = false;
    isReadOnly.value = false;
    isSend.value = false;
    update([const Key('chat_frame')]);
  }

  @override
  void onReady() {}

  @override
  void sendTextMsg() {}

  @override
  void onClose() {
    msgContentController.dispose();
    focusNode.dispose();
    scrollController.dispose();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    Get.reset();
    SharedPreferences.setMockInitialValues({
      'themeMode': 'wechat',
    });
    final prefs = await SharedPreferences.getInstance();
    Get.put<SharedPreferences>(prefs, permanent: true);
    Get.put<GlobalThemeConfig>(GlobalThemeConfig(), permanent: true);
    Get.put<GlobalData>(GlobalData(), permanent: true);
    Get.put<WebSocketUtil>(WebSocketUtil(), permanent: true);
    Get.put<AccountBalanceService>(AccountBalanceService(), permanent: true);
  });

  tearDown(() {
    Get.reset();
  });

  testWidgets('登录页基础渲染 smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp(initialRoute: '/login'));
    await tester.pumpAndSettle();

    expect(find.text('欢迎使用，林语'), findsOneWidget);
    expect(find.text('立即登录'), findsOneWidget);
    expect(find.text('立即注册'), findsOneWidget);
    expect(find.text('忘记密码?'), findsOneWidget);
  });

  testWidgets('导航页底部栏渲染 smoke test', (WidgetTester tester) async {
    if (!Get.isRegistered<NavigationLogic>()) {
      Get.put<NavigationLogic>(_TestNavigationLogic(), permanent: true);
    }

    await tester.pumpWidget(
      GetMaterialApp(
        home: NavigationPage(
          key: const Key('main_nav_test'),
          pages: const [
            SizedBox(),
            SizedBox(),
            SizedBox(),
            SizedBox(),
          ],
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(BottomNavigationBar), findsOneWidget);
    expect(find.text('微信'), findsOneWidget);
    expect(find.text('通讯录'), findsOneWidget);
    expect(find.text('发现'), findsOneWidget);
    expect(find.text('我'), findsOneWidget);
  });

  testWidgets('通讯录搜索空态渲染 smoke test', (WidgetTester tester) async {
    if (!Get.isRegistered<ContactsLogic>()) {
      Get.put<ContactsLogic>(_TestContactsLogic(), permanent: true);
    }

    await tester.pumpWidget(
      GetMaterialApp(
        home: ContactsPage(key: const Key('contacts')),
      ),
    );
    await tester.pump();

    expect(find.text('暂无联系人'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'zzz_no_result');
    await tester.pump();

    expect(find.text('未找到联系人或群聊'), findsOneWidget);
  });

  testWidgets('聊天列表空态与分组标题渲染 smoke test', (WidgetTester tester) async {
    if (!Get.isRegistered<ChatListLogic>()) {
      Get.put<ChatListLogic>(_TestChatListLogic(), permanent: true);
    }

    await tester.pumpWidget(
      GetMaterialApp(
        home: ChatListPage(key: const Key('chat_list')),
      ),
    );
    await tester.pump();

    expect(find.text('暂无聊天消息'), findsOneWidget);

    final chatData = {
      'id': 'chat_1',
      'portrait': '',
      'remark': '测试好友',
      'name': '测试好友',
      'type': 'user',
      'updateTime': DateTime.now().millisecondsSinceEpoch,
      'lastMsgContent': {'type': 'text', 'content': 'hello'},
      'isTop': true,
      'unreadNum': 0,
    };

    final chatLogic = Get.find<ChatListLogic>();
    chatLogic.topList = [chatData];
    chatLogic.otherList = [];
    chatLogic.friendSearchList = [];
    chatLogic.groupSearchList = [];
    chatLogic.update([const Key('chat_list')]);
    await tester.pump();

    expect(find.text('置顶'), findsOneWidget);
    expect(find.text('测试好友'), findsOneWidget);
    expect(find.text('hello'), findsOneWidget);
  });

  testWidgets('聊天列表搜索无结果空态 smoke test', (WidgetTester tester) async {
    if (!Get.isRegistered<ChatListLogic>()) {
      Get.put<ChatListLogic>(_TestChatListLogic(), permanent: true);
    }

    await tester.pumpWidget(
      GetMaterialApp(
        home: ChatListPage(key: const Key('chat_list')),
      ),
    );
    await tester.pump();

    final searchFinder = find.byIcon(Icons.search);
    if (searchFinder.evaluate().isNotEmpty) {
      await tester.tap(searchFinder);
    } else {
      await tester.tap(find.byIcon(CupertinoIcons.search));
    }
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, 'zzz_no_result');
    await tester.pump();

    expect(find.text('未找到联系人或群聊'), findsOneWidget);
  });

  testWidgets('聊天详情顶部边界文案与输入区按钮切换 smoke test', (WidgetTester tester) async {
    if (!Get.isRegistered<ChatFrameLogic>()) {
      Get.put<ChatFrameLogic>(_TestChatFrameLogic(), permanent: true);
    }

    await tester.pumpWidget(
      GetMaterialApp(
        home: ChatFramePage(key: const Key('chat_frame_page')),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('没有更多消息'), findsOneWidget);
    expect(find.byKey(const ValueKey('tool_button')), findsOneWidget);
    expect(find.byKey(const ValueKey('send_button')), findsNothing);

    await tester.enterText(find.byType(TextField).first, 'hello');
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('send_button')), findsOneWidget);
    expect(find.byKey(const ValueKey('tool_button')), findsNothing);

    await tester.enterText(find.byType(TextField).first, '');
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('tool_button')), findsOneWidget);
    expect(find.byKey(const ValueKey('send_button')), findsNothing);
  });

  // ===== 新增测试：主题切换 =====

  testWidgets('主题切换功能验证', (WidgetTester tester) async {
    final theme = Get.find<GlobalThemeConfig>();

    // 初始为 wechat 主题
    expect(theme.isWechat, isTrue);
    expect(theme.primaryColor, const Color(0xFF07C160));
    expect(theme.chatBubbleSent, const Color(0xFF95EC69));
    expect(theme.backgroundColor, const Color(0xFFEDEDED));

    // 切换到 blue 主题
    theme.changeThemeMode('blue');
    expect(theme.isWechat, isFalse);
    expect(theme.primaryColor, const Color(0xFF4C9BFF));
    expect(theme.chatBubbleSent, const Color(0xFF4C9BFF));
    expect(theme.backgroundColor, const Color(0xFFF9FBFF));

    // 切换到 pink 主题
    theme.changeThemeMode('pink');
    expect(theme.primaryColor, const Color(0xFFFFA0CF));

    // 切换回 wechat 主题
    theme.changeThemeMode('wechat');
    expect(theme.isWechat, isTrue);
    expect(theme.primaryColor, const Color(0xFF07C160));

    // 无效主题名回退到 blue
    theme.changeThemeMode('invalid');
    expect(theme.themeMode.value, 'blue');
    expect(theme.primaryColor, const Color(0xFF4C9BFF));

    // 恢复 wechat 以免影响后续测试
    theme.changeThemeMode('wechat');
  });

  testWidgets('主题 Token 完整性验证', (WidgetTester tester) async {
    final theme = Get.find<GlobalThemeConfig>();
    theme.changeThemeMode('wechat');

    // 颜色 Token
    expect(theme.dividerColor, const Color(0xFFE5E5E5));
    expect(theme.chatBubbleReceived, const Color(0xFFFFFFFF));
    expect(theme.chatBubbleSentTextColor, const Color(0xFF1F1F1F));
    expect(theme.panelBackgroundColor, const Color(0xFFF7F7F7));
    expect(theme.searchBarColor, const Color(0xFFFFFFFF));

    // 尺寸 Token
    expect(theme.chatBubbleRadius, 6.0);
    expect(theme.searchBoxRadius, 6.0);
    expect(theme.popupMenuRadius, 8.0);
    expect(theme.cardRadius, 8.0);

    // 字号 Token
    expect(theme.titleLargeFontSize, 17.0);
    expect(theme.bodyFontSize, 14.0);
    expect(theme.captionFontSize, 12.0);

    // 动效 Token
    expect(theme.motionDurationFast, const Duration(milliseconds: 160));
    expect(theme.motionDurationMedium, const Duration(milliseconds: 220));
    expect(theme.motionDurationPanel, const Duration(milliseconds: 200));

    // 语音气泡 Token
    expect(theme.voiceBubbleMinWidth, 80.0);
    expect(theme.voiceBubbleMaxWidth, 200.0);
    expect(theme.voiceBubbleWidthPerSecond, 4.0);

    // 头像圆角 Token
    expect(theme.avatarRadiusFor(50), closeTo(8.0, 0.1));
    expect(theme.avatarRadiusFor(30), closeTo(4.8, 0.1));

    // blue 主题对比
    theme.changeThemeMode('blue');
    expect(theme.chatBubbleRadius, 10.0);
    expect(theme.cardRadius, 10.0);
    expect(theme.avatarRadiusFor(50), 25.0); // 圆形

    theme.changeThemeMode('wechat');
  });

  testWidgets('主题持久化验证', (WidgetTester tester) async {
    final theme = Get.find<GlobalThemeConfig>();

    // 切换主题
    theme.changeThemeMode('pink');
    await tester.pump();

    // 验证 SharedPreferences 已保存
    final prefs = Get.find<SharedPreferences>();
    // 等待异步保存完成
    await tester.pump(const Duration(milliseconds: 100));
    expect(prefs.getString('themeMode'), 'pink');

    // 恢复
    theme.changeThemeMode('wechat');
    await tester.pump(const Duration(milliseconds: 100));
    expect(prefs.getString('themeMode'), 'wechat');
  });
}
