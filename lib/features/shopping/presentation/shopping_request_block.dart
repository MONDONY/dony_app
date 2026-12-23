import 'package:dony/core/currency/supported_currency.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/pricing/dony_pricing.dart';
import 'package:dony/core/services/external_url_launcher.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/handover_confirmation/presentation/declaration_labels.dart'
    show elidesFrenchDe, firstNameOf;
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/data/models/bid_negotiation.dart';
import 'package:dony/features/package_request/presentation/widgets/request_detail/request_photo_viewer.dart';
import 'package:dony/features/shopping/data/models/shopping_view.dart'
    show ShoppingItem;
import 'package:dony/features/shopping/domain/shopping_price_display.dart';
import 'package:dony/features/shopping/presentation/shopping_items_list.dart';
import 'package:dony/features/shopping/presentation/shopping_parcel_labels.dart'
    show shoppingEstimatedDayLabel;
import 'package:dony/features/shopping/presentation/shopping_price_label.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// « Achat en ligne Zara · 79,90 € » ; sans valeur « Achat en ligne Zara »,
/// sans boutique « Achat en ligne ». Avec un [reader] (devise du lecteur),
/// la valeur se lit « ≈ 52 411 F CFA (79,90 €) » quand la conversion est
/// sûre (`shoppingPriceLabel`) ; nul : valeur dans sa devise seule.
String shoppingRequestTitleText(
  AppLocalizations l, {
  String? merchantName,
  double? value,
  String? currency,
  SupportedCurrency? reader,
}) {
  final merchant = merchantName?.trim() ?? '';
  final price = value != null && value > 0
      ? (reader != null && currency != null
            ? shoppingPriceLabel(l, value, currency, reader: reader)
            : formatPriceIn(value, currency))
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

/// Bloc « Achat en ligne » d'une demande, vu par le voyageur avant de
/// répondre (discussion, fiche de la demande, carte de réponse directe de
/// l'écran du trajet) : boutique et valeur, livraison chez lui vers la date
/// prévue, vérification du contenu à la réception, et le panier de
/// l'expéditeur : sa sélection d'articles (« Liste d'Awa · 3 articles »,
/// [ShoppingItemsList] : photo, nom, prix, lien « Voir l'article » ouvert hors
/// de l'app) et la vignette de la capture de son panier. Le lien du panier n'est
/// plus montré, même servi (anciennes demandes) : il menait à l'accueil du site.
///
/// Vu par l'expéditeur ([forTraveler] faux) : date chez le voyageur et « Votre
/// sélection », sans la consigne de vérification.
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
    this.merchantCode,
    this.cartCaptureUrl,
    this.items = const [],
    this.senderName,
    this.forTraveler = true,
    this.framed = false,
    this.launcher,
    this.showFacts = true,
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
      merchantCode: shopping.merchantCode,
      cartCaptureUrl: shopping.cartCaptureUrl,
      items: shopping.items,
      senderName: bid.senderName,
      forTraveler: forTraveler,
      framed: framed,
      launcher: launcher,
    );
  }

  /// Bloc d'une discussion de prix ; rien pour un colis ordinaire. Le rôle
  /// vient du fil (le voyageur lit le panier de son interlocuteur).
  ///
  /// [showFacts] faux : la livraison et la vérification sont dites à côté
  /// (`ShoppingDecisionFacts`).
  static Widget ofNegotiation(
    BidNegotiation negotiation, {
    bool showFacts = true,
  }) {
    if (!negotiation.isShopping) return const SizedBox.shrink();
    return ShoppingRequestBlock(
      merchantName: negotiation.shoppingMerchantName ?? '',
      expectedDeliveryDate: negotiation.shoppingExpectedDeliveryDate,
      parcelValue: negotiation.shoppingParcelValue,
      currency: negotiation.shoppingParcelValueCurrency ?? negotiation.currency,
      cartCaptureUrl: negotiation.shoppingCartCaptureUrl,
      items: negotiation.shoppingItems,
      senderName: negotiation.counterpartyName,
      forTraveler: negotiation.isTravelerView,
      showFacts: showFacts,
    );
  }

  final String merchantName;
  final DateTime? expectedDeliveryDate;
  final double? parcelValue;

  /// Devise de [parcelValue].
  final String? currency;

  /// Code de la boutique de la vitrine (mesure du lien d'un article).
  final String? merchantCode;

  /// URL signée (1 h) : l'image est mise en cache sur une clé stable.
  final String? cartCaptureUrl;

  /// Articles de la sélection de l'expéditeur.
  final List<ShoppingItem> items;

  /// Nom de l'expéditeur (vue voyageur) : « Panier d'Awa ».
  final String? senderName;
  final bool forTraveler;

  /// Posé directement sur la page : carte blanche autour du bloc.
  final bool framed;

  /// Injecté en test ; sinon celui du conteneur.
  final ExternalUrlLauncher? launcher;

  /// Livraison chez le voyageur et vérification du contenu.
  final bool showFacts;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final date = showFacts ? expectedDeliveryDate : null;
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
                    reader: shoppingReaderCurrency(),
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
                  ? l.shoppingRequestDelivered(
                      shoppingEstimatedDayLabel(l, date),
                    )
                  : l.shoppingSummaryDelivery(
                      shoppingEstimatedDayLabel(l, date),
                    ),
            ),
          if (forTraveler && showFacts)
            _Line(icon: 'check', text: l.shoppingRequestCheck),
          if (items.isNotEmpty)
            _ItemsPanel(
              title: _itemsTitle(l),
              items: items,
              forTraveler: forTraveler,
              merchantCode: merchantCode,
              merchantName: merchantName,
              launcher: launcher,
            ),
          if (capture != null)
            _CartRow(
              title: forTraveler
                  ? _cartOf(l, senderName)
                  : l.shoppingRequestYourCart,
              merchantName: merchantName.trim(),
              capture: capture,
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

  /// « Liste d'Awa · 3 articles » (voyageur ; sans prénom, « Articles
  /// demandés ») ou « Votre liste » (expéditeur).
  String _itemsTitle(AppLocalizations l) {
    if (!forTraveler) return l.shoppingItemsYours;
    final first = firstNameOf(senderName);
    final head = first.isEmpty
        ? l.shoppingItemsSheetTitle
        : l.shoppingItemsOf(elidesFrenchDe(first) ? 'yes' : 'no', first);
    return '$head · ${l.shoppingSelectionItems(items.length)}';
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

/// Les articles de la sélection : titre, puis la liste sur une carte claire.
class _ItemsPanel extends StatelessWidget {
  const _ItemsPanel({
    required this.title,
    required this.items,
    required this.forTraveler,
    required this.merchantCode,
    required this.merchantName,
    required this.launcher,
  });

  final String title;
  final List<ShoppingItem> items;
  final bool forTraveler;
  final String? merchantCode;
  final String merchantName;
  final ExternalUrlLauncher? launcher;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Container(
      key: const Key('shopping-request-items'),
      padding: const EdgeInsets.all(DonySpacing.sm),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(DonyRadius.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: DonySpacing.sm),
            child: Text(
              title,
              style: tt.bodyMedium?.copyWith(fontWeight: FontWeight.w800),
            ),
          ),
          ShoppingItemsList(
            items: items,
            forTraveler: forTraveler,
            merchantCode: merchantCode,
            merchantName: merchantName,
            launcher: launcher,
          ),
        ],
      ),
    );
  }
}

/// La capture du panier : vignette (plein écran au toucher) sous un titre.
/// Le lien du panier n'est plus montré.
class _CartRow extends StatelessWidget {
  const _CartRow({
    required this.title,
    required this.merchantName,
    required this.capture,
  });

  final String title;
  final String merchantName;
  final String capture;

  static const double _thumb = 52;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(DonySpacing.sm),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(DonyRadius.md),
      ),
      child: Row(
        children: [
          Semantics(
            button: true,
            label: l.shoppingRequestCartPhoto,
            excludeSemantics: true,
            child: DonyPressable(
              key: const Key('shopping-request-cart-capture'),
              onTap: () => RequestPhotoViewer.show(context, urls: [capture]),
              child: DonyImage(
                url: capture,
                width: _thumb,
                height: _thumb,
                borderRadius: BorderRadius.circular(DonyRadius.iconBtn),
              ),
            ),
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
              ],
            ),
          ),
        ],
      ),
    );
  }
}
