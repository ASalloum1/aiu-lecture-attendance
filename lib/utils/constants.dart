import 'package:flutter/material.dart';

import '../models/user.dart';

const appTitle = 'إدارة المحاضرات والحضور';

enum AppDestination {
  home('/home', 'الرئيسية', Icons.home_outlined, UserRole.values),
  users('/users', 'المستخدمون', Icons.manage_accounts_outlined, [
    UserRole.admin,
  ]),
  password(
    '/password',
    'تغيير كلمة المرور',
    Icons.lock_outline,
    UserRole.values,
  ),
  students('/students', 'الطلاب', Icons.people_outline, [
    UserRole.admin,
    UserRole.registrar,
  ]),
  instructors('/instructors', 'المدرسون', Icons.school_outlined, [
    UserRole.admin,
  ]),
  subjects('/subjects', 'المواد الدراسية', Icons.book_outlined, [
    UserRole.admin,
    UserRole.registrar,
  ]),
  sections('/sections', 'الشعب الدراسية', Icons.layers_outlined, [
    UserRole.admin,
    UserRole.registrar,
  ]),
  enrollments('/enrollments', 'تسجيل الطلاب', Icons.how_to_reg_outlined, [
    UserRole.admin,
    UserRole.registrar,
  ]),
  lectures('/lectures', 'جدول المحاضرات', Icons.calendar_month_outlined, [
    UserRole.admin,
    UserRole.registrar,
    UserRole.instructor,
  ]),
  attendance('/attendance', 'تسجيل الحضور', Icons.fact_check_outlined, [
    UserRole.admin,
    UserRole.instructor,
  ]),
  history('/attendance-history', 'سجل الحضور', Icons.history_outlined, [
    UserRole.admin,
    UserRole.instructor,
  ]),
  reports('/reports', 'تقارير الحضور', Icons.assessment_outlined, [
    UserRole.admin,
    UserRole.supervisor,
  ]);

  const AppDestination(this.path, this.title, this.icon, this.roles);
  final String path;
  final String title;
  final IconData icon;
  final List<UserRole> roles;
  bool allows(UserRole role) => roles.contains(role);
}
