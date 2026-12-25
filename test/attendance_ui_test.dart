import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/attendance_flow.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;
  attendanceFlowTests();
}
