import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/content_categories/presentation/content_category_labels.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/data/models/bid_rejection_reason.dart';
import 'package:dony/features/matching/presentation/bid_labels.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/qr_sheet.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/retrait_code_sheet.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/return_code_sheet.dart';
import 'package:dony/features/matching/presentation/widgets/billet/talon_blocked_code_block.dart';
import 'package:dony/features/matching/presentation/widgets/billet/talon_code_renewal_request_block.dart';
import 'package:dony/features/matching/presentation/widgets/billet/talon_tracking_strip.dart';
import 'package:dony/features/matching/presentation/widgets/reject_reason_sheet.dart';
import 'package:dony/features/shopping/domain/shopping_cash.dart';
import 'package:dony/features/support/data/support_models.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Zone action + bande de suivi du talon bas du billet de colis.
///
/// Dispatcher : selon [bid.status] × [isSender], affiche le bon contenu
/// d'action (QR, code retrait, scan, confirmation, placeholder, done…).
/// Si le numéro de suivi est visible, la [TalonTrackingStrip] est toujours
/// ajoutée en bas, quelle que soit l'action. L'expéditeur le voit dès qu'il
/// existe ; le voyageur seulement à partir de la remise
/// ([travelerVisibleTrackingNumber]).
///
/// Le voyageur n'a plus de bouton « Lire les QR des étapes » (ACCEPTED à
/// ARRIVED) : le footer porte déjà « Lire le QR du colis » puis « Valider la
/// remise ». Avant la remise (ACCEPTED), l'expéditeur n'a le bouton « QR du
/// colis » que si le footer ne propose pas « Afficher le QR de remise »
/// ([showQrInTalon]). Sans zone d'action ni numéro (colis accepté, pas encore
/// remis), le talon ne rend rien et [ColisBillet] retire aussi la perforation
/// ([isShown]).
///
/// NOTE : les boutons [_QrTalonButton] et [_RetraitTalonButton] ouvrent
/// respectivement la [QrSheet] et la [RetraitCodeSheet] ; les BLoCs ambiants
/// (TrackingBloc / BidBloc) sont fournis par l'écran parent. Ce widget
/// n'injecte aucun [BlocProvider].
class BilletTalon extends StatelessWidget {
  final BidModel bid;
  final bool isSender;

  /// Expéditeur, colis ACCEPTED : le footer ne propose pas « Afficher le QR
  /// de remise » (paiement carte introuvable, déclaration d'absence en
  /// attente, voir `SenderStickyBar.leavesQrToTalon`), le talon porte alors
  /// le bouton « QR du colis » et son sous-titre. Ignoré aux autres statuts
  /// et côté voyageur.
  final bool showQrInTalon;

  const BilletTalon({
    super.key,
    required this.bid,
    required this.isSender,
    this.showQrInTalon = false,
  });

  /// Le talon a quelque chose à montrer : une zone d'action ou le numéro de
  /// suivi. Sinon (colis accepté pas encore remis, sans numéro côté
  /// expéditeur ; toujours côté voyageur ; statut inconnu de l'app, sans
  /// numéro), ni talon ni perforation. Lu sans construire la zone.
  static bool isShown(
    BidModel bid, {
    required bool isSender,
    bool showQrInTalon = false,
  }) => isSender
      ? _hasSenderAction(bid, showQrInTalon: showQrInTalon) ||
            bid.trackingNumber != null
      : _hasTravelerAction(bid) || travelerVisibleTrackingNumber(bid) != null;

  /// Statuts où les deux côtés ont une zone d'action : attente (décision,
  /// paiement), livraison, demande close.
  static const _actionStatuses = {
    'PENDING',
    'PAYMENT_ESCROWED',
    'AWAITING_PAYMENT',
    'CANCELLED',
    'REJECTED',
    'EXPIRED',
    'NO_SHOW',
    'PARCEL_REFUSED',
  };

  /// Statuts de la remise au retrait (HANDED_OVER à ARRIVED).
  static const _handedOverStatuses = {'HANDED_OVER', 'IN_TRANSIT', 'ARRIVED'};

  /// [_senderActionZone] rend une zone, sans la construire : en plus des
  /// statuts communs, la remise au retrait (QR, code de retrait), et le QR
  /// d'un colis accepté quand le footer le laisse au talon.
  static bool _hasSenderAction(BidModel bid, {required bool showQrInTalon}) =>
      _actionStatuses.contains(bid.status) ||
      _handedOverStatuses.contains(bid.status) ||
      (bid.status == 'ACCEPTED' && showQrInTalon);

  /// [_travelerActionZone] rend une zone, sans la construire : en plus des
  /// statuts communs, la remise au retrait seulement quand le code de
  /// retrait est à renouveler.
  static bool _hasTravelerAction(BidModel bid) =>
      _actionStatuses.contains(bid.status) ||
      travelerMustRequestPickupCode(bid);

