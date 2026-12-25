import 'section.dart';

class Lecture {
  const Lecture({
    required this.id,
    required this.section,
    required this.date,
    required this.start,
    required this.end,
    required this.topic,
    required this.status,
  });
  final int id;
  final Section section;
  final String date, start, end, status;
  final String? topic;

  String get statusLabel => switch (status) {
    'scheduled' => 'مجدولة',
    'completed' => 'مكتملة',
    'cancelled' => 'ملغاة',
    _ => 'حالة غير معروفة',
  };

  String get timeRange => '\u2066$start – $end\u2069';
}

typedef Schedule = ({List<Section> sections, List<Lecture> lectures});

class LectureException implements Exception {
  const LectureException(this.message);
  final String message;
}

abstract final class LectureInput {
  static String normalize(String value) => value.trim().replaceAllMapped(
    RegExp('[٠-٩۰-۹]'),
    (match) => (match[0]!.codeUnitAt(0) % 16).toString(),
  );

  static String? dateError(String value) {
    final date = normalize(value);
    if (date.isEmpty) return 'أدخل تاريخ المحاضرة';
    final parsed = DateTime.tryParse(date);
    if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(date) ||
        parsed == null ||
        parsed.year == 0 ||
        parsed.toIso8601String().split('T').first != date) {
      return 'أدخل تاريخاً صحيحاً';
    }
    return null;
  }

  static String? timeError(String value, {String? start}) {
    final time = normalize(value);
    if (time.isEmpty) {
      return start == null ? 'أدخل وقت البداية' : 'أدخل وقت النهاية';
    }
    if (!RegExp(r'^([01]\d|2[0-3]):[0-5]\d$').hasMatch(time)) {
      return 'أدخل وقتاً صحيحاً بصيغة HH:MM';
    }
    if (start != null &&
        timeError(start) == null &&
        time.compareTo(normalize(start)) <= 0) {
      return 'يجب أن تكون النهاية بعد البداية';
    }
    return null;
  }
}
