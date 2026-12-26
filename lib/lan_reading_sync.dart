import 'package:shared_preferences/shared_preferences.dart';

import 'catalog.dart';
import 'library_state.dart';
import 'local_books.dart';

class LanHandoffReceipt {
  const LanHandoffReceipt({this.online});

  final Object? online;
}

class LanHandoffResolved {
  const LanHandoffResolved({required this.book, required this.position});

  final Novel book;
  final ReadingPosition position;
}

class LanHandoffController {
  LanHandoffReceipt? get received => null;

  Future<LanHandoffResolved> resolveReceipt(LanHandoffReceipt receipt) {
    throw UnsupportedError('当前构建未包含局域网续读模块');
  }

  void dismissReceipt() {}
}

class LanReadingSync {
  LanReadingSync({
    required this.state,
    required this.preferences,
    this.books,
    required this.repository,
  });

  final LibraryState state;
  final SharedPreferences preferences;
  final LocalBookLibrary? books;
  final NovelRepository repository;

  final LanHandoffController handoff = LanHandoffController();

  Future<void> initialize() async {}
  void dispose() {}
}
