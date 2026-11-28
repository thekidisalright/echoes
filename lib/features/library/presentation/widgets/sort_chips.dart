import 'package:material_ui/material_ui.dart';

import '../../../../app/strings.dart';
import '../../../../app/theme/spacing.dart';
import '../../domain/sort_order.dart';
import 'library_chip.dart';

/// Chips "Recentes" / "Título".
class SortChips extends StatelessWidget {
  const SortChips({required this.value, required this.onChanged, super.key});

  final SortOrder value;
  final ValueChanged<SortOrder> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.sm,
      children: [
        for (final order in SortOrder.values)
          LibraryChip(
            label: switch (order) {
              SortOrder.recent => AppStrings.sortRecent,
              SortOrder.title => AppStrings.sortTitle,
            },
            selected: order == value,
            onTap: () => onChanged(order),
          ),
      ],
    );
  }
}
