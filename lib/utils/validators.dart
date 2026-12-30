import '../models/lecture.dart';
import '../models/user.dart';

/// Text in the form used by every search: small letters, English digits, and
/// one shape for Arabic letters that people type in different ways, so
/// "احمد" finds "أحمد" and "ساره" finds "سارة".
String searchText(String value) =>
    LectureInput.normalize(value)
        .toLowerCase()
        .replaceAll(RegExp('[أإآٱ]'), 'ا')
        .replaceAll('ى', 'ي')
        .replaceAll('ة', 'ه')
        // Vowel marks and the stretching line.
        .replaceAll(RegExp('[\u064B-\u0652\u0640]'), '');

abstract final class Validators {
  static String? requiredText(String? value, String label) =>
      value == null || value.trim().isEmpty ? 'أدخل $label' : null;

  static String? username(String? value) => requiredText(value, 'اسم المستخدم');

  static String? fullName(String? value) => requiredText(value, 'الاسم الكامل');

  static String? subjectCode(String? value) =>
      requiredText(value, 'رمز المادة');

  static String? subjectName(String? value) =>
      requiredText(value, 'اسم المادة');

  /// Optional; digits, with the usual + - ( ) and spaces.
  static String? phone(String? value) {
    final text = LectureInput.normalize(value ?? '');
    final digits = text.replaceAll(RegExp(r'[ ()-]'), '');
    return text.isEmpty || RegExp(r'^\+?[0-9]{5,}$').hasMatch(digits)
        ? null
        : 'أدخل رقم هاتف صحيحاً بالأرقام';
  }

  /// One year such as 2026, or two such as 2026-2027.
  static String? academicYear(String? value) {
    final text = LectureInput.normalize(value ?? '');
    if (text.isEmpty) return 'أدخل العام الدراسي';
    return RegExp(r'^[1-9][0-9]{3}([-/][1-9][0-9]{3})?$').hasMatch(text)
        ? null
        : 'أدخل العام الدراسي مثل 2026-2027';
  }

  /// Digits only (Arabic digits too), and at least one hour.
  static String? creditHours(String? value) {
    final text = LectureInput.normalize(value ?? '');
    final hours = RegExp(r'^[0-9]+$').hasMatch(text)
        ? int.tryParse(text)
        : null;
    return hours == null || hours < 1
        ? 'أدخل عدد الساعات رقماً صحيحاً أكبر من صفر'
        : null;
  }

  static String? password(String? value) =>
      value == null || value.isEmpty ? 'أدخل كلمة المرور' : null;

  static String? role(UserRole? value) =>
      value == null ? 'اختر نوع المستخدم' : null;

  static String? email(String? value) =>
      value == null ||
          value.isEmpty ||
          // Something before the @, and a dot with text on both sides after it.
          RegExp(r'^[^\s@]+@[^\s@.]+(\.[^\s@.]+)+$').hasMatch(value)
      ? null
      : 'أدخل بريداً إلكترونياً يحتوي على @ ونقطة دون مسافات';
}
