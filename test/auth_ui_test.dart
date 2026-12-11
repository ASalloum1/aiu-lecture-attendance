import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/auth_flow.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;
  authFlowTests(checkResponsiveLayout: true);
}