  /// Vue voyageur : colis remis (HANDED_OVER à ARRIVED) dont le code de
  /// retrait est bloqué ou expiré (`pickupCodeRenewalNeeded`, FLUTTER-G2) :
  /// le talon propose de demander un nouveau code à l'expéditeur
  /// ([TalonCodeRenewalRequestBlock]). Lu aussi par « À traiter » de l'écran
  /// du trajet (`tripTodoFor`, inventaire #23).
  static bool travelerMustRequestPickupCode(BidModel bid) =>
      _handedOverStatuses.contains(bid.status) && bid.pickupCodeRenewalNeeded;

  @override
  Widget build(BuildContext context) {
    // Le voyageur ne voit le numéro de suivi qu'à partir de la remise.
    final trackingNumber = isSender
        ? bid.trackingNumber
        : travelerVisibleTrackingNumber(bid);
    final action = isSender
        ? _senderActionZone(bid, showQrInTalon: showQrInTalon)
        : _travelerActionZone(bid);
    // Le prédicat de [isShown] doit dire exactement si une zone existe.
    assert(
      (action != null) ==
          (isSender
              ? _hasSenderAction(bid, showQrInTalon: showQrInTalon)
              : _hasTravelerAction(bid)),
    );
    if (action == null && trackingNumber == null) {
      return const SizedBox.shrink();
    }

    // Sous la carte d'état (nouveau style, lot 2b) : les boutons QR et code
    // de retrait se posent sur l'écran, les autres contenus et le numéro de
    // suivi ont chacun leur carte.
    final zone = action;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (zone != null)
          _isBareButtons(zone)
              ? zone
              : DonyCard(
                  padding: const EdgeInsets.all(DonySpacing.base),
                  child: zone,
                ),
        if (trackingNumber != null) ...[
          if (zone != null) const SizedBox(height: DonySpacing.md),
          DonyCard(
            padding: const EdgeInsets.all(DonySpacing.base),
            child: TalonTrackingStrip(
              trackingNumber: trackingNumber,
              trackingToken: bid.trackingToken,
            ),
          ),
        ],
      ],
    );
  }

  /// Zone faite seulement des boutons QR / code de retrait côte à côte : ils
  /// se posent sans carte, comme les autres boutons de l'écran.
  static bool _isBareButtons(Widget zone) =>
      zone is Row || zone is _QrTalonButton;

  // ── Sender dispatch ─────────────────────────────────────────────────────────
  /// Zone d'action de l'expéditeur, `null` quand il n'y a rien à y mettre.
  static Widget? _senderActionZone(
    BidModel bid, {
    required bool showQrInTalon,
  }) {
    final status = bid.status;
    return switch (status) {
      // Carte pas encore payée : c'est à l'expéditeur d'agir (FLUTTER-G7).
      'PENDING' when bid.isAwaitingSenderCardPayment =>
        const _PendingPlaceholder(awaitingMyPayment: true),
      'PENDING' || 'PAYMENT_ESCROWED' => const _PendingPlaceholder(),
      // Offre mobile money acceptée par le voyageur : c'est à l'expéditeur
      // de payer (30 min), via « Payer par mobile money » dans la barre
      // collante. Le placeholder « en attente du voyageur » serait faux ici.
      'AWAITING_PAYMENT'
          when bid.paymentMethod == BidPaymentMethod.mobileMoney =>
        const _SenderAwaitingPaymentBlock(),
      'AWAITING_PAYMENT' => const _PendingPlaceholder(),
      // Décision du propriétaire : avant la remise, le QR s'ouvre depuis le
      // footer « Afficher le QR de remise » (feuille du QR, avec la consigne
      // « imprimer et coller sur le colis »), il ne reste que le numéro de
      // suivi. Quand le footer ne le propose pas (paiement carte introuvable,
      // déclaration d'absence en attente), le QR reste ici, avec son
      // sous-titre.
      'ACCEPTED' when showQrInTalon => _QrTalonButton(bid: bid, withHint: true),
      'ACCEPTED' => null,
      // Le code de retrait existe dès la remise (HANDED_OVER). Comme le QR,
      // il s'ouvre dans un bottom sheet : deux boutons côte à côte dans le
      // talon, le QR restant accessible jusqu'au retrait.
      // ARRIVED (voyageur arrivé à destination) se comporte comme IN_TRANSIT :
      // c'est justement le moment où le code de retrait sert le plus.
      // Un code expiré mais encore présent compte comme absent : le
      // voyageur ne peut plus s'en servir (FLUTTER-G2).
      // Achat en ligne : aucun QR sur le carton (le marchand l'a livré chez
      // le voyageur), seul le code de retrait sert.
      'HANDED_OVER' || 'IN_TRANSIT' || 'ARRIVED' when !bid.needsNewPickupCode =>
        bid.isShopping
            ? _RetraitTalonButton(bid: bid)
            : _TalonButtonPair(bid: bid),
      // Colis remis sans code : le serveur l'a effacé après trois essais
      // faux du voyageur, ou à l'expiration (FLUTTER-G1). Le QR seul
      // laissait le colis inconfirmable : l'expéditeur peut en générer un
      // nouveau ici.
      'HANDED_OVER' || 'IN_TRANSIT' || 'ARRIVED' => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!bid.isShopping) ...[
            _QrTalonButton(bid: bid),
            const SizedBox(height: DonySpacing.sm),
          ],
          TalonBlockedCodeBlock(
            bidId: bid.id,
            expired: bid.isPickupCodeExpired,
          ),
        ],
      ),
      // Livré : la carte d'état le dit déjà, seul le numéro de suivi reste.
      'COMPLETED' || 'DELIVERED' => null,
      'CANCELLED' => _CancelledBlock(bid: bid, isSender: true),
      'REJECTED' => _RejectedBlock(bid: bid, isSender: true),
      'EXPIRED' when bid.isExpiredAtHandoverDeadline =>
        const _HandoverDeadlineExpiredBlock(isSender: true),
      'NO_SHOW' || 'PARCEL_REFUSED' || 'EXPIRED' => _ClosedBlock(
        status: status,
        isSender: true,
        cashOnDelivery: shoppingCashOnDelivery(bid),
      ),
      _ => null,
    };
  }

  // ── Traveler dispatch ───────────────────────────────────────────────────────
  /// Zone d'action du voyageur, `null` quand il n'y a rien à y mettre.
  static Widget? _travelerActionZone(BidModel bid) {
    final status = bid.status;
    return switch (status) {
      'PENDING' || 'PAYMENT_ESCROWED' => _TravelerDecisionSummary(bid: bid),
      // Voyageur vient d'accepter une offre mobile money : l'expéditeur a
      // 30 min pour séquestrer via pawaPay. Rien à faire ici tant que le
      // paiement n'est pas séquestré (le bid repasse alors en ACCEPTED) —
      // simple repère visuel, jamais d'action de scan.
      'AWAITING_PAYMENT' => const _TravelerAwaitingPaymentBlock(),
      // Code de retrait bloqué ou expiré (FLUTTER-G2) : seul l'expéditeur
      // peut en générer un nouveau, le voyageur le lui demande d'ici. Sur un
      // back antérieur, le drapeau reste faux et le talon ne change pas.
      'HANDED_OVER' || 'IN_TRANSIT' || 'ARRIVED'
          when bid.pickupCodeRenewalNeeded =>
        TalonCodeRenewalRequestBlock(bidId: bid.id),
      // ACCEPTED à ARRIVED : plus de bouton des étapes de scan, le footer
      // porte « Lire le QR du colis » puis « Valider la remise » (et le menu
      // ⋮ « Scanner le transit »). Il ne reste que le numéro de suivi, à
      // partir de la remise.
      'ACCEPTED' || 'HANDED_OVER' || 'IN_TRANSIT' || 'ARRIVED' => null,
      // Livré : la carte d'état le dit déjà, seul le numéro de suivi reste.
      'COMPLETED' || 'DELIVERED' => null,
      'CANCELLED' => _CancelledBlock(bid: bid, isSender: false),
      'REJECTED' => _RejectedBlock(bid: bid, isSender: false),
      'EXPIRED' when bid.isExpiredAtHandoverDeadline =>
        const _HandoverDeadlineExpiredBlock(isSender: false),
      // Statuts terminaux sans bloc dédié : sans cela la zone du talon restait
      // vide et rien n'expliquait pourquoi la demande ne bouge plus.
      'NO_SHOW' || 'PARCEL_REFUSED' || 'EXPIRED' => _ClosedBlock(
        status: status,
        isSender: false,
        cashOnDelivery: shoppingCashOnDelivery(bid),
      ),
      _ => null,
    };
  }
}

