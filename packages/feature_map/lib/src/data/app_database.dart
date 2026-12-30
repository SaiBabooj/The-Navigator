import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

class Trips extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 80)();
  DateTimeColumn get createdAt => dateTime()();
  TextColumn get placesJson => text()();
  TextColumn get routeJson => text()();
}

@DriftDatabase(tables: [Trips])
class NavigatorDatabase extends _$NavigatorDatabase {
  NavigatorDatabase() : super(driftDatabase(name: 'navigator'));

  NavigatorDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => 1;
}
