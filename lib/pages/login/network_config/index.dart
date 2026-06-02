import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:linyu_mobile/api/http.dart';
import 'package:linyu_mobile/components/custom_button/index.dart';
import 'package:linyu_mobile/components/custom_text_field/index.dart';
import 'package:linyu_mobile/utils/web_socket.dart';

class NetworkConfigPage extends StatefulWidget {
  const NetworkConfigPage({super.key});

  @override
  State<NetworkConfigPage> createState() => _NetworkConfigPageState();
}

class _NetworkConfigPageState extends State<NetworkConfigPage> {
  final TextEditingController _baseUrlController = TextEditingController();
  final TextEditingController _wsUrlController = TextEditingController();
  final TextEditingController _aiGatewayBaseUrlController =
      TextEditingController();
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final current = await Http().getBaseUrl();
    final wsCurrent = await WebSocketUtil().getWsUrl();
    final aiGatewayCurrent = await Http().getAiGatewayBaseUrl();
    _baseUrlController.text = current;
    _wsUrlController.text = wsCurrent;
    _aiGatewayBaseUrlController.text = aiGatewayCurrent;
    if (mounted) {
      setState(() {
        _loading = false;
      });
    }
  }

  Future<void> _save() async {
    final value = _baseUrlController.text.trim();
    final wsValue = _wsUrlController.text.trim();
    final aiGatewayValue = _aiGatewayBaseUrlController.text.trim();
    if (value.isEmpty || wsValue.isEmpty || aiGatewayValue.isEmpty) {
      Get.snackbar('提示', '请填写完整地址');
      return;
    }
    await Http().setBaseUrl(value);
    await WebSocketUtil().setWsUrl(wsValue);
    await Http().setAiGatewayBaseUrl(aiGatewayValue);
    if (!mounted) return;
    Get.back();
    Get.snackbar('已保存', '地址已更新');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('网络配置'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '后端服务地址',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 10),
                  CustomTextField(
                    controller: _baseUrlController,
                    hintText: '例如: http://192.168.1.17:9200',
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    '当前地址会立即生效，影响登录/注册等接口调用。',
                    style: TextStyle(
                      fontSize: 12,
                      color: Color(0xFFb0b0ba),
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'AI语音网关地址',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 10),
                  CustomTextField(
                    controller: _aiGatewayBaseUrlController,
                    hintText: '例如: http://192.168.1.17:8003',
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    '用于 AI 实时语音通话（/api/voice-session/token）。',
                    style: TextStyle(
                      fontSize: 12,
                      color: Color(0xFFb0b0ba),
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'WebSocket 地址',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 10),
                  CustomTextField(
                    controller: _wsUrlController,
                    hintText: '例如: ws://192.168.1.17:9100',
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    '用于实时消息推送与在线状态。',
                    style: TextStyle(
                      fontSize: 12,
                      color: Color(0xFFb0b0ba),
                    ),
                  ),
                  const Spacer(),
                  CustomButton(
                    text: '保存',
                    type: 'gradient',
                    onTap: _save,
                    width: MediaQuery.of(context).size.width,
                  ),
                ],
              ),
            ),
    );
  }

  @override
  void dispose() {
    _baseUrlController.dispose();
    _wsUrlController.dispose();
    _aiGatewayBaseUrlController.dispose();
    super.dispose();
  }
}