/// any / CANCELLED — selon l'état de la restitution (annulation après remise, D7) :
/// - colis restitué → bloc « Colis restitué » ;
/// - retour en attente → action code de retour (afficher côté expéditeur, saisir
///   côté voyageur) ;
/// - sinon (annulation pré-remise classique) → message terminal neutre.
class _CancelledBlock extends StatelessWidget {
  final BidModel bid;
  final bool isSender;

  const _CancelledBlock({required this.bid, required this.isSender});

  /// Trajets proposés à l'expéditeur (jamais au voyageur) : annulation du
  /// trajet ou du transport, et depuis la décision du propriétaire, colis
  /// annulé après remise (pendant et après son retour).
  bool get _showRematch =>
      isSender &&
      bid.tripCancellationId != null &&
      bid.tripCancellationRematchStatus == 'SUGGESTED';

  @override
  Widget build(BuildContext context) {
    // Annulation décidée par l'équipe (FLUTTER-R4) : motif et contact du
    // support en tête. Le retour du colis ou les trajets alternatifs, s'il y
    // en a, restent proposés dessous. Un ancien back laisse le marqueur nul.
    final team = TeamCancellationReason.fromCode(bid.rejectionReason);
    if (team == null) return _buildDefault(context);
    final teamBlock = _TeamCancelledBlock(
      bid: bid,
      isSender: isSender,
      reason: team,
    );
    final hasFollowUp =
        bid.isParcelReturned || bid.isAwaitingReturn || _showRematch;
    if (!hasFollowUp) return teamBlock;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        teamBlock,
        const SizedBox(height: DonySpacing.sm),
        _buildDefault(context),
      ],
    );
  }

  Widget _buildDefault(BuildContext context) {
    if (bid.isParcelReturned) {
      if (!_showRematch) return const _ReturnedBlock();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _ReturnedBlock(),
          _RematchCta(
            tripCancellationId: bid.tripCancellationId!,
            parcelReturn: true,
          ),
        ],
      );
    }
    final l = context.l10n;
    if (!bid.isAwaitingReturn) {
      // Annulation classique (pré-remise) : cas terminal simple. Le voyageur a
      // annulé son trajet (jamais no-show, cf. BidResponse.tripCancellationId
      // côté backend) et des trajets alternatifs sont disponibles → propose le
      // rematch à l'expéditeur.
      if (_showRematch) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _TerminalBlock(),
            const SizedBox(height: DonySpacing.sm),
            _RematchCta(tripCancellationId: bid.tripCancellationId!),
          ],
        );
      }
      if (bid.rejectionReason == kCancelledBeforePaymentReason) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _CancelledBeforePaymentLine(isSender: isSender),
            const _TerminalBlock(),
          ],
        );
      }
      return const _TerminalBlock();
    }
    final cs = Theme.of(context).colorScheme;
    final returnButton = OutlinedButton.icon(
      onPressed: () => isSender
          ? ReturnCodeSheet.show(context, bid: bid)
          : ReturnEntrySheet.show(context, bid: bid),
      icon: DonyIcon(
        isSender ? 'key-round' : 'clipboard-check',
        size: 20,
        color: cs.primary,
      ),
      label: Text(
        isSender ? l.ticketReturnCodeButton : l.ticketConfirmReturnButton,
        textAlign: TextAlign.center,
      ),
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: DonySpacing.md),
      ),
    );
    if (!_showRematch) return returnButton;
    // Retour en attente : le code d'abord, puis les trajets pour renvoyer le
    // colis une fois récupéré.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        returnButton,
        const SizedBox(height: DonySpacing.sm),
        _RematchCta(
          tripCancellationId: bid.tripCancellationId!,
          parcelReturn: true,
        ),
      ],
    );
  }
}

