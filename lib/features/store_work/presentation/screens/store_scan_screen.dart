import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/error/error_presenter.dart';
import 'package:dony/features/store_work/bloc/store_scan_cubit.dart';
import 'package:dony/features/store_work/presentation/screens/handover_to_carrier_screen.dart';
import 'package:dony/features/store_work/presentation/screens/parcel_already_received_screen.dart';
import 'package:dony/features/store_work/presentation/screens/store_received_screen.dart';
import 'package:dony/features/store_work/presentation/screens/wrong_store_screen.dart';
import 'package:dony/features/store_work/presentation/widgets/store_parcel_card.dart';
import 'package:dony/features/tracking/data/models/scan_method.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// Choix fait dans une feuille d'un colis scanné au magasin.
enum StoreSheetAction {
  /// « Colis reçu » ou « Remettre ce colis ».
  confirm,

  /// « Remettre les {n} colis ».
  confirmBatch,

  /// « Voir le colis » : étapes du colis en lecture.
  viewParcel,

  /// « Vérifier mon identité ».
  verifyIdentity,

  /// Passage 4 : ouvrir « Livrer le colis » (écran à part, pas de feuille).
  deliver,

  /// « Prévenir par WhatsApp » (écran 18).
  notifyRecipient,

  /// « Signaler un problème » (passages 1 et 3).
  reportIssue,
}

/// Écran d'un colis scanné ou saisi au magasin, ouvert par l'onglet Suivi
/// (route `/tracking/store/:storeId`, caméra et saisie du numéro) d'après
/// [StoreScanState.status] : passage à faire, déjà reçu, mauvais magasin,
/// identité à vérifier, colis introuvable ou sans réseau.
Future<StoreSheetAction?> showStoreScanResult(
  BuildContext context,
  StoreScanState state,
) => switch (state.status) {
  // Livraison : son écran à pavé s'ouvre directement, sans feuille de plus.
  StoreScanStatus.ready when state.passage == StorePassage.deliver =>
    Future.value(StoreSheetAction.deliver),
  StoreScanStatus.ready when state.passage == StorePassage.handover =>
    showHandoverToCarrierSheet(context, state),
  StoreScanStatus.ready => showStoreReceivedSheet(context, state),
  StoreScanStatus.alreadyReceived ||
  StoreScanStatus.alreadyHandedOver ||
  StoreScanStatus.alreadyDelivered => showParcelAlreadyReceivedSheet(
    context,
    state,
  ),
  StoreScanStatus.notifyRecipient => showStoreNotifySheet(context, state),
  StoreScanStatus.wrongStore => showWrongStoreSheet(context, state),
  StoreScanStatus.kycRequired ||
  StoreScanStatus.notFound ||
  StoreScanStatus.offline ||
  StoreScanStatus.failure => _showMessageSheet(context, state),
  StoreScanStatus.idle || StoreScanStatus.searching => Future.value(),
};

/// Identité à vérifier, colis introuvable, sans réseau ou lecture ratée :
/// une phrase qui dit quoi faire et un seul bouton.
Future<StoreSheetAction?> _showMessageSheet(
  BuildContext context,
  StoreScanState state,
) {
  final l = context.l10n;
  final kyc = state.status == StoreScanStatus.kycRequired;
  final (String title, String body, String icon) = switch (state.status) {
    StoreScanStatus.kycRequired => (
      l.storeKycTitle,
      l.storeKycBody,
      'shield-check',
    ),
    StoreScanStatus.offline => (
      l.storeOfflineTitle,
      l.storeOfflineUnknownBody,
      'wifi-off',
    ),
    StoreScanStatus.failure => (
      l.storeFailureTitle,
      ErrorPresenter.resolve(state.error, l10n: l).message,
      'circle-alert',
    ),
    // Un QR lu n'a pas de numéro à vérifier.
    _ => (
      l.storeNotFoundTitle,
      state.method == ScanMethod.qr
          ? l.storeNotFoundQrBody
          : l.storeNotFoundBody,
      'search',
    ),
  };
  return DonyBottomSheet.show<StoreSheetAction>(
    context,
    title: title,
    analyticsName: kyc ? 'store/kyc-required' : null,
    stickyBottom: Builder(
      builder: (context) => kyc
          ? DonyButton(
              key: const Key('store-kyc-verify'),
              label: l.kycRequiredVerifyAction,
              iconAsset: 'shield-check',
              onPressed: () =>
                  Navigator.of(context).pop(StoreSheetAction.verifyIdentity),
            )
          : DonyButton(
              key: const Key('store-message-close'),
              label: l.commonClose,
              onPressed: () => Navigator.of(context).pop(),
            ),
    ),
    child: StoreNoticeHeader(
      key: const Key('store-scan-message'),
      icon: icon,
      text: body,
      warning: !kyc,
    ),
  );
}
