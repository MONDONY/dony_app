import 'dart:async' show unawaited;

import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/core/utils/contact_links.dart';
import 'package:dony/features/tracking/data/tracking_repository.dart';

/// Issue de « Prévenir par WhatsApp ».
enum StoreNotifyOutcome {
  /// WhatsApp ouvert sur le message prêt.
  opened,

  /// Lien reçu, mais aucune application ne l'a pris.
  notOpened,

  /// Le destinataire ne se prévient plus d'ici (422
  /// `recipient-not-notifiable`, 403, 404) : compte rattaché, colis livré.
  unavailable,

  /// Sans réseau : le lien n'a pas pu être demandé.
  offline,
  failed,
}

/// Prévient le destinataire sans compte d'un colis arrivé au magasin
/// (maquette 18) : demande l'URL `wa.me` au back au moment du toucher, puis
/// l'ouvre sur le téléphone du magasinier ([ContactLinkLauncher]).
///
/// Partagé par les cubits du guichet (livraison, écran après « Colis reçu »),
/// qui l'appellent : l'événement part donc du BLoC. Vie privée : l'URL porte
/// le numéro du destinataire ; elle n'est ni gardée, ni journalisée, ni dans
/// un événement, ni dans un message d'erreur.
Future<StoreNotifyOutcome> notifyStoreRecipient({
  required TrackingRepository tracking,
  required ContactLinkLauncher launcher,
  required AnalyticsService analytics,
  required String storeId,
  required String bidId,
}) async {
  void failed(String reason, [String? code]) => unawaited(
    analytics.logEvent(
      AnalyticsEvents.storeRecipientNotifyFailed,
      properties: {'reason': reason, 'error_code': code ?? 'none'},
    ),
  );

  final String url;
  try {
    url = await tracking.notifyLink(storeId: storeId, bidId: bidId);
  } catch (e) {
    final error = e is StateError ? null : unwrapDioError(e);
    switch (error) {
      case OfflineException() || TimeoutException() || NetworkException():
        failed('offline', error!.code);
        return StoreNotifyOutcome.offline;
      case ValidationException() || ForbiddenException() || NotFoundException():
        failed('not_notifiable', error!.code);
        return StoreNotifyOutcome.unavailable;
      default:
        failed('error', error?.code ?? 'unknown');
        return StoreNotifyOutcome.failed;
    }
  }
  final uri = Uri.tryParse(url);
  final opened = uri != null && await launcher.open(uri);
  if (!opened) {
    failed('not_opened');
    return StoreNotifyOutcome.notOpened;
  }
  // Même événement que l'expéditeur qui prévient son destinataire, sans
  // code dans le message (le destinataire apporte le sien).
  unawaited(
    analytics.logEvent(
      AnalyticsEvents.recipientNotified,
      properties: const {
        'source': 'store',
        'channel': 'whatsapp',
        'with_code': false,
        'status': 'ARRIVED',
      },
    ),
  );
  return StoreNotifyOutcome.opened;
}
