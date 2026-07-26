class StudyHoursOptions {
  static const int maxHours = 24;

  static final List<String> values = List.generate(
    maxHours + 1,
    (index) => index.toString(),
  );

  static String normalize(String? value) {
    final parsed = double.tryParse(value?.trim() ?? '') ?? 0;
    final rounded = parsed.round().clamp(0, maxHours);
    return rounded.toString();
  }

  static String labelFor(String value) {
    final hours = int.tryParse(value) ?? 0;
    if (hours == 1) return '1 hour';
    return '$hours hours';
  }
}
