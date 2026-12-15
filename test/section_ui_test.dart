import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/section_flow.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;
  sectionFlowTests();
}
