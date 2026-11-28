import 'package:echoes/app/strings.dart';
import 'package:echoes/app/theme/theme.dart';
import 'package:echoes/features/library/domain/book.dart';
import 'package:echoes/features/library/domain/book_summary.dart';
import 'package:echoes/features/library/presentation/widgets/book_actions_sheet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/accessibility.dart';

BookSummary _summary({String? customTitle, DateTime? completedAt}) =>
    BookSummary(
      book: Book(
        id: 'b',
        sourceId: 's',
        scannedTitle: 'Misery',
        scannedAuthor: 'Stephen King',
        customTitle: customTitle,
        chapterCount: 12,
        createdAt: DateTime(2026),
        totalDuration: const Duration(hours: 2),
        completedAt: completedAt,
      ),
      sourceAvailable: true,
    );

void main() {
  /// Abre a folha e devolve um getter da ação escolhida.
  Future<BookAction? Function()> open(
    WidgetTester tester,
    BookSummary summary,
  ) async {
    BookAction? chosen;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async => chosen = await showModalBottomSheet(
                context: context,
                builder: (_) => BookActionsSheet(summary: summary),
              ),
              child: const Text('abrir'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    return () => chosen;
  }

  testWidgets('cabeçalho com título e detalhe; sem restaurar se não editado', (
    tester,
  ) async {
    await open(tester, _summary());
    expect(find.text('Misery'), findsOneWidget);
    expect(
      find.text('${AppStrings.chapterCount(12)} · 2h 00m'),
      findsOneWidget,
    );
    expect(find.text(AppStrings.editBook), findsOneWidget);
    expect(find.text(AppStrings.restoreOriginal), findsNothing);
    expect(find.text(AppStrings.markCompleted), findsOneWidget);
    await expectAccessible(tester);
  });

  testWidgets('livro editado oferece restaurar', (tester) async {
    await open(tester, _summary(customTitle: 'Outro'));
    expect(find.text(AppStrings.restoreOriginal), findsOneWidget);
  });

  testWidgets('concluído oferece desmarcar e devolve a ação', (tester) async {
    final chosen = await open(tester, _summary(completedAt: DateTime(2026)));
    expect(find.text(AppStrings.markCompleted), findsNothing);
    await tester.tap(find.text(AppStrings.markNotCompleted));
    await tester.pumpAndSettle();
    expect(chosen(), BookAction.toggleCompleted);
  });

  testWidgets('fechar não escolhe nada', (tester) async {
    final chosen = await open(tester, _summary());
    await tester.tap(find.byTooltip(AppStrings.close));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.editBook), findsNothing);
    expect(chosen(), isNull);
  });
}