/// sender / REJECTED — message terminal ; si le bid a été refusé suite à
/// l'annulation du transport par le voyageur (annonce non annulée,
/// `bid.tripCancellationId` renseigné côté back) et que le rematch est
/// encore disponible, propose les trajets alternatifs à l'expéditeur, comme
/// pour [_CancelledBlock]. Côté voyageur, jamais de CTA.
class _RejectedBlock extends StatelessWidget {
  final BidModel bid;
  final bool isSender;

  const _RejectedBlock({required this.bid, required this.isSender});

  @override
  Widget build(BuildContext context) {
    final showRematch =
        isSender &&
        bid.tripCancellationId != null &&
        bid.tripCancellationRematchStatus == 'SUGGESTED';
    // Motif choisi par le voyageur (FLUTTER-AF), absent pour un refus
    // automatique ou d'une ancienne version de l'app.
    final reason = BidRejectionReason.fromCode(bid.rejectionReason);
    if (!showRematch && reason == null) return const _TerminalBlock();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (reason != null) _RejectionReasonLine(reason: reason),
        const _TerminalBlock(),
        if (showRematch) ...[
          const SizedBox(height: DonySpacing.sm),
          _RematchCta(tripCancellationId: bid.tripCancellationId!),
        ],
      ],
    );
  }
}

/// Motif posé par yadony-back sur une demande annulée par l'expéditeur
/// avant paiement (`POST /bids/{id}/cancel-before-payment`).
const kCancelledBeforePaymentReason = 'SENDER_CANCELLED_BEFORE_PAYMENT';

/// « Vous avez annulé… » / « L'expéditeur a annulé… avant le paiement ».
class _CancelledBeforePaymentLine extends StatelessWidget {
  final bool isSender;

