import 'package:flutter/material.dart';

import 'catalog.dart';
import 'library_state.dart';
import 'reading_report_range.dart';

class ReadingReportPage extends StatelessWidget {
  const ReadingReportPage({
    super.key,
    required this.state,
    required this.repository,
    required this.now,
    required this.initialRange,
  });

  final LibraryState state;
  final NovelRepository repository;
  final DateTime now;
  final ReadingReportRange initialRange;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('阅读报告')),
      body: const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text('当前构建未包含阅读报告导出模块。'),
        ),
      ),
    );
  }
}
