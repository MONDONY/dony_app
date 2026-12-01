import 'package:dony/core/design/design_system.dart';
import 'package:dony/features/store_work/bloc/store_parcels_bloc.dart';
import 'package:dony/features/store_work/presentation/screens/store_parcels_screen.dart';
import 'package:dony/features/store_work/presentation/widgets/store_parcel_row.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Feuille « Valider » de l'onglet Suivi d'un magasinier : les colis
/// « À recevoir » de son magasin, lus par le [StoreParcelsBloc] de l'onglet
/// (jamais ses trajets). Posée dans la feuille défilante de l'onglet, elle
/// n'a pas de défilement à elle.
class StoreReceivePanel extends StatelessWidget {
  const StoreReceivePanel({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return BlocBuilder<StoreParcelsBloc, StoreParcelsState>(
      builder: (context, state) {
        final total = state.totals[state.tab];
        return Column(
          key: const Key('store-receive-panel'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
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
