import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/company_stores/bloc/carrier_picker_cubit.dart';
import 'package:dony/features/company_stores/presentation/widgets/carrier_picker_sheet.dart';
import 'package:dony/features/matching/presentation/widgets/create_announcement/_shared_widgets.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Champ « Voyageur du trajet (facultatif) » de l'étape « Lieux et
/// capacité » (maquette 6) : seulement pour une société qui a au moins un
/// voyageur accepté dans son équipe ([CarrierPickerState.visible]). Une
/// ligne à toucher ouvre [CarrierPickerSheet] ; le choix part avec le
/// trajet.
class TripCarrierField extends StatelessWidget {
  const TripCarrierField({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CarrierPickerCubit, CarrierPickerState>(
      builder: (context, state) {
        if (!state.visible) return const SizedBox.shrink();
        final l = context.l10n;
        final cs = Theme.of(context).colorScheme;
        final tt = Theme.of(context).textTheme;
        final selected = state.selected;
        return Column(
          key: const Key('trip-carrier-field'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CaSectionLabel(
              label: l.tripCarrierTitle,
              iconAsset: 'users',
              note: l.tripPublishOptionalSuffix,
            ),
            const SizedBox(height: DonySpacing.xs),
            Text(
              l.tripCarrierHelp,
              style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
            ),
            const SizedBox(height: DonySpacing.sm),
            DonyCard(
              onTap: () => unawaited(
                CarrierPickerSheet.show(
                  context,
                  context.read<CarrierPickerCubit>(),
                ),
              ),
              padding: const EdgeInsets.symmetric(
                horizontal: DonySpacing.base,
                vertical: DonySpacing.md,
              ),
              child: Row(
                children: [
                  if (selected != null)
                    CarrierAvatar(initials: selected.initials)
                  else
                    DonyIconContainer(
                      iconAsset: 'user-plus',
                      backgroundColor: cs.primaryContainer,
                      iconColor: cs.primary,
                      borderRadius: DonyRadius.md,
                    ),
                  const SizedBox(width: DonySpacing.md),
                  Expanded(
                    child: Text(
                      selected?.name ?? l.tripCarrierChoose,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: tt.titleLarge?.copyWith(
                        color: selected == null ? cs.primary : cs.onSurface,
                      ),
                    ),
                  ),
                  DonyIcon('chevron-right', color: cs.onSurfaceVariant),
                ],
              ),
            ),
            const SizedBox(height: DonySpacing.xxl),
          ],
        );
      },
    );
  }
}
