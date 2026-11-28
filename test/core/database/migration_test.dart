import 'package:drift/drift.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:echoes/core/database/app_database.dart';
import 'package:flutter_test/flutter_test.dart';

import 'generated/schema.dart';

void main() {
  late SchemaVerifier verifier;

  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    verifier = SchemaVerifier(GeneratedHelper());
  });

  test('v1 → v2 chega ao schema atual', () async {
    final connection = await verifier.startAt(1);
    final db = AppDatabase(connection);
    await verifier.migrateAndValidate(db, 2);
    await db.close();
  });

  test('v1 → v2 mantém os livros e os deixa em velocidade normal', () async {
    final schema = await verifier.schemaAt(1);
    schema.rawDatabase
      ..execute(
        "INSERT INTO sources (id, uri, name, kind, available, last_scanned_at) "
        "VALUES ('s', 's', 'Pasta', 'folder', 1, 0)",
      )
      ..execute(
        'INSERT INTO books (id, source_id, scanned_title, scanned_author, '
        'chapter_count, created_at, custom_title) '
        "VALUES ('b', 's', 'Misery', 'Stephen King', 59, 5, 'Editado')",
      );

    final db = AppDatabase(schema.newConnection());
    final book = await db.select(db.books).getSingle();
    expect(book.customTitle, 'Editado');
    expect(book.chapterCount, 59);
    expect(book.playbackSpeed, 1.0);
    await db.close();
  });
}
