import 'package:dony/core/design/design_system.dart';
import 'package:dony/features/handover_confirmation/presentation/declaration_labels.dart'
    show firstNameOf;
import 'package:dony/features/handover_confirmation/presentation/parcel/declaration_card.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/sender_alerts.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/sender_detail_body.dart'
    show RatingDoneBadge;
import 'package:dony/features/matching/presentation/widgets/billet/talon_blocked_code_block.dart';
import 'package:dony/features/payments/data/models/payment_model.dart';
import 'package:dony/features/shopping/domain/shopping_parcel_progress.dart';
import 'package:dony/features/shopping/domain/shopping_parcel_track.dart';
import 'package:dony/features/shopping/domain/shopping_reached_step.dart';
import 'package:dony/features/shopping/domain/shopping_sender_step.dart';
import 'package:dony/features/shopping/presentation/parcel/shopping_parcel_address.dart';
import 'package:dony/features/shopping/presentation/parcel/shopping_parcel_dates.dart';
import 'package:dony/features/shopping/presentation/parcel/shopping_parcel_head.dart';
import 'package:dony/features/shopping/presentation/parcel/shopping_parcel_lines.dart';
import 'package:dony/features/shopping/presentation/shopping_reached_log.dart';
import 'package:dony/features/shopping/presentation/shopping_reception_card.dart';
import 'package:dony/features/shopping/presentation/track/shopping_deferred_cards.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

/// Fiche d'un achat en ligne, côté client, sur un seul écran : où il en est, ce
/// qui attend une réponse, l'adresse du voyageur (à commander) ou les quatre
/// dates (commandé), puis une ligne par sujet ([ShoppingParcelLines]).
///
/// Même interface que `SenderDetailBody`, qu'elle remplace quand [shows] est
/// vrai. Le profil et le contact du voyageur sont dans la discussion.
///
/// Requiert les BLoCs de l'écran : `CancellationBloc`, `ConversationOpenBloc`,
/// `TrackingBloc` et `BidBloc`.
class ShoppingParcelBody extends StatefulWidget {
  const ShoppingParcelBody({
    super.key,
    required this.bid,
    this.focusSupplement = false,
    this.focusAmendment = false,
    this.existingPayment,
    this.paymentLoaded = false,
  });

  final BidModel bid;

  /// Ouvert depuis `?action=supplement` : l'encart du supplément est amené à
  /// l'écran.
  final bool focusSupplement;

  /// Ouvert depuis `?action=amendment` : la modification s'ouvre, ou sa carte
  /// est amenée à l'écran.
  final bool focusAmendment;

  /// Paiement lu par l'écran, nul tant qu'il ne l'est pas ou s'il est
  /// introuvable ([paymentLoaded]).
  final PaymentModel? existingPayment;
  final bool paymentLoaded;

  /// Achat en ligne réservé, en route ou remis.
  static bool shows(BidModel bid) => shoppingParcelOnOneScreen(bid);

  @override
  State<ShoppingParcelBody> createState() => _ShoppingParcelBodyState();
}

class _ShoppingParcelBodyState extends State<ShoppingParcelBody>
    with SenderAlerts {
  @override
  BidModel get alertsBid => widget.bid;

  @override
  bool get alertsFocusSupplement => widget.focusSupplement;

  @override
  bool get alertsFocusAmendment => widget.focusAmendment;

  static const _withTraveler = {'HANDED_OVER', 'IN_TRANSIT', 'ARRIVED'};

  @override
  Widget build(BuildContext context) {
    final bid = widget.bid;
    final shopping = bid.shopping;
    final track = shoppingTrackOf(bid);
    final awaitsOrder = shoppingAwaitsOrder(bid);
    final address = awaitsOrder ? shopping?.receptionAddress : null;
    final h = DonyLayout.hPadding(context);

    ShoppingReachedLog.log(
      context,
      bidId: bid.id,
      step: shoppingReachedStepOf(bid),
      merchantCode: shopping?.merchantCode,
      merchantName: shopping?.merchantName,
    );

    // Chaque bloc porte une clé : un bloc qui apparaît ou disparaît ne remonte
    // pas les autres, et ne rejoue pas leur entrée.
    final blocks = <(String, Widget)>[
      ('head', ShoppingParcelHead(bid: bid, track: track)),
      ...senderAlertSections(),
      // Problème signalé par le voyageur : son motif, son mot et ses photos.
      if (shopping?.reception?.conform == false)
        (
          'reception',
          ShoppingReceptionCard(
            bid: bid,
            travelerFirstName: firstNameOf(bid.travelerName),
          ),
        ),
      if (ShoppingDeferredChoiceCard.shows(bid))
        ('shopping-deferred', ShoppingDeferredChoiceCard(bid: bid)),
      if (DeclarationCard.shows(bid, isSender: true))
        ('declaration', DeclarationCard(bid: bid, isSender: true)),
      // Code effacé ou expiré : en demander un nouveau, sinon le colis ne peut
      // plus être retiré.
      if (_withTraveler.contains(bid.status) && bid.needsNewPickupCode)
        (
          'pickup-code',
          TalonBlockedCodeBlock(
            bidId: bid.id,
            expired: bid.isPickupCodeExpired,
          ),
        ),
      if (address != null)
        ('address', ShoppingParcelAddress(bid: bid, address: address)),
      if (track != null) ('dates', ShoppingParcelDates(bid: bid, track: track)),
      (
        'lines',
        ShoppingParcelLines(
          bid: bid,
          track: track,
          showAddress: address == null,
          existingPayment: widget.existingPayment,
          paymentLoaded: widget.paymentLoaded,
        ),
      ),
      if (bid.status == 'COMPLETED' && bid.senderHasRated)
        ('rating', const RatingDoneBadge()),
    ];

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        h,
        DonySpacing.md,
        h,
        // Sans pied, la dernière ligne reste au-dessus de la barre du système.
        awaitsOrder ? DonySpacing.md : DonySpacing.huge,
      ),
      child: DonyLayout.constrained(
        context,
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: DonySpacing.md,
          children: [
            for (final (name, block) in blocks)
              KeyedSubtree(
                key: ValueKey(name),
                child: block
                    .animate()
                    .fadeIn(duration: 250.ms)
                    .slideY(begin: 0.03, curve: Curves.easeOutCubic),
              ),
          ],
        ),
      ),
    );
  }
}
