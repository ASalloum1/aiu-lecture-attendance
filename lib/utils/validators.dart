import '../models/user.dart';

abstract final class Validators {
  static String? requiredText(String? value, String label) =>
      value == null || value.trim().isEmpty ? 'أدخل $label' : null;

  static String? username(String? value) => requiredText(value, 'اسم المستخدم');

  static String? fullName(String? value) => requiredText(value, 'الاسم الكامل');

  static String? password(String? value) =>
      value == null || value.isEmpty ? 'أدخل كلمة المرور' : null;

  static String? role(UserRole? value) =>
      value == null ? 'اختر نوع المستخدم' : null;

  static String? email(String? value) =>
      value == null ||
          value.isEmpty ||
          (value.contains('@') &&
              value.contains('.') &&
              !RegExp(r'\s').hasMatch(value))
      ? null
      : 'أدخل بريداً إلكترونياً يحتوي على @ ونقطة دون مسافات';
}
