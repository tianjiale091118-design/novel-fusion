import 'package:flutter/material.dart';

import 'lan_reading_sync.dart';

class LanReadingPage extends StatelessWidget {
  const LanReadingPage({
    super.key,
    required this.sync,
    this.reduceMotion = false,
  });

  final LanReadingSync sync;
  final bool reduceMotion;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('局域网续读')),
      body: const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text('当前构建未包含局域网续读模块。'),
        ),
      ),
    );
  }
}
