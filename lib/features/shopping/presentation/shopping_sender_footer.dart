import 'dart:async';

import 'package:dony/core/config/shopping_flag.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/get_it_safe.dart';
import 'package:dony/core/services/external_url_launcher.dart';
import 'package:dony/features/matching/bloc/bid_bloc.dart';
import 'package:dony/features/matching/bloc/bid_event.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/shopping/data/models/shopping_merchant.dart';
import 'package:dony/features/shopping/domain/shopping_parcel_progress.dart';
import 'package:dony/features/shopping/domain/shopping_sender_step.dart';
import 'package:dony/features/shopping/domain/shopping_site_url.dart';
import 'package:dony/features/shopping/presentation/shopping_order_reminder_banner.dart';
import 'package:dony/features/shopping/presentation/shopping_order_sheet.dart';
import 'package:dony/features/shopping/presentation/shopping_routes.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// Longueur maximale, points de suspension compris, du nom de la boutique
/// dans « Commander chez [boutique] » : le libellé tient sur une ligne à
/// 360 dp, en français et en anglais, sans rapetisser.
const int kShoppingButtonMerchantMax = 12;

/// Nom de la boutique à poser dans un libellé de bouton, coupé à [maxChars]
/// caractères visibles. On coupe le nom, jamais la police.
String shoppingButtonMerchant(
  String name, {
  int maxChars = kShoppingButtonMerchantMax,
}) {
  final chars = name.trim().characters;
  if (chars.length <= maxChars) return chars.string;
  return '${chars.take(maxChars - 1).string.trimRight()}…';
}

/// Site du marchand à ouvrir dans l'app pour commander le colis [bid]
/// (« Commander chez »), ou `null` : le site s'ouvre alors dans le
/// navigateur du téléphone, comme avant la vitrine.
///
/// Dans l'app seulement si tout est sûr : fonction Shopping allumée, colis
/// que la carte du bas du site proposera (accepté, aucune commande, ni
/// reporté, ni reçu : [shoppingAwaitsOrder]), boutique de la vitrine
/// embarquée ([kEmbeddedShoppingMerchants]), et adresse (site de la boutique,
/// [shoppingMerchantUri] : le lien du panier servi n'est plus lu) qui passe
/// la vérification des liens de la vitrine ([parseShoppingSiteUrl] : `https`,
/// nom de site public, ni identifiants ni fragment). Jamais une adresse non
/// vérifiée dans la WebView.
ShoppingSiteArgs? shoppingSiteArgsForParcel(BidModel bid) {
  if (!shoppingEnabled() || !shoppingAwaitsOrder(bid)) return null;
  final shopping = bid.shopping;
  final code = shopping?.merchantCode;
  if (shopping == null ||
      code == null ||
      shoppingMerchantByCode(kEmbeddedShoppingMerchants, code) == null) {
    return null;
  }
  final uri = shoppingMerchantUri(shopping);
  final start = uri == null ? null : parseShoppingSiteUrl(uri.toString());
  if (start == null) return null;
  return ShoppingSiteArgs(merchantCode: code, startUrl: start, bidId: bid.id);
}

/// Mise en avant du bouton principal du pied, à jouer une seule fois par
/// ouverture de la fiche (notification d'acceptation d'un achat en ligne,
/// `?action=shopping-order`) : le premier pied qui la prend la consomme, un
/// relevé ou un pied reconstruit ne la rejoue pas.
class ShoppingOrderFocus {
  ShoppingOrderFocus({required bool pending}) : _pending = pending;

  bool _pending;
  bool _settled = false;

  /// Premier colis chargé : sans bouton à mettre en avant (commande déjà
  /// enregistrée, colis pas accepté…), la mise en avant est abandonnée ; les
  /// colis suivants n'y changent rien.
  void settle(BidModel bid) {
    if (_settled) return;
    _settled = true;
    if (!ShoppingSenderFooter.shows(bid)) _pending = false;
  }

  /// `true` une seule fois, au premier pied qui la demande.
  bool take() {
    final pending = _pending;
    _pending = false;
    return pending;
  }
}

