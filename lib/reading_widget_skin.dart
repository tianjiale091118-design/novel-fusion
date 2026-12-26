enum ReadingWidgetSkin {
  original('经典'),
  seasons('四季手帐');

  const ReadingWidgetSkin(this.label);

  final String label;

  static ReadingWidgetSkin fromId(String? raw) {
    for (final value in values) {
      if (value.name == raw) return value;
    }
    return original;
  }
}
