import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/error/error_catalog.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/company_stores/bloc/carrier_picker_cubit.dart';
import 'package:dony/features/company_stores/presentation/widgets/choice_block.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Plafond de trajets par semaine d'un voyageur qui n'est pas une société
/// (`yadony.weekly-cap.limit`, 3 par défaut côté back). Le refus du serveur
/// (`weekly-limit-reached`) dit la vraie limite s'il change.
const kCarrierWeeklyTripLimit = 3;

/// Feuille « Voyageur du trajet » (maquette 30) : un gros bloc par voyageur
/// accepté de l'équipe, puis « Aucun voyageur » (la société transporte
/// elle-même), l'encadré qui dit jusqu'à quand on peut changer, et
/// **« Enregistrer »** collé en bas.
///
/// À la création, « Enregistrer » retient le choix dans le formulaire. Dans
/// « Gérer mon trajet », il l'envoie au serveur ; un refus reste affiché
/// dans la feuille, qui ne se ferme pas. Rend `true` une fois enregistré.
abstract final class CarrierPickerSheet {
  static Future<bool?> show(BuildContext context, CarrierPickerCubit cubit) {
    cubit.openSheet();
    return DonyBottomSheet.show<bool>(
      context,
      title: context.l10n.tripCarrierTitle,
      analyticsName: 'trip/carrier',
      wrapper: (child) =>
          BlocProvider<CarrierPickerCubit>.value(value: cubit, child: child),
      stickyBottom: const _SaveButton(),
      child: const _CarrierOptions(),
    );
  }
}

class _SaveButton extends StatelessWidget {
  const _SaveButton();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CarrierPickerCubit, CarrierPickerState>(
      buildWhen: (a, b) => a.saving != b.saving || a.status != b.status,
      builder: (context, state) {
        final cubit = context.read<CarrierPickerCubit>();
        // Équipe illisible : la seule action est de la relire.
        if (state.status == CarrierPickerStatus.failed) {
          return DonyButton(
            label: context.l10n.commonRetry,
            onPressed: () => unawaited(cubit.retry()),
          );
        }
        final busy =
            state.saving || state.status == CarrierPickerStatus.loading;
        return DonyButton(
          label: context.l10n.commonSave,
          isLoading: busy,
          onPressed: busy
              ? null
              : () async {
                  final done = await cubit.confirm();
                  if (done && context.mounted) Navigator.of(context).pop(true);
                },
        );
      },
    );
  }
}

class _CarrierOptions extends StatelessWidget {
  const _CarrierOptions();

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return BlocBuilder<CarrierPickerCubit, CarrierPickerState>(
      builder: (context, state) {
        final cubit = context.read<CarrierPickerCubit>();
        if (state.status == CarrierPickerStatus.loading) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: DonySpacing.xl),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        if (state.status == CarrierPickerStatus.failed) {
          return _Notice(
            key: const Key('carrier-load-failed'),
            icon: 'wifi-off',
            text: l.tripCarrierLoadFailed,
            background: cs.errorLight,
            foreground: cs.error,
          );
        }
        final error = state.error;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final candidate in state.candidates) ...[
              ChoiceBlock(
                key: Key('carrier-${candidate.id}'),
                title: candidate.name,
                subtitle:
                    candidate.username.isEmpty ||
                        candidate.name == '@${candidate.username}'
                    ? null
                    : '@${candidate.username}',
                leading: CarrierAvatar(initials: candidate.initials),
                selected: state.pendingId == candidate.id,
                enabled: !state.saving,
                onTap: () => cubit.choose(candidate.id),
              ),
              const SizedBox(height: DonySpacing.sm + 2),
            ],
            if (state.candidates.isEmpty) ...[
              Text(
                l.tripCarrierEmptyTeam,
                style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
              ),
              const SizedBox(height: DonySpacing.sm + 2),
            ],
            ChoiceBlock(
              key: const Key('carrier-none'),
              title: l.tripCarrierNone,
              subtitle: l.tripCarrierNoneSubtitle,
              selected: state.pendingId == null,
              enabled: !state.saving,
              onTap: () => cubit.choose(null),
            ),
            if (error != null) ...[
              const SizedBox(height: DonySpacing.md),
              _Notice(
                key: const Key('carrier-error'),
                icon: 'circle-alert',
                text: ErrorCatalog.lookup(error, l10n: l).message,
                background: cs.errorLight,
                foreground: cs.error,
              ),
            ],
            const SizedBox(height: DonySpacing.md),
            _Notice(
              icon: 'info',
              text: l.tripCarrierChangeNote,
              background: cs.warningLight,
              foreground: cs.onSurface,
            ),
            const SizedBox(height: DonySpacing.sm + 2),
            Text(
              l.tripCarrierWeeklyLimit(kCarrierWeeklyTripLimit),
              style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
            ),
          ],
        );
      },
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({
    super.key,
    required this.icon,
    required this.text,
    required this.background,
    required this.foreground,
  });

  final String icon;
  final String text;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: DonySpacing.md + 2,
        vertical: DonySpacing.md,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(DonyRadius.md),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: DonyIcon(icon, size: 16, color: foreground),
          ),
          const SizedBox(width: DonySpacing.sm),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: foreground,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Rond aux initiales d'un voyageur de l'équipe (« MD »), sans photo.
class CarrierAvatar extends StatelessWidget {
  const CarrierAvatar({super.key, required this.initials, this.size = 40});

  final String initials;
  final double size;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: cs.primaryContainer,
          shape: BoxShape.circle,
        ),
        child: Text(
          initials,
          style: Theme.of(
            context,
          ).textTheme.labelLarge?.copyWith(color: cs.primary),
        ),
      ),
    );
  }
}
