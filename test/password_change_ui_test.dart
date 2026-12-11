import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/password_change_flow.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;
  passwordChangeFlowTests(checkResponsiveLayout: true);
}