/// Pied de la fiche d'un achat en ligne accepté, tant qu'aucune commande
/// n'est enregistrée (écran 14) : « Commander chez [marchand] » ouvre le
/// site du marchand (site connu de la boutique, sinon origine du premier
/// article de la sélection, sinon pas de bouton) dans l'app, carte du bas sur ce colis
/// ([shoppingSiteArgsForParcel]), ou dans le navigateur du téléphone quand
/// la vitrine ne peut pas l'ouvrir ; puis « J'ai passé commande » ouvre la
/// feuille de commande. Au retour du site, la fiche est relue (une commande
/// a pu y être enregistrée). Deux libellés longs : empilés en pleine
/// largeur, le principal en haut. Sans site à ouvrir, « J'ai passé
/// commande » seul, en bouton principal.
///
/// Quand le rappel de commande de la fiche est visible avec un site à
/// ouvrir, c'est lui qui porte « J'ai passé commande » : le pied ne garde
/// que « Commander chez [marchand] », jamais deux fois le même bouton à
/// l'écran (`ShoppingOrderReminderBanner.carriesOrderButton`).
///
/// [focus] : le bouton principal est entouré d'un anneau quelques secondes
/// (le pied est collé en bas de la fiche, toujours visible : rien à faire
/// défiler).
class ShoppingSenderFooter extends StatelessWidget {
  const ShoppingSenderFooter({
    super.key,
    required this.bid,
    this.launcher,
    this.focus,
  });

  final BidModel bid;

  /// Ouverture du site du marchand (tests).
  final ExternalUrlLauncher? launcher;

  /// Mise en avant du bouton principal, une seule fois.
  final ShoppingOrderFocus? focus;

  /// Le pied a quelque chose à proposer : colis accepté, commandes encore
  /// modifiables, aucune enregistrée.
  static bool shows(BidModel bid) =>
      shoppingOrdersEditable(bid) && (bid.shopping?.orders.isEmpty ?? false);

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final shopping = bid.shopping;
    final uri = shopping == null ? null : shoppingMerchantUri(shopping);
    final merchant = shopping?.merchantName.trim() ?? '';
    final ordered = DonyButton(
      key: const Key('shopping-footer-ordered'),
      label: l.shoppingOrderPlaced,
      iconAsset: uri == null ? 'clipboard-check' : null,
      variant: uri == null
          ? DonyButtonVariant.primary
          : DonyButtonVariant.secondary,
      onPressed: () => unawaited(openShoppingOrderSheet(context, bid)),
    );
    if (uri == null) return _FocusRing(focus: focus, child: ordered);
    final shop = _FocusRing(
      focus: focus,
      child: _ShopButton(
        bid: bid,
        uri: uri,
        launcher: launcher,
        label: merchant.isEmpty
            ? l.shoppingOpenShop
            : l.shoppingOrderAt(shoppingButtonMerchant(merchant)),
      ),
    );
    // Le rappel de la fiche porte déjà « J'ai passé commande ».
    if (ShoppingOrderReminderBanner.shows(bid)) return shop;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        shop,
        const SizedBox(height: DonySpacing.sm),
        ordered,
      ],
    );
  }
}

/// « Commander chez [marchand] » : le site dans l'app quand la vitrine peut
/// l'ouvrir ([shoppingSiteArgsForParcel], icône de boutique), sinon dans le
/// navigateur du téléphone (icône de lien externe). Un second appui pendant
/// l'ouverture n'ouvre rien : une seule page du site, une seule mesure
/// `shopping_site_opened`.
class _ShopButton extends StatefulWidget {
  const _ShopButton({
    required this.bid,
    required this.uri,
    required this.label,
    this.launcher,
  });

  final BidModel bid;

  /// Site à ouvrir dans le navigateur quand la vitrine ne peut pas l'ouvrir.
  final Uri uri;
  final String label;
  final ExternalUrlLauncher? launcher;

  @override
  State<_ShopButton> createState() => _ShopButtonState();
}