  const _CancelledBeforePaymentLine({required this.isSender});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final l = context.l10n;
    return Padding(
      padding: const EdgeInsets.only(top: DonySpacing.sm),
      child: Text(
        isSender
            ? l.billetCancelledBeforePaymentSender
            : l.billetCancelledBeforePaymentTraveler,
        key: const Key('billet-cancelled-before-payment'),
        textAlign: TextAlign.center,
        style: tt.bodyMedium?.copyWith(
          color: cs.onSurface,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// any / CANCELLED par l'équipe Yadony (FLUTTER-R4, yadony-back #567) :
/// « Annulé par l'équipe Yadony », le motif public s'il y en a un, puis
/// « Contacter le support », qui ouvre une demande préremplie sur ce colis.
///
/// Le remboursement n'est jamais affirmé : l'app ne sait pas si le paiement a
/// eu lieu (carte pas encore payée, par exemple). La ligne reste au
/// conditionnel, et disparaît pour un colis payé en espèces, hors de l'app.
class _TeamCancelledBlock extends StatelessWidget {
  final BidModel bid;
  final bool isSender;
  final TeamCancellationReason reason;

  const _TeamCancelledBlock({
    required this.bid,
    required this.isSender,
    required this.reason,
  });

  String _detail(AppLocalizations l) {
    final paidInApp = bid.paymentMethod != BidPaymentMethod.cash;
    if (!isSender) {
      return switch (reason) {
        TeamCancellationReason.travelerUnavailable =>
          l.billetTeamCancelledTravelerUnavailableTraveler,
        TeamCancellationReason.cancelled => l.billetTeamCancelledContactHint,
      };
    }
    return switch (reason) {
      TeamCancellationReason.travelerUnavailable when paidInApp =>
        '${l.billetTeamCancelledTravelerUnavailableSender} '
            '${l.billetTeamCancelledRefundSender}',
      TeamCancellationReason.travelerUnavailable =>
        l.billetTeamCancelledTravelerUnavailableSender,
      TeamCancellationReason.cancelled when paidInApp =>
        l.billetTeamCancelledRefundSender,
      TeamCancellationReason.cancelled => l.billetTeamCancelledContactHint,
    };
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final l = context.l10n;
    return Column(
      key: const Key('billet-team-cancelled'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: DonySpacing.sm),
        DonyIcon('shield', size: 22, color: cs.onSurfaceVariant),
        const SizedBox(height: DonySpacing.xs),
        Text(
          l.billetTeamCancelledTitle,
          textAlign: TextAlign.center,
          style: tt.titleSmall?.copyWith(
            color: cs.onSurface,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: DonySpacing.xs),
        Text(
          _detail(l),
          key: const Key('billet-team-cancelled-detail'),
          textAlign: TextAlign.center,
          style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
        ),
        const SizedBox(height: DonySpacing.md),
        _TeamSupportCta(bid: bid, isSender: isSender),
      ],
    );
  }
}

/// « Contacter le support » : ouvre `/support` avec une demande préremplie
/// (catégorie Colis, sujet portant le numéro du colis, message d'amorce).
/// L'utilisateur relit et modifie avant d'envoyer : aucun ticket n'est créé
/// sans qu'il touche « Envoyer ».
class _TeamSupportCta extends StatelessWidget {
  final BidModel bid;
  final bool isSender;

  const _TeamSupportCta({required this.bid, required this.isSender});

  /// Numéro de suivi, sinon le début de l'identifiant (lisible par l'équipe).
  /// Le voyageur ne voit le numéro qu'à partir de la remise
  /// ([travelerVisibleTrackingNumber]) : sur un colis annulé, il n'y a droit
  /// qu'à l'identifiant.
  String get _parcelNumber {
    final tracking =
        (isSender ? bid.trackingNumber : travelerVisibleTrackingNumber(bid))
            ?.trim();
    if (tracking != null && tracking.isNotEmpty) return tracking;
    final id = bid.id;
    return (id.length > 8 ? id.substring(0, 8) : id).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final l = context.l10n;
    return OutlinedButton.icon(
      key: const Key('billet-team-support-cta'),
      onPressed: () => context.push(
        '/support',
        extra: SupportTicketDraft(
          category: 'PACKAGE',
          subject: l.billetTeamCancelledSupportSubject(_parcelNumber),
          message: l.billetTeamCancelledSupportMessage,
          origin: 'team_cancelled_parcel',
        ),
      ),
      icon: DonyIcon('headset', size: 20, color: cs.primary),
      label: Text(l.supportContactCta, textAlign: TextAlign.center),
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: DonySpacing.md),
      ),
    );
  }
}

/// « Motif du voyageur : … » au-dessus du message terminal d'un refus.
class _RejectionReasonLine extends StatelessWidget {
  final BidRejectionReason reason;

  const _RejectionReasonLine({required this.reason});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final l = context.l10n;
    return Padding(
      padding: const EdgeInsets.only(top: DonySpacing.sm),
      child: Text(
        l.bidRejectionReasonShown(bidRejectionReasonLabel(l, reason)),
        key: const Key('billet-rejection-reason'),
        textAlign: TextAlign.center,
        style: tt.bodyMedium?.copyWith(
          color: cs.onSurface,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// Bouton partagé « Voir les trajets alternatifs » — CTA rematch proposé à
/// l'expéditeur quand le voyageur a annulé son transport (bid CANCELLED ou
/// REJECTED, `tripCancellationRematchStatus == 'SUGGESTED'`). Ouvre l'écran
/// de recherche d'alternatives pour la [tripCancellationId] concernée.
/// Utilisé par [_CancelledBlock] et [_RejectedBlock].
class _RematchCta extends StatelessWidget {
  final String tripCancellationId;

  /// Colis remis puis annulé : l'écran l'annonce « à récupérer ».
  final bool parcelReturn;

  const _RematchCta({
    required this.tripCancellationId,
    this.parcelReturn = false,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return OutlinedButton.icon(
      key: const Key('billet-rematch-cta'),
      onPressed: () => context.push(
        parcelReturn
            ? '/cancellations/$tripCancellationId/rematch?retour=1'
            : '/cancellations/$tripCancellationId/rematch',
      ),
      icon: DonyIcon('route', size: 20, color: cs.primary),
      label: Text(
        context.l10n.ticketViewAlternativeTripsButton,
        textAlign: TextAlign.center,
      ),
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: DonySpacing.md),
      ),
    );
  }
}

/// any / CANCELLED + colis restitué — check vert + « Colis restitué ».
class _ReturnedBlock extends StatelessWidget {
  const _ReturnedBlock();

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: DonySpacing.sm),
        DonyIcon('circle-check', size: 40, color: cs.success),
        const SizedBox(height: DonySpacing.sm),
        Text(
          context.l10n.ticketParcelReturnedLabel,
          textAlign: TextAlign.center,
          style: tt.bodyMedium?.copyWith(
            color: cs.success,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: DonySpacing.sm),
      ],
    );
  }
}

// ── Inline helper widgets ─────────────────────────────────────────────────────

/// sender / HANDED_OVER · IN_TRANSIT · ARRIVED — bouton d'ouverture de la
/// [QrSheet] (QR du colis à présenter ou à coller). Libellé court : il tient
/// à côté du « Code de retrait » ([Expanded]).
///
/// sender / ACCEPTED, quand le footer ne propose pas le QR ([withHint]) :
/// seul en pleine largeur, avec la précision « À présenter ou coller sur le
/// colis » en sous-titre plus petit sous le libellé.
class _QrTalonButton extends StatelessWidget {
  final BidModel bid;
  final bool withHint;

  const _QrTalonButton({required this.bid, this.withHint = false});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = context.l10n.ticketQrButtonCompact;
    return FilledButton.icon(
      onPressed: () => QrSheet.show(context, bidId: bid.id, status: bid.status),
      icon: DonyIcon('qr-code', size: 20, color: cs.primary),
      label: withHint
          ? Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(text),
                Text(
                  context.l10n.ticketQrButtonSubtitle,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                ),
              ],
            )
          : Text(text, textAlign: TextAlign.center),
      style: _talonButtonStyle(context),
    );
  }
}

