import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/staff_account_flow.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;
  staffAccountFlowTests(checkResponsiveLayout: true);
}
