import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/student_flow.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;
  studentFlowTests();
}
