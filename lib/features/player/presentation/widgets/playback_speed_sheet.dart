import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ionicons/ionicons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/strings.dart';
import '../../../../app/theme/colors.dart';
import '../../../../app/theme/spacing.dart';
import '../../../../app/theme/typography.dart';
import '../../../../core/utils/speed_format.dart';
import '../../domain/playback_speed.dart';
import '../player_providers.dart';

/// Abre a folha "Velocidade" do livro atual.
Future<void> showPlaybackSpeedSheet(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      builder: (context) => const PlaybackSpeedSheet(),
    );

/// Folha inferior com as velocidades de [PlaybackSpeed.options]; a atual
/// aparece marcada. Escolher aplica, grava no livro e fecha.
class PlaybackSpeedSheet extends ConsumerWidget {
  const PlaybackSpeedSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current =
        ref.watch(playerStateProvider).value?.speed ?? PlaybackSpeed.normal;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.dialogPadding),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(AppStrings.speedTitle, style: AppTypography.sectionTitle),
          const SizedBox(height: AppSpacing.xs),
          const Text(AppStrings.speedMessage, style: AppTypography.bodySmall),
          const SizedBox(height: AppSpacing.md),
          for (final speed in PlaybackSpeed.options)
            _Option(
              label: formatSpeed(speed),
              selected: PlaybackSpeed.same(speed, current),
              onTap: () {
                ref.read(playbackControllerProvider).setSpeed(speed);
                Navigator.pop(context);
              },
            ),
          _Option(
            label: AppStrings.cancel,
            color: AppColors.textSecondary,
            onTap: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }
}

class _Option extends StatelessWidget {
  const _Option({
    required this.label,
    required this.onTap,
    this.selected = false,
    this.color = AppColors.textPrimary,
  });

  final String label;
  final VoidCallback onTap;
  final bool selected;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final textColor = selected ? AppColors.accent : color;
    return Semantics(
      selected: selected,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadii.field),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSpacing.minTouch),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: AppTypography.body.copyWith(color: textColor),
                  ),
                ),
                if (selected)
                  const Icon(
                    Ionicons.checkmark,
                    size: AppSpacing.listIcon,
                    color: AppColors.accent,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
