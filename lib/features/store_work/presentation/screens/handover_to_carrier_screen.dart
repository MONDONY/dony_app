import 'package:dony/core/design/design_system.dart';
import 'package:dony/features/store_work/bloc/store_scan_cubit.dart';
import 'package:dony/features/store_work/presentation/screens/store_scan_screen.dart';
import 'package:dony/features/store_work/presentation/widgets/stepper_four.dart';
import 'package:dony/features/store_work/presentation/widgets/store_parcel_card.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// Passage 2 (maquette 15) : le magasin de départ remet le colis au
/// voyageur. « Remettre ce colis » en bouton principal ; « Remettre les {n}
/// colis » en dessous, seulement quand le back donne le trajet et le nombre
/// de ses colis au magasin (lot `handover-to-carrier`).
///
/// Vie privée : ni nom ni téléphone du voyageur ou des clients ; le
/// destinataire n'apparaît jamais côté départ.
class HandoverToCarrierScreen extends StatelessWidget {
  const HandoverToCarrierScreen({super.key, required this.state});

  final StoreScanState state;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final parcel = state.parcel;
    final others = state.canBatch ? state.batchCount - 1 : 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StoreStepperFour(current: StorePassage.handover.stepIndex),
        const SizedBox(height: DonySpacing.base),
        StoreLeadBox(l.storeHandoverLead),
        const SizedBox(height: DonySpacing.base),
        StoreParcelCard(
          number: state.label,
          weightKg: parcel?.weightKg,
          rows: [
            (l.storeRowRoute, parcel?.routeLabel),
            (l.storeRowContent, parcel?.content),
          ],
        ),
        if (others > 0) ...[
          const SizedBox(height: DonySpacing.base),
          Text(
            l.storeHandoverOthers(others),
            style: tt.bodyMedium?.copyWith(
              color: cs.onSurfaceVariant,
              height: 1.5,
            ),
          ),
        ],
      ],
    );
  }
}

/// Feuille « Colis scanné » du passage 2 ; boutons empilés, le principal en
/// haut.
Future<StoreSheetAction?> showHandoverToCarrierSheet(
  BuildContext context,
  StoreScanState state,
) {
  final l = context.l10n;
  return DonyBottomSheet.show<StoreSheetAction>(
    context,
    title: l.storeScanSheetTitle,
    analyticsName: 'store/handover',
    maskReplay: true,
    stickyBottom: Builder(
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DonyButton(
            key: const Key('store-handover-one'),
            label: l.storeHandoverOne,
            onPressed: () =>
                Navigator.of(context).pop(StoreSheetAction.confirm),
          ),
          if (state.canBatch) ...[
            const SizedBox(height: DonySpacing.sm),
            DonyButton(
              key: const Key('store-handover-all'),
              label: l.storeHandoverAll(state.batchCount),
              variant: DonyButtonVariant.secondary,
              onPressed: () =>
                  Navigator.of(context).pop(StoreSheetAction.confirmBatch),
            ),
          ],
        ],
      ),
    ),
    child: HandoverToCarrierScreen(state: state),
  );
}
