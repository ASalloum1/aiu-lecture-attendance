import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

abstract final class AppConfig {
  static const databaseName = 'aiu_attendance.db';
  static const demoPassword = String.fromEnvironment('DEMO_PASSWORD');
  static const locale = Locale('ar');
  static const localizations = GlobalMaterialLocalizations.delegates;
  static const minTextScale = 1.0;
  static const maxTextScale = 1.5;
  static const maxHeadingScale = 1.15;
}
