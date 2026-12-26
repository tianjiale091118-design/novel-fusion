import 'dart:typed_data';
import 'dart:ui';

import 'reading_widget_design.dart';
import 'reading_widget_snapshot.dart';

Future<void> warmReadingDesktopImages(ReadingWidgetSnapshot snapshot) async {}

Future<Uint8List> renderReadingDesktopCard(
  ReadingWidgetSnapshot snapshot,
  ReadingDesktopSize size, {
  Brightness brightness = Brightness.light,
  bool paintQuote = false,
}) async => Uint8List(0);
