import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/pricing/pricing_labels.dart';
import 'package:dony/core/storage/hive_service.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/auth/data/services/local_auth_service.dart';
import 'package:dony/features/package_request/bloc/negotiation_bloc.dart';
import 'package:dony/features/package_request/data/models/negotiation_quote.dart';
import 'package:dony/features/package_request/data/models/payment_method.dart'
    as dony;
import 'package:dony/features/package_request/data/models/price_display.dart';
import 'package:dony/features/package_request/data/models/thread_pricing.dart';
import 'package:dony/features/package_request/data/models/trip_city_gap.dart';
import 'package:dony/features/package_request/data/negotiation_repository.dart';
import 'package:dony/features/package_request/presentation/_theme.dart';
import 'package:dony/features/package_request/presentation/widgets/payment_conflict.dart';
import 'package:dony/features/package_request/presentation/widgets/thread/return_to_thread.dart';
import 'package:dony/features/package_request/presentation/widgets/trip_gap_notice.dart';
import 'package:dony/features/payments/bloc/payment_sheet_bloc.dart';
import 'package:dony/features/payments/presentation/payment_auth.dart';
import 'package:dony/features/payments/presentation/widgets/dony_payment_sheet.dart';
import 'package:dony/features/video_modal/data/models/video_modal_campaign.dart';
import 'package:dony/features/video_modal/data/models/video_modal_moment.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class AcceptOfferBottomSheet {
  const AcceptOfferBottomSheet._();

  /// Sender accepts a thread. Biometric/PIN required before triggering the
  /// accept action (project rule: any payment-bound action requires bio).
  ///
  /// Stripe integration is currently a placeholder client_secret on the back —
  /// when the real PaymentIntent flow lands (see `TRACKING_INTEGRATION_DEFERRED.md`
  /// + `NegotiationService.accept` TODO), wire `Stripe.instance.confirmPayment`
  /// here using the `paymentIntentClientSecret` from the response.
  static Future<void> show(
    BuildContext context, {
    required NegotiationBloc bloc,
    required String threadId,
    required double priceEur,
    double? grossPriceEur,

    /// Whether the current viewer is the traveler (receives net).
    /// Sender (isTraveler=false) sees gross price they pay.
    bool isTraveler = false,

    /// If true, this is the FINAL payment step (status was AWAITING_PAYMENT).
    /// If false, this is the initial price acceptance (status was OPEN → AWAITING_TRIP).
    bool isCheckout = false,

    /// Whether the thread already has a traveler trip linked. Drives the
    /// success-screen copy: a traveler accepting with a linked trip skips the
    /// AWAITING_TRIP step (backend goes straight to AWAITING_PAYMENT).
    bool hasLinkedTrip = false,

    /// Prix du fil (grille figée et devise) : `ThreadPricer.of(thread)`. Ne
    /// sert qu'en repli, quand ni le devis ni [grossPriceEur] ne sont servis.
    required ThreadPricer pricer,

    /// Moyen de paiement du fil, s'il est déjà choisi. Côté voyageur, les
    /// espèces changent la lecture : il reçoit tout en main propre et les
    /// frais de service sont prélevés sur son solde.
    dony.PaymentMethod? paymentMethod,

    /// Ville du trajet qui n'est pas celle de la demande : dite avant le prix.
    TripCityGap? gap,
  }) async {
    final currency = pricer.currency;
    // Repli local : le brut du serveur (scellé pour l'expéditeur d'un fil
    // scellé) prime, sinon le calcul sur la grille figée du fil.
    final fallback = pricer.resolve(priceEur, servedGross: grossPriceEur);
    // Garde anti-double-tap : le bouton n'était pas désactivé pendant le flux
    // asynchrone (auth + Stripe), donc un 2e tap relançait l'action (double
    // accept, ou double ouverture de la sheet Stripe en checkout). `processing`
    // désactive le bouton dès le 1er tap et rend `onPressed` ré-entrant.
    final processing = ValueNotifier<bool>(false);

    // Devis serveur (net/commission/total réels, promo déjà appliqué s'il y en
    // a un — saisi par l'expéditeur à la publication de sa demande, jamais
    // resaisi ici, cf. step_3_recap_budget.dart). Chargé uniquement à l'étape
    // de paiement réel côté expéditeur : c'est le seul moment où la précision
    // (overrides, promo) compte plus qu'une estimation locale instantanée.
    final quoteNotifier = ValueNotifier<NegotiationQuote?>(null);

    Future<void> loadQuote() async {
      try {
        // `null` sur un fil scellé : le total scellé est déjà dans
        // `grossPriceEur`, le bouton retombe dessus comme sans devis.
        quoteNotifier.value = await getIt<NegotiationRepository>().quote(
          threadId,
        );
      } catch (_) {
        // Silencieux : échec réseau → l'UI retombe sur l'estimation locale.
      }
    }

    if (!isTraveler && isCheckout) {
      unawaited(loadQuote());
    }

    final l = context.l10n;
    await DonyBottomSheet.show<void>(
      context,
      analyticsName: 'negotiation/accept-offer',
      title: isCheckout
          ? l.negotiationPaySecurelyTitle
          : l.negotiationAcceptOfferTitle,
      wrapper: (child) => BlocProvider.value(value: bloc, child: child),
      stickyBottom: ListenableBuilder(
        // `quoteNotifier` doit aussi déclencher ce rebuild : sans lui, le
        // label du bouton restait figé sur l'estimation locale après
        // application d'un code promo (le total réel n'apparaissait qu'à
        // l'ouverture de la sheet Stripe, jamais dans le libellé "Payer (…)").
        listenable: Listenable.merge([processing, quoteNotifier]),
        builder: (ctx0, _) => BlocBuilder<NegotiationBloc, NegotiationState>(
          bloc: bloc,
          builder: (ctx, state) {
            final busy = processing.value;
            final loading =
                busy ||
                state is NegotiationActionInProgress ||
                state is NegotiationLoading;
            final quote = quoteNotifier.value;
            final displayPrice = isTraveler
                ? priceEur
                : (quote?.totalEur ?? fallback.gross);
            final lb = ctx.l10n;
            return DonyButton(
              label: loading
                  ? lb.negotiationProcessingLabel
                  : isCheckout
                  ? lb.negotiationAcceptOfferPayButtonLabel(
                      PriceDisplay.money(displayPrice, currency),
                    )
                  : lb.negotiationAcceptOfferConfirmButtonLabel(
                      PriceDisplay.money(displayPrice, currency),
                    ),
              isLoading: loading,
              onPressed: loading
                  ? null
                  : () async {
                      if (processing.value) return;
                      processing.value = true;
                      final authenticated = await requirePaymentAuth(
                        ctx,
                        authService: getIt<LocalAuthService>(),
                        userPrefs: getIt<HiveService>().userPrefs,
                      );
                      if (!ctx.mounted) return;
                      if (!authenticated) {
                        processing.value = false;
                        DonySnackbar.show(
                          ctx,
                          message: lb.bidCreatePaymentNotConfirmedError,
                          type: DonySnackbarType.warning,
                        );
                        return;
                      }
                      try {
                        if (isCheckout) {
                          // Stripe escrow flow :
                          //  1. Backend crée le PaymentIntent (clientSecret).
                          //  2. DonyPaymentSheet collecte le paiement, confirme le PI.
                          //  3. Le webhook payment_intent.amount_capturable_updated
                          //     finalise le thread server-side (NegotiationPaymentListener).
                          //  4. onSuccess appelle aussi /checkout en synchrone (filet de
                          //     sécurité) pour que l'utilisateur voie ACCEPTED sans
                          //     dépendre de la latence webhook.
                          // Le promo (s'il y en a un) a déjà été validé côté
                          // backend et porté par le thread depuis la publication
                          // de la demande — appliqué automatiquement, rien à
                          // transmettre ici.
                          final init = await getIt<NegotiationRepository>()
                              .initiatePayment(threadId);
                          // La feuille peut avoir été fermée pendant l'appel
                          // réseau : ouvrir la PaymentSheet sur un contexte
                          // démonté lèverait une exception au lieu d'annuler.
                          if (!ctx.mounted) return;
                          await DonyPaymentSheet.show(
                            ctx,
                            config: PaymentSheetConfig(
                              clientSecret: init.clientSecret,
                              amountEur: init.amountEur,
                              currencyCode: init.currencyCode,
                              paymentMethodTypes: init.paymentMethodTypes,
                              analyticsContext: 'negotiation',
                            ),
                            contextLabel: isTraveler
                                ? lb.negotiationAcceptOfferPaymentContextTraveler
                                : lb.negotiationAcceptOfferPaymentContextSender,
                            onSuccess: () {
                              bloc.add(
                                NegotiationCheckoutRequested(
                                  threadId: threadId,
                                  paymentIntentId: init.paymentIntentId,
                                ),
                              );
                              if (ctx.mounted) {
                                Navigator.of(ctx, rootNavigator: true).pop();
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (routeContext) => DonySuccessScreen(
                                      mascotteType: DonyMascotteType.securise,
                                      title:
                                          lb.negotiationOfferAcceptedPaidTitle,
                                      subtitle: lb
                                          .negotiationOfferAcceptedPaidSubtitle,
                                      ctaLabel: lb.negotiationTrackShipmentCta,
                                      onCta: () => returnToNegotiationThread(
                                        routeContext,
                                        threadId,
                                      ),
                                      analyticsContext: 'negotiation_payment',
                                      modalMoment: VideoModalMoment.action(
                                        VideoModalTrigger.paymentSucceeded,
                                      ),
                                    ),
                                  ),
                                );
                              }
                            },
                          );
                          // Sheet fermée sans paiement (swipe) → réarmer le bouton.
                          processing.value = false;
                        } else {
                          bloc.add(
                            NegotiationAcceptRequested(threadId: threadId),
                          );
                          // Copy selon le rôle et l'étape suivante réelle : le
                          // moyen de paiement n'est choisi qu'au moment de
                          // finaliser les détails, donc aucune mention
                          // d'espèces ou d'escrow ici.
                          final String subtitle;
                          if (!isTraveler) {
                            subtitle =
                                lb.negotiationAcceptOfferAgreedSubtitleSender;
                          } else if (hasLinkedTrip) {
                            subtitle = lb
                                .negotiationAcceptOfferAgreedSubtitleTravelerLinked;
                          } else {
                            subtitle = lb
                                .negotiationAcceptOfferAgreedSubtitleTravelerUnlinked;
                          }
                          if (ctx.mounted) {
                            Navigator.of(ctx, rootNavigator: true).pop();
                            unawaited(
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (routeContext) => DonySuccessScreen(
                                    mascotteType: DonyMascotteType.succes,
                                    title:
                                        lb.negotiationAgreementConfirmedTitle,
                                    subtitle: subtitle,
                                    // Accord de prix seul : rien à suivre
                                    // encore, on ramène au fil (FLUTTER-7J).
                                    ctaLabel: lb.negotiationViewNegotiationCta,
                                    onCta: () => returnToNegotiationThread(
                                      routeContext,
                                      threadId,
                                    ),
                                    analyticsContext: 'negotiation_agreement',
                                  ),
                                ),
                              ),
                            );
                          }
                        }
                      } catch (e) {
                        processing.value = false;
                        if (ctx.mounted &&
                            context.mounted &&
                            handleNegotiationPaymentConflict(
                              sheetContext: ctx,
                              callerContext: context,
                              bloc: bloc,
                              threadId: threadId,
                              error: e,
                            )) {
                          return;
                        }
                        if (ctx.mounted) {
                          DonySnackbar.show(
                            ctx,
                            message: lb.negotiationGenericErrorSnackbar,
                            type: DonySnackbarType.error,
                          );
                        }
                      }
                    },
            );
          },
        ),
      ),
      child: Builder(
        builder: (context) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (gap != null) ...[
                TripGapNotice(gap: gap, isTraveler: isTraveler),
                const SizedBox(height: DonySpacing.base),
              ],
              ListenableBuilder(
                listenable: quoteNotifier,
                builder: (context, _) {
                  final quote = quoteNotifier.value;
                  final netEur = quote?.netEur ?? priceEur;
                  final commissionEur =
                      quote?.commissionEur ?? fallback.commission;
                  final totalEur = quote?.totalEur ?? fallback.gross;
                  final promoApplied = quote?.promoApplied ?? false;
                  return _NegotiationPriceBreakdown(
                    isTraveler: isTraveler,
                    isCash: paymentMethod == dony.PaymentMethod.cash,
                    netEur: netEur,
                    commissionEur: commissionEur,
                    totalEur: totalEur,
                    promoApplied: promoApplied,
                    originalTotal: promoApplied ? netEur + commissionEur : null,
                    promoIneffective:
                        !isTraveler &&
                        (quote?.promoIneffectiveBecauseMinimum ?? false),
                    currency: currency,
                  );
                },
              ),
              const SizedBox(height: DonySpacing.base),
              Text(
                isTraveler
                    ? context.l10n.negotiationAcceptOfferInfoTraveler(
                        PriceDisplay.money(priceEur, currency),
                      )
                    : context.l10n.negotiationAcceptOfferInfoSender,
                style: Theme.of(context).textTheme.bodyMedium!.copyWith(
                  fontSize: 13,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  height: 1.5,
                ),
              ),
            ],
          );
        },
      ),
    ).whenComplete(() {
      processing.dispose();
      quoteNotifier.dispose();
    });
  }
}

