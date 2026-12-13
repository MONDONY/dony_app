import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/get_it_safe.dart';
import 'package:dony/core/pricing/dony_pricing.dart';
import 'package:dony/core/services/external_url_launcher.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/handover_confirmation/presentation/declaration_labels.dart'
    show elidesFrenchDe, firstNameOf;
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/data/models/bid_negotiation.dart';
import 'package:dony/features/package_request/presentation/widgets/request_detail/request_photo_viewer.dart';
import 'package:dony/features/shopping/domain/shopping_eligibility.dart'
    show isValidShoppingCartUrl;
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// « Achat en ligne Zara · 79,90 € » ; sans valeur « Achat en ligne Zara »,
/// sans boutique « Achat en ligne ».
String shoppingRequestTitleText(
  AppLocalizations l, {
  String? merchantName,
  double? value,
  String? currency,
}) {
  final merchant = merchantName?.trim() ?? '';
  final price = value != null && value > 0
      ? formatPriceIn(value, currency)
      : null;
  if (merchant.isEmpty) {
    return price == null
        ? l.shoppingRequestTitleBare
        : '${l.shoppingRequestTitleBare} · $price';
  }
  return price == null
      ? l.shoppingRequestTitle(merchant)
      : l.shoppingSummaryTitle(merchant, price);
}

/// « mar. 15 déc. » / « Tue 15 Dec », comme le récapitulatif de la création.
String shoppingShortDate(AppLocalizations l, DateTime date) =>
    DateFormat('EEE d MMM', l.localeName).format(date);

/// Bloc « Achat en ligne » d'une demande, vu par le voyageur avant de
/// répondre (discussion, fiche de la demande, carte de réponse directe de
/// l'écran du trajet) : boutique et valeur, livraison chez lui vers la date
/// prévue, vérification du contenu à la réception, et le panier de
/// l'expéditeur (vignette de la capture, lien « Ouvrir le panier » ouvert hors
/// de l'app, `https` seulement).
///
/// Vu par l'expéditeur ([forTraveler] faux) : date chez le voyageur et « Votre
/// panier », sans la consigne de vérification.
///
/// Aucun téléphone ni adresse ici : l'adresse de réception n'existe qu'après
/// l'accord du voyageur, et ne se lit que sur la fiche.
class ShoppingRequestBlock extends StatelessWidget {
  const ShoppingRequestBlock({
    super.key,
    required this.merchantName,
    this.expectedDeliveryDate,
    this.parcelValue,
    this.currency,
    this.cartUrl,
    this.cartCaptureUrl,
    this.senderName,
    this.forTraveler = true,
    this.framed = false,
    this.launcher,
  });

  /// Demande d'achat en ligne que le voyageur doit encore accepter ou
  /// refuser (fiche de la demande : `PENDING`, ou `PAYMENT_ESCROWED` payée
  /// par carte).
  static bool showsForTravelerDecision(BidModel bid) =>
      bid.isShopping &&
      bid.shopping != null &&
      (bid.status == 'PENDING' || bid.status == 'PAYMENT_ESCROWED');

  /// Bloc d'une demande ; rien pour un colis ordinaire ou sans bloc
  /// `shopping`.
  static Widget ofBid(
    BidModel bid, {
    bool forTraveler = true,
    bool framed = false,
    ExternalUrlLauncher? launcher,
  }) {
    final shopping = bid.shopping;
    if (!bid.isShopping || shopping == null) return const SizedBox.shrink();
    return ShoppingRequestBlock(
      merchantName: shopping.merchantName,
      expectedDeliveryDate: shopping.hasExpectedDeliveryDate
          ? shopping.expectedDeliveryDate
          : null,
      parcelValue: bid.parcelValue,
      currency: bid.parcelValueCurrency ?? bid.currency,
      cartUrl: shopping.cartUrl,
      cartCaptureUrl: shopping.cartCaptureUrl,
      senderName: bid.senderName,
      forTraveler: forTraveler,
      framed: framed,
      launcher: launcher,
    );
  }

  /// Bloc d'une discussion de prix ; rien pour un colis ordinaire. Le rôle
  /// vient du fil (le voyageur lit le panier de son interlocuteur).
  static Widget ofNegotiation(BidNegotiation negotiation) {
    if (!negotiation.isShopping) return const SizedBox.shrink();
    return ShoppingRequestBlock(
      merchantName: negotiation.shoppingMerchantName ?? '',
      expectedDeliveryDate: negotiation.shoppingExpectedDeliveryDate,
      parcelValue: negotiation.shoppingParcelValue,
      currency: negotiation.shoppingParcelValueCurrency ?? negotiation.currency,
      cartUrl: negotiation.shoppingCartUrl,
      cartCaptureUrl: negotiation.shoppingCartCaptureUrl,
      senderName: negotiation.counterpartyName,
      forTraveler: negotiation.isTravelerView,
    );
  }

  final String merchantName;
  final DateTime? expectedDeliveryDate;
  final double? parcelValue;

  /// Devise de [parcelValue].
  final String? currency;
  final String? cartUrl;

  /// URL signée (1 h) : l'image est mise en cache sur une clé stable.
  final String? cartCaptureUrl;

  /// Nom de l'expéditeur (vue voyageur) : « Panier d'Awa ».
  final String? senderName;
  final bool forTraveler;

