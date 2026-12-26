import 'package:flutter/material.dart';

import 'controller.dart';
import 'custom_tts.dart';

class CustomSpeechPage extends StatelessWidget {
  const CustomSpeechPage({
    super.key,
    required this.settings,
    required this.controller,
  });

  final CustomSpeechSettings settings;
  final ListeningController controller;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('自定义语音接口')),
      body: const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text('当前构建未包含自定义 TTS 模块，请使用自然在线或系统 TTS 引擎。'),
        ),
      ),
    );
  }
}