/// Devis transparent : d'un côté le voyageur touche le net négocié, de
/// l'autre l'expéditeur règle net + commission Yadony. Les deux rôles voient
/// la MÊME décomposition, lue dans l'ordre qui les concerne : le voyageur part
/// du prix payé par l'expéditeur et voit la commission retranchée jusqu'à son
/// net ; l'expéditeur part du net voyageur et voit la commission ajoutée
/// jusqu'à son total (promo déduit s'il y en a un).
class _NegotiationPriceBreakdown extends StatelessWidget {
  const _NegotiationPriceBreakdown({
    required this.isTraveler,
    this.isCash = false,
    required this.netEur,
    required this.commissionEur,
    required this.totalEur,
    required this.promoApplied,
    this.originalTotal,
    this.promoIneffective = false,
    this.currency = 'EUR',
  });

  final bool isTraveler;

  /// Paiement en espèces : côté voyageur, total reçu en main propre et frais
  /// de service prélevés sur son solde.
  final bool isCash;
  final double netEur;
  final double commissionEur;
  final double totalEur;
  final bool promoApplied;
  final double? originalTotal;

  /// Le code promo de l'expéditeur est valide mais sans effet, les frais
  /// étant déjà au minimum (`promoIneffectiveReason` COMMISSION_MINIMUM).
  final bool promoIneffective;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    // Une remise n'est réelle que si le total avec promo est strictement
    // inférieur au total sans promo — un promo au même taux que le taux
    // courant ne ferait gagner aucune remise réelle (cf. régression WELCOME05).
    final savings = (promoApplied && originalTotal != null)
        ? originalTotal! - totalEur
        : 0.0;
    final hasRealSavings = savings > 0.005;
    // Encart sur fond bleu pâle en clair ; en sombre, le conteneur primaire
    // du thème et son encre, pour ne pas poser un pastel clair sur fond noir.
    final ink = _ink(cs);

