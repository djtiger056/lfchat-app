import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:linyu_mobile/components/custom_button/index.dart';
import 'package:linyu_mobile/components/custom_shadow_text/index.dart';
import 'package:linyu_mobile/components/custom_text_field/index.dart';
import 'package:linyu_mobile/design_system/glass/glass_parameters.dart';
import 'package:linyu_mobile/design_system/glass/glass_wrapper.dart';
import 'package:linyu_mobile/pages/login/logic.dart';
import 'package:linyu_mobile/utils/getx_config/config.dart';
import 'package:linyu_mobile/utils/getx_config/global_theme_config.dart';

class LoginPage extends CustomWidget<LoginPageLogic> {
  LoginPage({super.key});

  final usernameController = TextEditingController();
  final passwordController = TextEditingController();

  @override
  Widget buildWidget(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: _LoginPageBody(
        theme: theme,
        controller: controller,
        usernameController: usernameController,
        passwordController: passwordController,
      ),
    );
  }

  @override
  void close(BuildContext context) {
    super.close(context);
    usernameController.dispose();
    passwordController.dispose();
  }
}

/// 登录页面主体 - StatefulWidget 以支持动画控制器
class _LoginPageBody extends StatefulWidget {
  final GlobalThemeConfig theme;
  final LoginPageLogic controller;
  final TextEditingController usernameController;
  final TextEditingController passwordController;

  const _LoginPageBody({
    required this.theme,
    required this.controller,
    required this.usernameController,
    required this.passwordController,
  });

  @override
  State<_LoginPageBody> createState() => _LoginPageBodyState();
}