class _ShopButtonState extends State<_ShopButton> {
  /// Ouverture en cours (jusqu'au retour du site) : garde locale, aucun état
  /// affiché.
  bool _opening = false;

  Future<void> _open() async {
    if (_opening) return;
    _opening = true;
    try {
      await _openShop();
    } finally {
      _opening = false;
    }
  }

  Future<void> _openShop() async {
    unawaited(HapticFeedback.lightImpact());
    final bid = widget.bid;
    final args = shoppingSiteArgsForParcel(bid);
    if (args != null && GoRouter.maybeOf(context) != null) {
      // Lu avant de partir : la fiche est relue au retour du site.
      final bids = context.read<BidBloc?>();
      await context.push<void>(kShoppingSiteRoute, extra: args);
      if (bids != null && !bids.isClosed) {
        bids.add(BidDetailExternalChangeDetected(bid.id));
      }
      return;
    }
    final opener =
        widget.launcher ??
        getItSafe<ExternalUrlLauncher>() ??
        ExternalUrlLauncher();
    final opened = await opener.open(widget.uri);
    if (opened || !mounted) return;
    DonySnackbar.show(
      context,
      message: context.l10n.shoppingShopOpenFailed,
      type: DonySnackbarType.error,
    );
  }

  @override
  Widget build(BuildContext context) {
    final inApp = shoppingSiteArgsForParcel(widget.bid) != null;
    return DonyButton(
      key: const Key('shopping-footer-shop'),
      label: widget.label,
      iconAsset: inApp ? 'store' : 'external-link',
      onPressed: () => unawaited(_open()),
    );
  }
}

/// Anneau plein (une ombre sans flou, aucun dégradé) autour du bouton mis en
/// avant : il apparaît, reste, puis s'efface ; d'un coup sans animation
/// quand le téléphone réduit les animations. Pris à la création seulement :
/// une reconstruction ne le relance pas.
class _FocusRing extends StatefulWidget {
  const _FocusRing({required this.focus, required this.child});

  final ShoppingOrderFocus? focus;
  final Widget child;

  @override
  State<_FocusRing> createState() => _FocusRingState();
}

class _FocusRingState extends State<_FocusRing>
    with SingleTickerProviderStateMixin {
  static const _duration = Duration(milliseconds: 2800);

  AnimationController? _controller;
  late Animation<double> _strength;

  @override
  void initState() {
    super.initState();
    if (widget.focus?.take() ?? false) {
      _controller = AnimationController(vsync: this, duration: _duration);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final controller = _controller;
    if (controller == null ||
        controller.isAnimating ||
        controller.isCompleted) {
      return;
    }
    final still = MediaQuery.disableAnimationsOf(context);
    _strength = TweenSequence<double>([
      if (!still)
        TweenSequenceItem(
          tween: Tween<double>(
            begin: 0,
            end: 1,
          ).chain(CurveTween(curve: Curves.easeOutCubic)),
          weight: 12,
        ),
      TweenSequenceItem(
        tween: ConstantTween<double>(1),
        weight: still ? 100 : 72,
      ),
      if (!still)
        TweenSequenceItem(
          tween: Tween<double>(
            begin: 1,
            end: 0,
          ).chain(CurveTween(curve: Curves.easeInCubic)),
          weight: 16,
        ),
    ]).animate(controller);
    controller.forward();
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    if (controller == null) return widget.child;
    final cs = Theme.of(context).colorScheme;
    return AnimatedBuilder(
      animation: controller,
      child: widget.child,
      // Même arbre avec ou sans anneau : le bouton n'est jamais recréé.
      builder: (context, child) {
        final t = controller.isCompleted ? 0.0 : _strength.value;
        return DecoratedBox(
          key: const Key('shopping-footer-ring'),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(DonyRadius.button),
            boxShadow: [
              if (t > 0)
                BoxShadow(
                  color: cs.primary.withValues(alpha: 0.3 * t),
                  spreadRadius: 6 * t,
                ),
            ],
          ),
          child: child,
        );
      },
    );
  }
}
