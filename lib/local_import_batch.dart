import 'local_books.dart';

class LocalImportReport {
  const LocalImportReport({
    required this.bookIds,
    required this.added,
    required this.existing,
  });

  final List<int> bookIds;
  final int added;
  final int existing;

  String get summary => '已导入 $added 本，已存在 $existing 本';
}

class LocalImportGroup {
  const LocalImportGroup({
    required this.seed,
    this.needsTarget = false,
    this.bookIds = const [],
  });

  final int seed;
  final bool needsTarget;
  final List<int> bookIds;
}

List<LocalImportGroup> localImportGroups(
  LocalBookStore books,
  List<int> bookIds,
) => const [];