class _LoginPageBodyState extends State<_LoginPageBody>
    with TickerProviderStateMixin {
  /// 交错入场动画控制器
  late final AnimationController _staggerController;

  /// Logo 入场动画
  late final Animation<double> _logoAnimation;

  /// 标题入场动画
  late final Animation<double> _titleAnimation;

  /// 表单入场动画
  late final Animation<double> _formAnimation;

  /// 抖动动画控制器
  late final AnimationController _shakeController;

  /// 抖动动画
  late final Animation<double> _shakeAnimation;

  /// 登录按钮加载缩放动画控制器
  late final AnimationController _loadingScaleController;

  /// 登录按钮缩放动画
  late final Animation<double> _loadingScaleAnimation;

  GlobalThemeConfig get theme => widget.theme;
  LoginPageLogic get controller => widget.controller;

  @override
  void initState() {
    super.initState();
    _initStaggerAnimation();
    _initShakeAnimation();
    _initLoadingAnimation();

    // 启动交错入场动画
    _staggerController.forward();

    // 监听抖动触发
    ever(controller.shakeTriggered, (bool triggered) {
      if (triggered) {
        _shakeController.forward(from: 0.0);
      }
    });

    // 监听加载状态
    ever(controller.isLoading, (bool loading) {
      if (loading) {
        _loadingScaleController.forward();
      } else {
        _loadingScaleController.reverse();
      }
    });
  }

  /// 初始化交错入场动画（Req 6.2）
  /// Logo→标题→表单，总时长 ≤1200ms，间隔 120ms
  void _initStaggerAnimation() {
    _staggerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    // Logo: 0ms - 500ms (fade + slide)
    _logoAnimation = CurvedAnimation(
      parent: _staggerController,
      curve: const Interval(0.0, 0.42, curve: Curves.easeOut),
    );

    // 标题: 120ms - 620ms (fade + slide)
    _titleAnimation = CurvedAnimation(
      parent: _staggerController,
      curve: const Interval(0.10, 0.52, curve: Curves.easeOut),
    );

    // 表单: 240ms - 1000ms (fade + slide)
    _formAnimation = CurvedAnimation(
      parent: _staggerController,
      curve: const Interval(0.20, 0.83, curve: Curves.easeOut),
    );
  }

  /// 初始化抖动动画（Req 6.5）
  /// 幅度 4-6px，时长 300-400ms
  void _initShakeAnimation() {
    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );

    _shakeAnimation = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0, end: -5), weight: 1),
      TweenSequenceItem(tween: Tween(begin: -5, end: 5), weight: 2),
      TweenSequenceItem(tween: Tween(begin: 5, end: -4), weight: 2),
      TweenSequenceItem(tween: Tween(begin: -4, end: 4), weight: 2),
      TweenSequenceItem(tween: Tween(begin: 4, end: -2), weight: 2),
      TweenSequenceItem(tween: Tween(begin: -2, end: 0), weight: 1),
    ]).animate(CurvedAnimation(
      parent: _shakeController,
      curve: Curves.easeInOut,
    ));
  }

  /// 初始化登录按钮加载动画（Req 6.4）
  /// 缩放至 90%
  void _initLoadingAnimation() {
    _loadingScaleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );

    _loadingScaleAnimation = Tween<double>(begin: 1.0, end: 0.9).animate(
      CurvedAnimation(
        parent: _loadingScaleController,
        curve: Curves.easeInOut,
      ),
    );
  }

  @override
  void dispose() {
    _staggerController.dispose();
    _shakeController.dispose();
    _loadingScaleController.dispose();
    super.dispose();
  }

  /// 获取渐变背景颜色（Req 6.1, 6.6）
  List<Color> _getGradientColors() {
    if (theme.isDarkMode.value) {
      // 深色模式渐变背景
      return [
        const Color(0xFF1A1A2E),
        const Color(0xFF16213E),
        const Color(0xFF0F3460),
        const Color(0xFF1A1A2E),
      ];
    }
    return [
      theme.minorColor,
      theme.primaryColor.withOpacity(0.1),
      const Color(0xFFFFFFFF),
      const Color(0xFFF8FAFF),
    ];
  }

  /// 获取玻璃卡片配置（Req 6.1, 6.6）
  GlassConfig _getGlassConfig() {
    if (theme.isDarkMode.value) {
      // 深色模式：透明度 30%-50%，模糊 12-16px
      return GlassConfig(
        blurSigma: 14.0,
        backgroundOpacity: 0.35,
        borderWidth: 1.0,
        borderRadius: BorderRadius.circular(20),
        tintColor: Colors.white.withOpacity(0.05),
      );
    }
    // 亮色模式：模糊 8-12px，透明度 50%-70%
    return GlassConfig(
      blurSigma: 10.0,
      backgroundOpacity: 0.40,
      borderWidth: 1.0,
      borderRadius: BorderRadius.circular(20),
      tintColor: Colors.white,
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;

    return Obx(() => Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: _getGradientColors(),
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
          child: SafeArea(
            child: SingleChildScrollView(
              child: SizedBox(
                height: screenHeight -
                    MediaQuery.of(context).padding.top -
                    MediaQuery.of(context).padding.bottom,
                child: Column(
                  children: [
                    const SizedBox(height: 40.0),
                    // Logo + 标题区域（带交错入场动画）
                    _buildHeader(context),
                    const SizedBox(height: 20.0),
                    // 表单区域（液态玻璃卡片 + 抖动动画）
                    _buildFormCard(context),
                  ],
                ),
              ),
            ),
          ),
        ));
  }

  /// 构建头部区域（Logo + 标题）
  Widget _buildHeader(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // 标题文字（交错入场）
          Expanded(
            child: FadeTransition(
              opacity: _titleAnimation,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, 0.3),
                  end: Offset.zero,
                ).animate(_titleAnimation),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CustomShadowText(
                      text: 'HELLO',
                      fontSize: 26,
                      fontWeight: FontWeight.w900,
                      shadowTop: 22,
                    ),
                    Text(
                      "欢迎使用，林语",
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w900,
                        color: theme.isDarkMode.value
                            ? Colors.white
                            : const Color(0xFF1F1F1F),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          // Logo（交错入场）
          FadeTransition(
            opacity: _logoAnimation,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, -0.3),
                end: Offset.zero,
              ).animate(_logoAnimation),
              child: Obx(
                () => ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: 120,
                  ),
                  child: Image.asset(
                    'assets/images/logo-login-${theme.assetThemeMode}.png',
                    fit: BoxFit.contain,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 构建表单卡片（液态玻璃 + 抖动动画）
  Widget _buildFormCard(BuildContext context) {
    return Expanded(
      child: FadeTransition(
        opacity: _formAnimation,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.2),
            end: Offset.zero,
          ).animate(_formAnimation),
          child: AnimatedBuilder(
            animation: _shakeAnimation,
            builder: (context, child) {
              return Transform.translate(
                offset: Offset(_shakeAnimation.value, 0),
                child: child,
              );
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: GlassWrapper(
                config: _getGlassConfig(),
                child: Padding(
                  padding: const EdgeInsets.all(30.0),
                  child: _buildFormContent(context),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// 构建表单内容
  Widget _buildFormContent(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Obx(
          () => CustomTextField(
            hintText: '请输入账号',
            iconData: const IconData(0xe60d, fontFamily: 'IconFont'),
            controller: widget.usernameController,
            inputLimit: 30,
            onChanged: controller.onAccountTextChanged,
            suffix: Text('${controller.accountTextLength.value}/30'),
          ),
        ),
        const SizedBox(height: 20.0),
        Obx(
          () => CustomTextField(
            hintText: '请输入密码',
            iconData: const IconData(0xe620, fontFamily: 'IconFont'),
            controller: widget.passwordController,
            obscureText: true,
            inputLimit: 16,
            onChanged: controller.onPasswordTextChanged,
            suffix: Text('${controller.passwordTextLength.value}/16'),
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            TextButton(
              onPressed: () => Get.toNamed('/network_config'),
              child: Text(
                "网络配置",
                style: TextStyle(
                  fontSize: 12,
                  color: theme.isDarkMode.value
                      ? Colors.white54
                      : const Color(0xFFb0b0ba),
                ),
              ),
            ),
            TextButton(
              onPressed: () => controller.toRetrievePassword(),
              child: Text(
                "忘记密码?",
                style: TextStyle(
                  fontSize: 12,
                  color: theme.isDarkMode.value
                      ? Colors.white54
                      : const Color(0xFFb0b0ba),
                ),
              ),
            ),
          ],
        ),
        // 登录按钮（带加载状态动画）
        _buildLoginButton(context),
        const SizedBox(height: 5.0),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              "没有账号?",
              style: TextStyle(
                fontSize: 13,
                color: theme.isDarkMode.value
                    ? Colors.white54
                    : const Color(0xFFb0b0ba),
              ),
            ),
            TextButton(
              onPressed: () => controller.toRegister(),
              child: Text(
                "立即注册",
                style: TextStyle(
                  fontSize: 13,
                  color: theme.primaryColor,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10.0),
      ],
    );
  }

  /// 构建登录按钮（Req 6.4）
  /// 加载状态：缩放 90% + 旋转指示器，超时 15s
  Widget _buildLoginButton(BuildContext context) {
    return Obx(() {
      final isLoading = controller.isLoading.value;

      return AnimatedBuilder(
        animation: _loadingScaleAnimation,
        builder: (context, child) {
          return Transform.scale(
            scale: _loadingScaleAnimation.value,
            child: child,
          );
        },
        child: isLoading
            ? _buildLoadingButton(context)
            : CustomButton(
                text: '立即登录',
                type: 'gradient',
                onTap: () => controller.login(
                  context,
                  widget.usernameController.text,
                  widget.passwordController.text,
                ),
                width: MediaQuery.of(context).size.width,
              ),
      );
    });
  }

  /// 构建加载中按钮
  Widget _buildLoadingButton(BuildContext context) {
    return Container(
      width: MediaQuery.of(context).size.width,
      height: 40,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            theme.primaryColor.withOpacity(0.7),
            theme.boldColor.withOpacity(0.7),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(theme.chatBubbleRadius),
      ),
      child: const Center(
        child: SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(
            strokeWidth: 2.5,
            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
          ),
        ),
      ),
    );
  }
}
