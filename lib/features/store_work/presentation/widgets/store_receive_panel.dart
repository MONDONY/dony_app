import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/features/store_work/bloc/store_parcels_bloc.dart';
import 'package:dony/features/store_work/presentation/screens/store_parcels_screen.dart';
import 'package:dony/features/store_work/presentation/widgets/number_entry_field.dart';
import 'package:dony/features/store_work/presentation/widgets/store_offline_banner.dart';
import 'package:dony/features/store_work/presentation/widgets/store_parcel_row.dart';
import 'package:dony/features/tracking/data/offline_sync_service.dart';
import 'package:dony/features/tracking/presentation/widgets/suivi_validate_content.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Feuille « Valider » de l'onglet Suivi d'un magasinier : bandeau « Pas de
/// réseau », étapes en attente ou non envoyées, « Le QR ne marche pas ? »
/// (numéro du colis, recherche par nom), puis les colis « À recevoir » de
/// son magasin, lus par le [StoreParcelsBloc] de l'onglet (jamais ses
/// trajets). Posée dans la feuille défilante de l'onglet, elle n'a pas de
/// défilement à elle.
class StoreReceivePanel extends StatelessWidget {
  const StoreReceivePanel({
    super.key,
    this.onSubmitNumber,
    this.onSearchByName,
    this.searching = false,
    this.numberFocus,
  });

  /// Numéro saisi sous la caméra ; sans lui, la saisie n'apparaît pas.
  final ValueChanged<String>? onSubmitNumber;
  final VoidCallback? onSearchByName;
  final bool searching;
  final FocusNode? numberFocus;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return BlocBuilder<StoreParcelsBloc, StoreParcelsState>(
      builder: (context, state) {
        final total = state.totals[state.tab];
        final submit = onSubmitNumber;
        return Column(
          key: const Key('store-receive-panel'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const StoreOfflineBanner(),
            // Gestes en attente de réseau ou refusés pour de bon : même
            // bandeau que la feuille d'un voyageur, vers « Lectures
            // hors-ligne ».
            if (getIt.isRegistered<OfflineSyncService>())
              const SuiviPendingScansBanner.all(),
            if (submit != null) ...[
              StoreNumberEntry(
                onSearch: submit,
                onSearchByName: onSearchByName ?? () {},
                searching: searching,
                focusNode: numberFocus,
              ),
              const SizedBox(height: DonySpacing.lg),
            ],
            Row(
              children: [
                Expanded(
                  child: Text(l.storeReceivePanelTitle, style: tt.titleMedium),
                ),
                if (total != null)
                  Text(
                    '$total',
                    style: tt.titleMedium?.copyWith(
                      color: cs.onSurfaceVariant,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: DonySpacing.md),
            ...switch (state.status) {
              StoreParcelsStatus.loading || StoreParcelsStatus.unavailable => [
                const Padding(
                  padding: EdgeInsets.all(DonySpacing.xl),
                  child: Center(child: CircularProgressIndicator()),
                ),
              ],
              StoreParcelsStatus.failure => [
                Text(
                  storeParcelsErrorText(state, l),
                  style: tt.bodyMedium?.copyWith(color: cs.error),
                ),
                const SizedBox(height: DonySpacing.md),
                DonyButton(
                  label: l.commonRetry,
                  variant: DonyButtonVariant.secondary,
                  onPressed: () => context.read<StoreParcelsBloc>().add(
                    const StoreParcelsRequested(),
                  ),
                ),
              ],
              StoreParcelsStatus.loaded when state.items.isEmpty => [
                Text(l.storeParcelsEmptyToReceiveTitle, style: tt.titleSmall),
                const SizedBox(height: DonySpacing.xxs),
                Text(
                  l.storeReceivePanelEmptyBody,
                  style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                ),
              ],
              StoreParcelsStatus.loaded => [
                for (final (i, parcel) in state.items.indexed) ...[
                  if (i > 0) const SizedBox(height: DonySpacing.md),
                  StoreParcelRow(parcel: parcel),
                ],
                if (!state.last) ...[
                  const SizedBox(height: DonySpacing.base),
                  DonyButton(
                    label: l.storeParcelsMore,
                    variant: DonyButtonVariant.secondary,
                    isLoading: state.loadingMore,
                    onPressed: () => context.read<StoreParcelsBloc>().add(
                      const StoreParcelsMoreRequested(),
                    ),
                  ),
                ],
              ],
            },
          ],
        );
      },
    );
  }
}