/// « QR du colis » et « Code de retrait » : côte à côte quand les deux
/// libellés tiennent sur une ligne à leur taille normale, empilés en pleine
/// largeur sinon (texte agrandi, écran étroit). Jamais de libellé coupé sur
/// deux lignes ni rétréci.
class _TalonButtonPair extends StatelessWidget {
  const _TalonButtonPair({required this.bid});

  final BidModel bid;

  /// Icône (20) + écart icône-libellé (8) + marges horizontales du bouton.
  static const double _chrome = 20 + 8 + 2 * DonySpacing.md;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final style = Theme.of(context).textTheme.labelLarge;
    final scaler = MediaQuery.textScalerOf(context);
    final direction = Directionality.of(context);
    double labelWidth(String text) {
      final painter = TextPainter(
        text: TextSpan(text: text, style: style),
        textDirection: direction,
        textScaler: scaler,
        maxLines: 1,
      )..layout();
      final width = painter.width;
      painter.dispose();
      return width;
    }

    final widest = [
      l10n.ticketQrButtonCompact,
      l10n.ticketPickupCode,
    ].map(labelWidth).reduce((a, b) => a > b ? a : b);

    return LayoutBuilder(
      builder: (context, constraints) {
        final half = (constraints.maxWidth - DonySpacing.sm) / 2;
        // Un pixel de marge : la mesure et la mise en page n'arrondissent pas
        // toujours pareil.
        if (widest + _chrome + 1 <= half) {
          return Row(
            children: [
              Expanded(child: _QrTalonButton(bid: bid)),
              const SizedBox(width: DonySpacing.sm),
              Expanded(child: _RetraitTalonButton(bid: bid)),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _RetraitTalonButton(bid: bid),
            const SizedBox(height: DonySpacing.sm),
            _QrTalonButton(bid: bid),
          ],
        );
      },
    );
  }
}

