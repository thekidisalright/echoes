import 'package:drift/drift.dart' hide isNull;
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

  for (final from in [1, 2]) {
    test('v$from → v3 chega ao schema atual', () async {
      final connection = await verifier.startAt(from);
      final db = AppDatabase(connection);
      await verifier.migrateAndValidate(db, 3);
      await db.close();
    });
  }

  void insertSource(dynamic raw) => raw.execute(
    'INSERT INTO sources (id, uri, name, kind, available, last_scanned_at) '
    "VALUES ('s', 's', 'Pasta', 'folder', 1, 0)",
  );

  test('v1 → v3 mantém os livros, em velocidade normal e não '
      'concluídos', () async {
    final schema = await verifier.schemaAt(1);
    insertSource(schema.rawDatabase);
    schema.rawDatabase.execute(
      'INSERT INTO books (id, source_id, scanned_title, scanned_author, '
      'chapter_count, created_at, custom_title) '
      "VALUES ('b', 's', 'Misery', 'Stephen King', 59, 5, 'Editado')",
    );

    final db = AppDatabase(schema.newConnection());
    final book = await db.select(db.books).getSingle();
    expect(book.customTitle, 'Editado');
    expect(book.chapterCount, 59);
    expect(book.playbackSpeed, 1.0);
    expect(book.completedAt, isNull);
    await db.close();
  });

  test('v2 → v3 preserva a velocidade de cada livro', () async {
    final schema = await verifier.schemaAt(2);
    insertSource(schema.rawDatabase);
    schema.rawDatabase.execute(
      'INSERT INTO books (id, source_id, scanned_title, scanned_author, '
      'chapter_count, created_at, playback_speed) '
      "VALUES ('b', 's', 'Fire & Blood', '', 23, 5, 1.5)",
    );

    final db = AppDatabase(schema.newConnection());
    final book = await db.select(db.books).getSingle();
    expect(book.playbackSpeed, 1.5);
    expect(book.completedAt, isNull);
    await db.close();
  });
}
