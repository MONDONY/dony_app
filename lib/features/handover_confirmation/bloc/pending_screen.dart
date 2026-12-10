import 'package:dony/features/handover_confirmation/data/models/pending_confirmation.dart';
import 'package:equatable/equatable.dart';

/// `kind` que l'app sait afficher. Chaque lot ajoute les siens ; un `kind`
/// absent d'ici n'ouvre jamais la fenêtre.
const Set<PendingConfirmationKind> kSupportedPendingKinds = {
  PendingConfirmationKind.askSenderHandover,
  PendingConfirmationKind.confirmHandover,
  PendingConfirmationKind.askTravelerDelivery,
  PendingConfirmationKind.confirmDelivery,
  PendingConfirmationKind.handoverDeniedNotice,
  PendingConfirmationKind.deliveryDenied,
  PendingConfirmationKind.askExternalDelivery,
};

/// Écran que la fenêtre des confirmations montre.
sealed class PendingScreen extends Equatable {
  const PendingScreen();

  PendingConfirmationKind get kind;

  /// Lignes affichées, dans l'ordre du back.
  List<PendingConfirmation> get items;

  /// Offres des lignes (une ligne hors Yadony n'en a pas).
  List<String> get bidIds => [
    for (final i in items)
      if (i.bidId != null) i.bidId!,
  ];

  /// Déclarations des lignes (une ligne hors Yadony n'en a pas).
  List<String> get declarationIds => [
    for (final i in items)
      if (i.declarationId != null) i.declarationId!,
  ];

  /// Identifiant de chaque ligne, colis hors Yadony compris : clé de l'écran.
  List<String> get rowKeys => [for (final i in items) i.rowKey];
}

/// Une seule ligne : écrans 1, 5, 6, 7, 8 et HY8 (colis hors Yadony).
final class SinglePendingScreen extends PendingScreen {
  const SinglePendingScreen(this.item);

  final PendingConfirmation item;

  @override
  PendingConfirmationKind get kind => item.kind;

  @override
  List<PendingConfirmation> get items => [item];

  @override
  List<Object?> get props => [item];
}

/// Remises à confirmer par le voyageur pour un même trajet : écran 2.
final class HandoverGroupScreen extends PendingScreen {
  const HandoverGroupScreen(this.announcementId, this.items);

  final String announcementId;

  @override
  final List<PendingConfirmation> items;

  @override
  PendingConfirmationKind get kind => PendingConfirmationKind.confirmHandover;

  @override
  List<Object?> get props => [announcementId, items];
}

/// Écran à montrer pour [items] (ordre du back : déclaration la plus
/// ancienne d'abord), `null` quand rien ne bloque.
///
/// Les `kind` hors de [supported] sont ignorés, comme les questions reportées
/// par « Pas encore » dont `snoozedUntil` est encore à venir : la ligne reste
/// dans la liste, seule la fenêtre attend (aucun report local). Une tête
/// `CONFIRM_HANDOVER` regroupe toutes les remises à confirmer du même trajet,
/// dans l'ordre reçu.
PendingScreen? resolvePendingScreen(
  List<PendingConfirmation> items, {
  required Set<PendingConfirmationKind> supported,
  required DateTime now,
}) {
  final visible = [
    for (final item in items)
      if (supported.contains(item.kind) && !_snoozed(item, now)) item,
  ];
  if (visible.isEmpty) return null;
  final head = visible.first;
  if (head.kind != PendingConfirmationKind.confirmHandover) {
    return SinglePendingScreen(head);
  }
  return HandoverGroupScreen(head.announcementId, [
    for (final item in visible)
      if (item.kind == PendingConfirmationKind.confirmHandover &&
          item.announcementId == head.announcementId)
        item,
  ]);
}

bool _snoozed(PendingConfirmation item, DateTime now) {
  final until = item.snoozedUntil;
  return item.kind.isQuestion && until != null && until.isAfter(now);
}
