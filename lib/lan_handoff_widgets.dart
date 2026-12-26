import 'package:flutter/widgets.dart';

import 'lan_reading_sync.dart';

class LanSyncScope extends InheritedWidget {
  const LanSyncScope({
    super.key,
    required this.sync,
    required super.child,
  });

  final LanReadingSync? sync;

  static LanReadingSync? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<LanSyncScope>()?.sync;

  @override
  bool updateShouldNotify(LanSyncScope oldWidget) => sync != oldWidget.sync;
}

class LanHandoffMonitor extends StatelessWidget {
  const LanHandoffMonitor({
    super.key,
    this.handoff,
    required this.onContinue,
    required this.reduceMotion,
    required this.noticeWrapper,
    required this.child,
  });

  final LanHandoffController? handoff;
  final Future<void> Function(LanHandoffReceipt) onContinue;
  final bool reduceMotion;
  final Widget Function(Widget) noticeWrapper;
  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}

class ReaderHandoffChip extends StatelessWidget {
  const ReaderHandoffChip({super.key, this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
