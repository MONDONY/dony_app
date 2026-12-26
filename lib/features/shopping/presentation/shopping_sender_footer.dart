import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/get_it_safe.dart';
import 'package:dony/core/services/external_url_launcher.dart';
import 'package:dony/features/matching/bloc/bid_bloc.dart';
import 'package:dony/features/matching/bloc/bid_event.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/shopping/domain/shopping_parcel_progress.dart';
import 'package:dony/features/shopping/domain/shopping_sender_step.dart';
import 'package:dony/features/shopping/domain/shopping_site_targets.dart';
import 'package:dony/features/shopping/presentation/shopping_order_sheet.dart';
import 'package:dony/features/shopping/presentation/shopping_return_watcher.dart';
import 'package:dony/features/shopping/presentation/shopping_routes.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

export 'package:dony/features/shopping/domain/shopping_site_targets.dart'
    show shoppingSiteArgsForParcel;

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
/// article de la sélection, sinon pas de bouton) dans l'app, carte du bas sur
/// ce colis ([shoppingSiteArgsForParcel], « Autre site » compris), ou dans le
/// navigateur du téléphone quand la vitrine ne peut pas l'ouvrir (fonction
/// éteinte, adresse refusée). Au retour du site, même si la boutique y a été
/// changée, la fiche est relue (une commande a pu y être enregistrée). Sans
/// site à ouvrir, « C'est commandé » ouvre la feuille de commande.
///
/// Un seul bouton par défaut ; [showOrdered] ajoute « C'est commandé » sous
/// « Commander chez [marchand] », quand il y a un site à ouvrir (fiche du
/// client).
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
    this.flat = false,
    this.showOrdered = false,
  });

  final BidModel bid;

  /// Ouverture du site du marchand (tests).
  final ExternalUrlLauncher? launcher;

  /// Mise en avant du bouton principal, une seule fois.
  final ShoppingOrderFocus? focus;

  /// Sans halo, dans une barre fixe.
  final bool flat;

  /// « C'est commandé », clair, sous « Commander chez [marchand] ».
  final bool showOrdered;

  /// Le pied a quelque chose à proposer : colis accepté, commandes encore
  /// modifiables, aucune enregistrée. Jamais « Commander » pour un voyageur
  /// déjà parti : l'achat attendrait son prochain voyage.
  static bool shows(BidModel bid) => shoppingAwaitsOrder(bid);

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final shopping = bid.shopping;
    final uri = shopping == null ? null : shoppingMerchantUri(shopping);
    final merchant = shopping?.merchantName.trim() ?? '';
    if (uri == null) {
      return _FocusRing(
        focus: focus,
        child: DonyButton(
          key: const Key('shopping-footer-ordered'),
          label: l.shoppingOrderPlaced,
          iconAsset: 'clipboard-check',
          flat: flat,
          onPressed: () => unawaited(openShoppingOrderSheet(context, bid)),
        ),
      );
    }
    return _ShopButton(
      bid: bid,
      uri: uri,
      launcher: launcher,
      flat: flat,
      focus: focus,
      onOrdered: showOrdered
          ? () => unawaited(openShoppingOrderSheet(context, bid))
          : null,
      label: merchant.isEmpty
          ? l.shoppingOpenShop
          : l.shoppingOrderAt(shoppingButtonMerchant(merchant)),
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
    required this.flat,
    this.focus,
    this.onOrdered,
    this.launcher,
  });

  final BidModel bid;

  /// Site à ouvrir dans le navigateur quand la vitrine ne peut pas l'ouvrir.
  final Uri uri;
  final String label;
  final bool flat;

  /// Mise en avant du bouton, une seule fois.
  final ShoppingOrderFocus? focus;

  /// « C'est commandé », avec lui dans la barre. Nul : il est seul.
  final VoidCallback? onOrdered;
  final ExternalUrlLauncher? launcher;

  @override
  State<_ShopButton> createState() => _ShopButtonState();
}

class _ShopButtonState extends State<_ShopButton> {
  /// Ouverture en cours (jusqu'au retour du site) : garde locale, aucun état
  /// affiché.
  bool _opening = false;

  /// Retour sur la fiche, même si le site ouvert a été remplacé par celui
  /// d'une autre boutique.
  late final ShoppingReturnWatcher _returns = ShoppingReturnWatcher(
    onReturn: _onReturn,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _returns.attach(context);
  }

  @override
  void dispose() {
    _returns.dispose();
    super.dispose();
  }

  void _open() {
    if (_opening) return;
    _opening = true;
    unawaited(HapticFeedback.lightImpact());
    final args = shoppingSiteArgsForParcel(widget.bid);
    if (args != null && GoRouter.maybeOf(context) != null) {
      // La garde est rendue au retour ([_onReturn]), jamais à la fin du
      // `push` : go_router ne la signale pas toujours.
      unawaited(context.push<Object?>(kShoppingSiteRoute, extra: args));
      return;
    }
    unawaited(_openBrowser());
  }

  /// De retour du site : la fiche est relue, une commande a pu y être
  /// enregistrée. Rien pour un écran que ce bouton n'a pas ouvert.
  void _onReturn() {
    if (!_opening) return;
    _opening = false;
    final bids = context.read<BidBloc?>();
    if (bids == null || bids.isClosed) return;
    bids.add(BidDetailExternalChangeDetected(widget.bid.id));
  }

  Future<void> _openBrowser() async {
    final opener =
        widget.launcher ??
        getItSafe<ExternalUrlLauncher>() ??
        ExternalUrlLauncher();
    final opened = await opener.open(widget.uri);
    _opening = false;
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
    final icon = inApp ? 'store' : 'external-link';
    Widget ring(Widget button) =>
        _FocusRing(focus: widget.focus, child: button);
    final onOrdered = widget.onOrdered;
    if (onOrdered == null) {
      return ring(
        DonyButton(
          key: const Key('shopping-footer-shop'),
          label: widget.label,
          iconAsset: icon,
          flat: widget.flat,
          onPressed: _open,
        ),
      );
    }
    return DonyActionRow(
      primary: DonyBarAction(
        key: const Key('shopping-footer-shop'),
        label: widget.label,
        iconAsset: icon,
        onPressed: _open,
        wrap: ring,
      ),
      secondary: DonyBarAction(
        key: const Key('shopping-footer-ordered'),
        label: context.l10n.shoppingOrderPlaced,
        variant: DonyButtonVariant.secondary,
        onPressed: onOrdered,
      ),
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
