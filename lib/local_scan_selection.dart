import 'package:flutter/material.dart';

import 'book_documents.dart';

class LocalScanSelection extends StatelessWidget {
  const LocalScanSelection({super.key, required this.snapshot});

  final BookScanSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('选择扫描文件')),
      body: Center(
        child: FilledButton(
          onPressed: () => Navigator.of(context).pop<List<String>?>(null),
          child: const Text('返回'),
        ),
      ),
    );
  }
}
