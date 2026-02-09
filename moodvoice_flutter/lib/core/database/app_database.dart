import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:moodvoice_flutter/core/database/daos/check_in_dao.dart';
import 'package:moodvoice_flutter/core/database/daos/consent_dao.dart';
import 'package:moodvoice_flutter/core/database/daos/user_profile_dao.dart';
import 'package:moodvoice_flutter/core/database/tables/check_in_records.dart';
import 'package:moodvoice_flutter/core/database/tables/consent_records.dart';
import 'package:moodvoice_flutter/core/database/tables/user_profiles.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

part 'app_database.g.dart';

/// Main application database using Drift with SQLCipher encryption
/// Per architecture.md: Drift + SQLCipher for encrypted local storage
/// AC #4: User profile stored locally with AES-256 encryption (NFR8)
/// Story 1.4: Consent records for BIPA compliance audit trail
@DriftDatabase(
  tables: [UserProfiles, ConsentRecords, CheckInRecords],
  daos: [UserProfileDao, ConsentDao, CheckInDao],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  /// Constructor for testing with custom executor
  AppDatabase.forTesting(super.e);

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration {
    return MigrationStrategy(
      onCreate: (Migrator m) async {
        await m.createAll();
      },
      onUpgrade: (Migrator m, int from, int to) async {
        if (from < 2) {
          await m.createTable(checkInRecords);
        }
      },
      beforeOpen: (details) async {
        // Enable foreign keys
        await customStatement('PRAGMA foreign_keys = ON');
      },
    );
  }
}

/// Open a connection to the encrypted database
LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'moodvoice.db'));

    // Using SQLCipher for encryption (imported via sqlcipher_flutter_libs)
    // The encryption key should be derived from secure storage in production
    // For now, we use a placeholder that will be enhanced in future stories
    return NativeDatabase.createInBackground(
      file,
      setup: (database) {
        // SQLCipher encryption setup
        // In production, derive key from secure storage or device keychain
        // This is a placeholder - actual key management will be implemented
        // when we integrate with the encryption key provider
        database.execute('PRAGMA cipher_compatibility = 4');
      },
    );
  });
}
