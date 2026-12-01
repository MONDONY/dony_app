import 'package:dony/core/design/design_system.dart';
import 'package:dony/features/store_work/bloc/store_scan_cubit.dart';
import 'package:dony/features/store_work/presentation/screens/store_scan_screen.dart';
import 'package:dony/features/store_work/presentation/widgets/store_parcel_card.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// « Colis déjà reçu » (maquette 28) : rejeu 200 d'une réception déjà faite.
/// Même écran pour « Déjà remis » (rejeu 200 d'une remise au voyageur) et
/// « Colis déjà livré » (colis scanné déjà livré). Dit quand et, si le back
/// le donne, par qui (prénom + initiale, tel quel). Rien à faire.
class ParcelAlreadyReceivedScreen extends StatelessWidget {
  const ParcelAlreadyReceivedScreen({super.key, required this.state});

  final StoreScanState state;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final at = state.receivedAt;
    final (String lead, String atLabel) = switch (state.status) {
      StoreScanStatus.alreadyHandedOver => (
        l.storeHandedOverLead,
        l.storeRowHandedOverAt,
      ),
      StoreScanStatus.alreadyDelivered => (
        l.storeDeliveredAlreadyLead,
        l.storeRowDeliveredAt,
      ),
      _ => (l.storeAlreadyLead, l.storeRowReceivedAt),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StoreNoticeHeader(icon: 'info', text: lead),
        const SizedBox(height: DonySpacing.base),
        StoreParcelCard(
          number: state.label,
          rows: [
            (
              atLabel,
              at == null
                  ? null
                  : DateFormat.MMMMd(
                      l.localeName,
                    ).add_Hm().format(at.toLocal()),
            ),
            (l.storeRowBy, state.actorName),
            (l.storeRowStore, state.currentStoreName),
          ],
        ),
      ],
    );
  }
}

/// Feuille « Colis déjà reçu » : « Voir le colis » (étapes) puis « Fermer ».
Future<StoreSheetAction?> showParcelAlreadyReceivedSheet(
  BuildContext context,
  StoreScanState state,
) {
  final l = context.l10n;
  final (String title, String name) = switch (state.status) {
    StoreScanStatus.alreadyHandedOver => (
      l.storeHandedOverTitle,
      'store/already-handed-over',
    ),
    StoreScanStatus.alreadyDelivered => (
      l.storeDeliveredAlreadyTitle,
      'store/already-delivered',
    ),
    _ => (l.storeAlreadyTitle, 'store/already-received'),
  };
  return DonyBottomSheet.show<StoreSheetAction>(
    context,
    title: title,
    analyticsName: name,
    maskReplay: true,
    stickyBottom: Builder(
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DonyButton(
            key: const Key('store-already-view'),
            label: l.storeViewParcel,
            onPressed: () =>
                Navigator.of(context).pop(StoreSheetAction.viewParcel),
          ),
          const SizedBox(height: DonySpacing.sm),
          DonyButton(
            key: const Key('store-already-close'),
            label: l.commonClose,
            variant: DonyButtonVariant.secondary,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    ),
    child: ParcelAlreadyReceivedScreen(state: state),
  );
}
