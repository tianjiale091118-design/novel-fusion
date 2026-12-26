import 'book_documents.dart';
import 'local_import_batch.dart';

class LocalScanResult {
  const LocalScanResult({
    required this.report,
    required this.total,
    required this.unchanged,
    required this.warnings,
  });

  final LocalImportReport report;
  final int total;
  final int unchanged;
  final int warnings;

  String get summary => '扫描完成：共 $total 项，新增 ${report.added} 本';
}

Future<LocalScanResult> scanLocalBooks({
  required BookDocuments documents,
  required BookScanSnapshot snapshot,
  required List<String> selectedTokens,
  required bool linkText,
  required Future<LocalImportReport> Function(BookDocumentSelection source)
      importSource,
  required bool Function() current,
  required void Function(int done, int total) onProgress,
}) async => LocalScanResult(
  report: const LocalImportReport(bookIds: [], added: 0, existing: 0),
  total: snapshot.total,
  unchanged: snapshot.unchanged,
  warnings: snapshot.warnings,
);
