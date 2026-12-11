import '../models/user.dart';

class AccountValidation {
  static String? username(String? value) =>
      value == null || value.trim().isEmpty ? 'أدخل اسم المستخدم' : null;

  static String? fullName(String? value) =>
      value == null || value.trim().isEmpty ? 'أدخل الاسم الكامل' : null;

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
