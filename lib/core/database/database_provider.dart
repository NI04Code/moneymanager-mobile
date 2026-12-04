import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moneymanager_mobile/core/database/app_database.dart';
import 'package:moneymanager_mobile/core/database/database_connection.dart';

/// Composition-root provider for the local Drift [AppDatabase] instance.
///
/// Only `main.dart` and feature `data/` repository providers should read this.
/// `presentation/` providers must consume `domain/` repositories/usecases only.
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase(openPersistentConnection());
  ref.onDispose(db.close);
  return db;
});
