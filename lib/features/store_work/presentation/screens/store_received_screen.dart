import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/store_work/bloc/store_scan_cubit.dart';
import 'package:dony/features/store_work/presentation/screens/store_scan_screen.dart';
import 'package:dony/features/store_work/presentation/widgets/stepper_four.dart';
import 'package:dony/features/store_work/presentation/widgets/store_parcel_card.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// « Colis reçu » au guichet (maquettes 14 et 17) : passage 1 (l'expéditeur
/// dépose au magasin de départ) ou passage 3 (le voyageur dépose au magasin
/// d'arrivée). Une consigne, la frise, le colis, et un seul grand bouton vert
/// collé en bas : « Colis reçu » (10 s pour « Annuler » ensuite).
class StoreReceivedScreen extends StatelessWidget {
  const StoreReceivedScreen({super.key, required this.state});

  final StoreScanState state;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final arrival = state.passage == StorePassage.arrivalReceive;
    final parcel = state.parcel;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StoreStepperFour(current: state.passage?.stepIndex ?? 0),
        const SizedBox(height: DonySpacing.base),
        StoreLeadBox(
          arrival ? l.storeReceiveArrivalLead : l.storeReceiveDepartureLead,
        ),
        const SizedBox(height: DonySpacing.base),
        StoreParcelCard(
          number: state.label,
          weightKg: parcel?.weightKg,
          rows: [
            (l.storeRowRoute, parcel?.routeLabel),
            if (arrival) ...[
              (l.storeRowRecipient, parcel?.visibleRecipientName),
              (l.storeRowSender, parcel?.senderShortName),
            ] else ...[
              (l.storeRowSender, parcel?.senderShortName),
              (l.storeRowRecipient, parcel?.visibleRecipientName),
            ],
            (l.storeRowContent, parcel?.content),
          ],
        ),
        const SizedBox(height: DonySpacing.base),
        Text(
          arrival ? l.storeReceiveArrivalNote : l.storeReceiveDepartureNote,
          style: tt.bodyMedium?.copyWith(
            color: cs.onSurfaceVariant,
            height: 1.5,
          ),
        ),
      ],
    );
  }
}

/// Feuille « Colis scanné » des passages 1 et 3.
Future<StoreSheetAction?> showStoreReceivedSheet(
  BuildContext context,
  StoreScanState state,
) {
  final l = context.l10n;
  return DonyBottomSheet.show<StoreSheetAction>(
    context,
    title: l.storeScanSheetTitle,
    analyticsName: state.passage == StorePassage.arrivalReceive
        ? 'store/arrival-received'
        : 'store/departure-received',
    maskReplay: true,
    stickyBottom: Builder(
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DonyButton(
            key: const Key('store-received-confirm'),
            label: l.storeParcelReceived,
            iconAsset: 'check',
            variant: DonyButtonVariant.success,
            onPressed: () =>
                Navigator.of(context).pop(StoreSheetAction.confirm),
          ),
          // Problème au guichet (spec §9) : lien discret, le geste
          // principal reste « Colis reçu ».
          Center(
            child: TextButton.icon(
              key: const Key('store-report-issue'),
              onPressed: () =>
                  Navigator.of(context).pop(StoreSheetAction.reportIssue),
              icon: DonyIcon(
                'flag',
                size: 16,
                color: Theme.of(context).colorScheme.error,
              ),
              label: Text(
                l.storeIssueTitle,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.ellipsis,
              ),
              style: TextButton.styleFrom(
                foregroundColor: Theme.of(context).colorScheme.error,
                textStyle: Theme.of(context).textTheme.labelLarge,
              ),
            ),
          ),
        ],
      ),
    ),
    child: StoreReceivedScreen(state: state),
  );
}

/// « Prévenir {prénom} » (maquette 18) : le colis vient d'être reçu au
/// magasin d'arrivée et son destinataire n'a pas l'app. Deux boutons
/// empilés : « Prévenir par WhatsApp » (vert, en haut) et « Plus tard ».
/// L'URL WhatsApp n'est demandée qu'après le toucher.
Future<StoreSheetAction?> showStoreNotifySheet(
  BuildContext context,
  StoreScanState state,
) {
  final l = context.l10n;
  final cs = Theme.of(context).colorScheme;
  final tt = Theme.of(context).textTheme;
  final name = state.parcel?.visibleRecipientName ?? '';
  return DonyBottomSheet.show<StoreSheetAction>(
    context,
    title: name.isEmpty ? l.storeNotifyTitleNoName : l.storeNotifyTitle(name),
    analyticsName: 'store/notify-recipient',
    maskReplay: true,
    stickyBottom: Builder(
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DonyButton(
            key: const Key('store-notify-now'),
            label: l.storeNotifyButton,
            iconAsset: 'message-circle',
            variant: DonyButtonVariant.success,
            onPressed: () =>
                Navigator.of(context).pop(StoreSheetAction.notifyRecipient),
          ),
          const SizedBox(height: DonySpacing.sm),
          DonyButton(
            key: const Key('store-notify-later'),
            label: l.storeNotifyLater,
            variant: DonyButtonVariant.secondary,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StoreNoticeHeader(icon: 'check', text: l.storeNotifyLead(state.label)),
        const SizedBox(height: DonySpacing.base),
        Text(
          l.storeNotifyBody,
          style: tt.bodyMedium?.copyWith(
            color: cs.onSurfaceVariant,
            height: 1.5,
          ),
        ),
      ],
    ),
  );
}