  /// Posé directement sur la page : carte blanche autour du bloc.
  final bool framed;

  /// Injecté en test ; sinon celui du conteneur.
  final ExternalUrlLauncher? launcher;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final date = expectedDeliveryDate;
    final rawLink = cartUrl?.trim() ?? '';
    final link = isValidShoppingCartUrl(rawLink) ? rawLink : null;
    final rawCapture = cartCaptureUrl?.trim() ?? '';
    final capture = rawCapture.isEmpty ? null : rawCapture;

    final panel = Container(
      key: const Key('shopping-request-block'),
      padding: const EdgeInsets.all(DonySpacing.md),
      decoration: BoxDecoration(
        color: cs.secondaryContainer,
        borderRadius: BorderRadius.circular(DonyRadius.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: DonySpacing.sm,
        children: [
          Row(
            children: [
              DonyIcon('store', size: 20, color: cs.onSecondaryContainer),
              const SizedBox(width: DonySpacing.sm),
              Expanded(
                child: Text(
                  shoppingRequestTitleText(
                    l,
                    merchantName: merchantName,
                    value: parcelValue,
                    currency: currency,
                  ),
                  style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          if (date != null)
            _Line(
              icon: 'house',
              text: forTraveler
                  ? l.shoppingRequestDelivered(shoppingShortDate(l, date))
                  : l.shoppingSummaryDelivery(shoppingShortDate(l, date)),
            ),
          if (forTraveler) _Line(icon: 'check', text: l.shoppingRequestCheck),
          if (link != null || capture != null)
            _CartRow(
              title: forTraveler
                  ? _cartOf(l, senderName)
                  : l.shoppingRequestYourCart,
              merchantName: merchantName.trim(),
              capture: capture,
              link: link,
              launcher: launcher,
            ),
        ],
      ),
    );
    if (!framed) return panel;
    return Container(
      padding: const EdgeInsets.all(DonySpacing.base),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(DonyRadius.card),
        border: donyCardBorder(context),
        boxShadow: DonyShadow.sm,
      ),
      child: panel,
    );
  }

  static String _cartOf(AppLocalizations l, String? senderName) {
    final first = firstNameOf(senderName);
    if (first.isEmpty) return l.shoppingRequestYourCart;
    return l.shoppingRequestCartOf(elidesFrenchDe(first) ? 'yes' : 'no', first);
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.icon, required this.text});

  final String icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: DonyIcon(icon, size: 18, color: cs.onSurface),
        ),
        const SizedBox(width: DonySpacing.sm),
        Expanded(
          child: Text(
            text,
            style: tt.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
              height: 1.35,
            ),
          ),
        ),
      ],
    );
  }
}

/// Le panier : vignette de la capture (plein écran au toucher) et lien
/// « Ouvrir le panier » sous le titre, pour tenir à 360 dp.
class _CartRow extends StatelessWidget {
  const _CartRow({
    required this.title,
    required this.merchantName,
    required this.capture,
    required this.link,
    required this.launcher,
  });

  final String title;
  final String merchantName;
  final String? capture;
  final String? link;
  final ExternalUrlLauncher? launcher;

  static const double _thumb = 52;

  Future<void> _open(BuildContext context, String url) async {
    final opener =
        launcher ?? getItSafe<ExternalUrlLauncher>() ?? ExternalUrlLauncher();
    final opened = await opener.open(Uri.parse(url));
    if (opened || !context.mounted) return;
    DonySnackbar.show(
      context,
      message: context.l10n.shoppingRequestOpenCartFailed,
      type: DonySnackbarType.error,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final shot = capture;
    final url = link;
    return Container(
      padding: const EdgeInsets.all(DonySpacing.sm),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(DonyRadius.md),
      ),
      child: Row(
        children: [
          if (shot != null)
            Semantics(
              button: true,
              label: l.shoppingRequestCartPhoto,
              excludeSemantics: true,
              child: DonyPressable(
                key: const Key('shopping-request-cart-capture'),
                onTap: () => RequestPhotoViewer.show(context, urls: [shot]),
                child: DonyImage(
                  url: shot,
                  width: _thumb,
                  height: _thumb,
                  borderRadius: BorderRadius.circular(DonyRadius.iconBtn),
                ),
              ),
            )
          else
            Container(
              width: _thumb,
              height: _thumb,
              decoration: BoxDecoration(
                color: cs.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(DonyRadius.iconBtn),
              ),
              child: DonyIcon('link', size: 22, color: cs.onSurfaceVariant),
            ),
          const SizedBox(width: DonySpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: tt.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
                ),
                if (merchantName.isNotEmpty)
                  Text(
                    merchantName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                  ),
                if (url != null)
                  TextButton(
                    key: const Key('shopping-request-open-cart'),
                    onPressed: () => _open(context, url),
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(kDonyMinTapTarget, 36),
                      tapTargetSize: MaterialTapTargetSize.padded,
                      alignment: AlignmentDirectional.centerStart,
                      foregroundColor: cs.primary,
                      textStyle: tt.labelLarge,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        DonyIcon('link', size: 15, color: cs.primary),
                        const SizedBox(width: DonySpacing.xs),
                        Flexible(
                          child: Text(
                            l.shoppingRequestOpenCart,
                            maxLines: 1,
                            softWrap: false,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
