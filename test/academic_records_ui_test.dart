import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/academic_records_flow.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;
  academicRecordsFlowTests();
}
