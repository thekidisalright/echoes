import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ionicons/ionicons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/strings.dart';
import '../../../../app/theme/colors.dart';
import '../../../../app/theme/spacing.dart';
import '../../../../app/theme/typography.dart';
import '../../../player/presentation/player_providers.dart';
import '../../domain/book.dart';
import '../../domain/book_summary.dart';
import '../library_providers.dart';
import 'book_cover.dart';
import 'book_edit_dialog.dart';
import 'book_grid_item.dart';

/// O que o usuário escolheu na folha de opções.
enum BookAction { edit, restore, toggleCompleted }

/// Abre a folha de opções do livro (toque longo na grade) e executa a
/// ação escolhida.
Future<void> showBookActionsSheet(
  BuildContext context,
  WidgetRef ref,
  BookSummary summary,
) async {
  final action = await showModalBottomSheet<BookAction>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    builder: (context) => BookActionsSheet(summary: summary),
  );
  if (action == null || !context.mounted) return;
  final book = summary.book;
  switch (action) {
    case BookAction.edit:
      await showBookEditDialog(context, book);
    case BookAction.restore:
      try {
        await ref.read(bookEditorProvider).reset(book.id);
        await ref.read(playbackControllerProvider).refreshBook(book.id);
      } on Exception catch (e) {
        debugPrint('Falha ao restaurar o livro ${book.id}: $e');
        if (!context.mounted) return;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text(AppStrings.editBookError)));
      }
    case BookAction.toggleCompleted:
      await ref
          .read(libraryRepositoryProvider)
          .setCompleted(book.id, completed: !book.completed);
  }
}

/// Folha inferior: cabeçalho com capa, título e detalhe; um bloco de
/// edição e um de estado (concluído). Devolve a [BookAction] escolhida.
class BookActionsSheet extends StatelessWidget {
  const BookActionsSheet({required this.summary, super.key});

  final BookSummary summary;

  @override
  Widget build(BuildContext context) {
    final book = summary.book;
    void choose(BookAction action) => Navigator.pop(context, action);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.dialogPadding),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Header(summary: summary),
          const SizedBox(height: AppSpacing.lg),
          _Group(
            children: [
              _ActionRow(
                icon: Ionicons.createOutline,
                label: AppStrings.editBook,
                onTap: () => choose(BookAction.edit),
              ),
              if (book.hasCustomDetails)
                _ActionRow(
                  icon: Ionicons.refreshOutline,
                  label: AppStrings.restoreOriginal,
                  onTap: () => choose(BookAction.restore),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          _Group(
            children: [
              _ActionRow(
                icon: book.completed
                    ? Ionicons.closeCircleOutline
                    : Ionicons.checkmarkCircleOutline,
                label: book.completed
                    ? AppStrings.markNotCompleted
                    : AppStrings.markCompleted,
                onTap: () => choose(BookAction.toggleCompleted),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.summary});

  final BookSummary summary;

  static const _coverWidth = 48.0;

  @override
  Widget build(BuildContext context) {
    final Book book = summary.book;
    return Row(
      children: [
        SizedBox(
          width: _coverWidth,
          child: AspectRatio(
            aspectRatio: 3 / 4,
            child: BookCover(
              path: book.coverPath,
              placeholderIcon: Ionicons.bookOutline,
              radius: AppRadii.coverSmall,
              maxPixelRatio: BookGridItem.coverPixelRatio,
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                book.title.isEmpty ? AppStrings.untitled : book.title,
                style: AppTypography.body.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w500,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: AppSpacing.xxs),
              Text(
                BookGridItem.detailOf(summary),
                style: AppTypography.caption,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        IconButton(
          onPressed: () => Navigator.pop(context),
          tooltip: AppStrings.close,
          style: IconButton.styleFrom(
            backgroundColor: AppColors.surface,
            minimumSize: const Size.square(AppSpacing.minTouch),
          ),
          icon: const Icon(
            Ionicons.close,
            size: AppSpacing.actionIcon,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

/// Bloco arredondado de ações, com divisórias entre as linhas.
class _Group extends StatelessWidget {
  const _Group({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppRadii.field),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (final (index, child) in children.indexed) ...[
            if (index > 0)
              const Divider(
                height: 1,
                thickness: 1,
                indent: AppSpacing.sheetRowIndent,
                color: AppColors.border,
              ),
            child,
          ],
        ],
      ),
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSpacing.sheetRow),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: Row(
            children: [
              Icon(
                icon,
                size: AppSpacing.listIcon,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: AppSpacing.lg),
              Expanded(
                child: Text(
                  label,
                  style: AppTypography.body.copyWith(
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