/// Bouton talon en pilule bleu clair (nouveau style, lot 2b) : secondaire,
/// sans contour, sauf en contraste élevé (contour `outline`, 1,5).
ButtonStyle _talonButtonStyle(BuildContext context) {
  final cs = Theme.of(context).colorScheme;
  return FilledButton.styleFrom(
    backgroundColor: cs.primaryContainer,
    foregroundColor: cs.primary,
    padding: const EdgeInsets.symmetric(
      horizontal: DonySpacing.md,
      vertical: DonySpacing.md,
    ),
    side: context.a11y.highContrast
        ? BorderSide(color: cs.outline, width: 1.5)
        : null,
  );
}

/// Bouton talon « Code de retrait » — ouvre la [RetraitCodeSheet].
///
/// Même comportement que [_QrTalonButton] : un bottom sheet porte le contenu
/// (digits, copier, régénérer, explication).
class _RetraitTalonButton extends StatelessWidget {
  final BidModel bid;

  const _RetraitTalonButton({required this.bid});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return FilledButton.icon(
      onPressed: () => RetraitCodeSheet.show(context, bid: bid),
      icon: DonyIcon('key-round', size: 20, color: cs.primary),
      label: Text(context.l10n.ticketPickupCode, textAlign: TextAlign.center),
      style: _talonButtonStyle(context),
    );
  }
}

/// sender / PENDING — Hourglass + "En attente de confirmation du voyageur",
/// ou "En attente de votre paiement" pour un colis carte pas encore payé.
class _PendingPlaceholder extends StatelessWidget {
  const _PendingPlaceholder({this.awaitingMyPayment = false});

  final bool awaitingMyPayment;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: DonySpacing.sm),
        DonyIcon('hourglass', size: 32, color: cs.onSurfaceVariant),
        const SizedBox(height: DonySpacing.sm),
        Text(
          awaitingMyPayment
              ? context.l10n.ticketAwaitingSenderCardPayment
              : context.l10n.ticketAwaitingTravelerConfirmation,
          textAlign: TextAlign.center,
          style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
        ),
        const SizedBox(height: DonySpacing.sm),
      ],
    );
  }
}

/// traveler / AWAITING_PAYMENT — Hourglass + « En attente du paiement de
/// l'expéditeur ». L'expéditeur a jusqu'à 30 min pour séquestrer son
/// paiement mobile money : rien à faire côté voyageur ici, juste un repère
/// visuel le temps que le statut évolue (ACCEPTED au séquestre, annulation
/// automatique sinon).
/// Côté expéditeur, offre mobile money acceptée : le voyageur a confirmé, il
/// reste à payer depuis la barre collante du détail (30 min).
class _SenderAwaitingPaymentBlock extends StatelessWidget {
  const _SenderAwaitingPaymentBlock();

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: DonySpacing.sm),
        DonyIcon('smartphone', size: 32, color: cs.primary),
        const SizedBox(height: DonySpacing.sm),
        Text(
          context.l10n.ticketSenderAwaitingMobileMoneyHint,
          textAlign: TextAlign.center,
          style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
        ),
        const SizedBox(height: DonySpacing.sm),
      ],
    );
  }
}

class _TravelerAwaitingPaymentBlock extends StatelessWidget {
  const _TravelerAwaitingPaymentBlock();

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: DonySpacing.sm),
        DonyIcon('hourglass', size: 32, color: cs.onSurfaceVariant),
        const SizedBox(height: DonySpacing.sm),
        Text(
          context.l10n.ticketTravelerAwaitingPayment,
          textAlign: TextAlign.center,
          style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
        ),
        const SizedBox(height: DonySpacing.sm),
      ],
    );
  }
}

/// any / REJECTED or CANCELLED (et NO_SHOW / PARCEL_REFUSED / EXPIRED, sous
/// leur motif) — muted terminal message.
class _TerminalBlock extends StatelessWidget {
  const _TerminalBlock();

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: DonySpacing.sm),
      child: Text(
        context.l10n.ticketRequestClosedMessage,
        textAlign: TextAlign.center,
        style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
      ),
    );
  }
}