    final rows = <Widget>[];
    if (isTraveler) {
      // Carte et mobile money : le voyageur ne voit que son net (ligne de
      // total), les frais sont payés par l'expéditeur. Espèces : l'expéditeur
      // lui remet le total, dont les frais de service qu'il a avancés sur son
      // solde Yadony.
      if (isCash) {
        rows.add(
          _line(
            tt,
            cs,
            l.negotiationPriceBreakdownCashInHand,
            PriceDisplay.money(totalEur, currency),
          ),
        );
        rows.add(
          _line(
            tt,
            cs,
            l.negotiationPriceBreakdownCashFeeFromBalance,
            serviceFeeAmountLabel(commissionEur, currency),
          ),
        );
      }
    } else {
      rows.add(
        _line(
          tt,
          cs,
          l.negotiationPriceBreakdownNetTraveler,
          PriceDisplay.money(netEur, currency),
        ),
      );
      rows.add(
        _line(
          tt,
          cs,
          l.requestCreateCommissionLabel,
          serviceFeeAmountLabel(commissionEur, currency),
        ),
      );
      if (hasRealSavings) {
        rows.add(
          _line(
            tt,
            cs,
            l.bidCreatePromoDiscountLabel,
            '−${PriceDisplay.money(savings, currency)}',
            valueColor: const Color(0xFF16A34A),
          ),
        );
      }
      // Code valide, mais le minimum de frais de service annule tout le
      // gain : indice d'information, sans style d'erreur.
      if (promoIneffective) {
        rows.add(
          Row(
            key: const Key('negotiation-promo-ineffective'),
            children: [
              DonyIcon('info', size: 16, color: ink),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  l.promoIneffectiveCommissionMinimum,
                  style: tt.bodySmall?.copyWith(color: ink),
                ),
              ),
            ],
          ),
        );
      }
    }

    final totalLabel = isTraveler
        ? (isCash
              ? l.negotiationPriceBreakdownYouKeep
              : l.negotiationPriceBreakdownYouReceive)
        : l.negotiationPriceBreakdownTotalToSettle;
    final totalValue = isTraveler ? netEur : totalEur;

    return Container(
      padding: const EdgeInsets.all(DonySpacing.base),
      decoration: BoxDecoration(
        color: cs.brightness == Brightness.light
            ? kGreenLight
            : cs.primaryContainer,
        borderRadius: BorderRadius.circular(DonyRadius.card),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final r in rows) ...[r, const SizedBox(height: DonySpacing.xs)],
          if (rows.isNotEmpty) ...[
            Divider(color: ink.withValues(alpha: 0.2)),
            const SizedBox(height: DonySpacing.xs),
          ],
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.end,
              runSpacing: DonySpacing.xs,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      totalLabel,
                      style: tt.bodyMedium?.copyWith(fontSize: 13, color: ink),
                    ),
                    if (!isTraveler && hasRealSavings) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: cs.surface,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          l.negotiationPriceBreakdownPromoBadge,
                          style: tt.labelSmall?.copyWith(
                            color: const Color(0xFF16A34A),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    if (!isTraveler && hasRealSavings) ...[
                      Text(
                        PriceDisplay.money(originalTotal!, currency),
                        style: tt.bodySmall?.copyWith(
                          color: ink.withValues(alpha: 0.6),
                          decoration: TextDecoration.lineThrough,
                        ),
                      ),
                      const SizedBox(width: 6),
                    ],
                    Text(
                      PriceDisplay.money(totalValue, currency),
                      style: tt.bodyMedium?.copyWith(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        color: cs.primary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static Color _ink(ColorScheme cs) =>
      cs.brightness == Brightness.light ? kGreenDark : cs.onPrimaryContainer;

  Widget _line(
    TextTheme tt,
    ColorScheme cs,
    String label,
    String value, {
    Color? valueColor,
  }) => Row(
    children: [
      Expanded(
        child: Text(label, style: tt.bodyMedium?.copyWith(color: _ink(cs))),
      ),
      const SizedBox(width: DonySpacing.sm),
      Text(
        value,
        style: tt.bodyMedium?.copyWith(
          fontWeight: FontWeight.w600,
          color: valueColor ?? _ink(cs),
        ),
      ),
    ],
  );
}
