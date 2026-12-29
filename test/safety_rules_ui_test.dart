import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/safety_rules_flow.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;
  safetyRulesFlowTests();
}