/// any / NO_SHOW, PARCEL_REFUSED, EXPIRED (hors date limite de dépôt) :
/// le motif, avec le vocabulaire du tampon, puis le message terminal commun.
/// Seul le refus du colis change de point de vue : l'expéditeur lit que c'est
/// le voyageur qui l'a refusé. Aucune ligne de remboursement : l'app ne sait
/// pas ce que ces statuts ont remboursé.
///
/// Commande en ligne payée en espèces à la livraison ([cashOnDelivery]) :
/// rien ne se remet en main propre au départ, le colis est refusé à sa
/// réception par le voyageur (jamais « à la remise »).
class _ClosedBlock extends StatelessWidget {
  final String status;
  final bool isSender;
  final bool cashOnDelivery;

  const _ClosedBlock({
    required this.status,
    required this.isSender,
    this.cashOnDelivery = false,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final l = context.l10n;
    final reason = switch (status) {
      'NO_SHOW' => l.ticketClosedNoShowReason,
      'PARCEL_REFUSED' when cashOnDelivery =>
        isSender
            ? l.shoppingCashRefusedReasonSender
            : l.shoppingCashRefusedReason,
      'PARCEL_REFUSED' =>
        isSender
            ? l.ticketClosedParcelRefusedReasonSender
            : l.ticketClosedParcelRefusedReason,
      _ => l.ticketClosedExpiredReason,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: DonySpacing.sm),
          child: Text(
            reason,
            key: const Key('billet-closed-reason'),
            textAlign: TextAlign.center,
            style: tt.bodyMedium?.copyWith(
              color: cs.onSurface,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const _TerminalBlock(),
      ],
    );
  }
}

/// any / EXPIRED à la date limite de dépôt (FLUTTER-GA) : la demande, jamais
/// acceptée, a été annulée automatiquement par le serveur. L'expéditeur lit
/// qu'il est remboursé intégralement (Yadony ne retient jamais rien).
class _HandoverDeadlineExpiredBlock extends StatelessWidget {
  final bool isSender;

  const _HandoverDeadlineExpiredBlock({required this.isSender});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final l = context.l10n;
    return Padding(
      key: const Key('billet-handover-deadline-expired'),
      padding: const EdgeInsets.symmetric(vertical: DonySpacing.sm),
      child: Column(
        children: [
          DonyIcon('calendar-x', size: 22, color: cs.onSurfaceVariant),
          const SizedBox(height: DonySpacing.xs),
          Text(
            l.ticketHandoverDeadlineExpiredTitle,
            textAlign: TextAlign.center,
            style: tt.titleSmall?.copyWith(
              color: cs.onSurface,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: DonySpacing.xs),
          Text(
            isSender
                ? l.ticketHandoverDeadlineExpiredSender
                : l.ticketHandoverDeadlineExpiredTraveler,
            textAlign: TextAlign.center,
            style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

/// traveler / PENDING — 3 mini-stats : poids, valeur, catégorie.
class _TravelerDecisionSummary extends StatelessWidget {
  final BidModel bid;
  const _TravelerDecisionSummary({required this.bid});

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final l = context.l10n;

    final weight = bid.displayWeightKg != null
        ? '${bid.displayWeightKg!.toStringAsFixed(1)} kg'
        : '-';
    final category = bid.contentCategory != null
        ? contentCategoriesDisplayName(l, bid.contentCategory!)
        : '-';

    return Row(
      children: [
        _MiniStat(value: weight, label: l.ticketMiniStatWeightLabel, tt: tt),
        _MiniStat(
          value: category,
          label: l.ticketMiniStatCategoryLabel,
          tt: tt,
          // Achat en ligne : le nom des articles.
          masked: bid.isShopping,
        ),
      ],
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String value;
  final String label;
  final TextTheme tt;

  /// Valeur masquée dans le replay de session.
  final bool masked;

  const _MiniStat({
    required this.value,
    required this.label,
    required this.tt,
    this.masked = false,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Expanded(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // FittedBox scaleDown : une catégorie longue (« Médicaments »,
          // « Électronique ») rétrécit au lieu de s'ellipser en « Médi… » ;
          // une valeur courte garde sa taille. Une seule ligne pour ne pas
          // désaligner les 3 colonnes du talon.
          FittedBox(
            fit: BoxFit.scaleDown,
            child: DonyReplayMask(
              enabled: masked,
              child: Text(
                value,
                textAlign: TextAlign.center,
                maxLines: 1,
                style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
          ),
          const SizedBox(height: DonySpacing.xs),
          Text(
            label,
            textAlign: TextAlign.center,
            // bodySmall = 12px — plancher HIG ≥ 12px
            style: tt.bodySmall?.copyWith(
              color: cs.onSurfaceVariant,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }
}
