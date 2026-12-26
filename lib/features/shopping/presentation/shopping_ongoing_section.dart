import 'dart:async';

import 'package:dony/core/config/shopping_flag.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/get_it_safe.dart';
import 'package:dony/core/services/external_url_launcher.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/shopping/bloc/shopping_ongoing_cubit.dart';
import 'package:dony/features/shopping/bloc/shopping_selection_cubit.dart';
import 'package:dony/features/shopping/data/models/shopping_merchant.dart';
import 'package:dony/features/shopping/domain/shopping_cash.dart';
import 'package:dony/features/shopping/domain/shopping_parcel_progress.dart';
import 'package:dony/features/shopping/domain/shopping_selection.dart';
import 'package:dony/features/shopping/domain/shopping_site_targets.dart';
import 'package:dony/features/shopping/presentation/shopping_merchant_logo.dart';
import 'package:dony/features/shopping/presentation/shopping_parcel_labels.dart';
import 'package:dony/features/shopping/presentation/shopping_return_watcher.dart';
import 'package:dony/features/shopping/presentation/shopping_routes.dart';
import 'package:dony/features/shopping/presentation/shopping_selection_sheet.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// « En cours » : ce que l'expéditeur a laissé en route, en tête de la
/// vitrine Shopping, du plus urgent au moins urgent. Une ligne par achat, un
/// seul bouton à droite ; toucher la ligne ouvre l'achat.
///
/// 1. **À commander** : colis accepté sans commande. « Commander » ouvre le
///    site de la boutique avec le colis (adresse à copier au-dessus du clavier,
///    panier du marchand, « C'est commandé ») ; la ligne ouvre le colis.
/// 2. **Transport à payer** : « Payer » et la ligne ouvrent la demande.
/// 3. **Votre liste**, une ligne par boutique : « Réserver » ; la ligne ouvre
///    « Ma liste », où l'on modifie et d'où l'on retourne à la boutique.
/// 4. **En discussion** : la ligne seule, qui ouvre la demande.
///
/// Rien à montrer (ou visiteur sans compte, ou fonction éteinte,
/// [ShoppingOngoingCubit.available]) : rien de rendu, aucune place prise. Pas
/// de squelette ni de message d'erreur : la section apparaît en 220 ms, d'un
/// coup si le téléphone réduit les animations.
///
/// Un seul écran s'ouvre à la fois. À chaque retour sur la vitrine, d'où que
/// l'on revienne, et à chaque retour de l'app au premier plan, les colis à
/// commander sont relus : une commande a pu être enregistrée, ou le voyageur
/// annuler, et un tel colis ne doit pas rester « À commander ».
///
/// Entière sous `DonyReplayMask` : prénoms, articles et montants. [merchants] :
/// vitrine servie par le back (repli embarqué). Lit [ShoppingOngoingCubit] et
/// [ShoppingSelectionCubit] au-dessus d'elle.
class ShoppingOngoingSection extends StatefulWidget {
  const ShoppingOngoingSection({super.key, required this.merchants});

  final List<ShoppingMerchant> merchants;

  @override
  State<ShoppingOngoingSection> createState() => _ShoppingOngoingSectionState();
}

class _ShoppingOngoingSectionState extends State<ShoppingOngoingSection>
    with AutomaticKeepAliveClientMixin, WidgetsBindingObserver {
  late ShoppingOngoingCubit _ongoing;

  /// Retour sur la vitrine, d'où que l'on revienne.
  late final ShoppingReturnWatcher _returns = ShoppingReturnWatcher(
    onReturn: _onBack,
  );

  /// L'app a quitté l'écran (pas un simple coup d'œil au centre de contrôle
  /// ou Face ID, qui ne la rend qu'inactive).
  bool _wasHidden = false;

  /// Un écran, une feuille ou le navigateur s'ouvre : les autres appuis
  /// n'ouvrent rien. Garde locale, aucun état affiché.
  bool _opening = false;

  /// Colis pour lequel un écran a été ouvert, à relire au retour.
  String? _openedBidId;

  /// La section a quelque chose à l'écran, et le nombre d'articles de la
  /// sélection (mesure d'affichage).
  bool _visible = false;
  int _selectionItems = 0;

  /// La liste de la vitrine démonte ce qui sort de l'écran : sans cela, le
  /// retour d'une boutique ouverte par sa tuile ne serait pas vu.
  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _ongoing = context.read<ShoppingOngoingCubit>();
    _returns.attach(context);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _returns.dispose();
    super.dispose();
  }

  /// Retour au premier plan : le voyageur a pu accepter ou annuler pendant
  /// l'absence, et une push reçue en arrière-plan ne prévient pas la section.
  /// Sous un autre écran, la relecture se fait au retour ([_onBack]).
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.hidden) {
      _wasHidden = true;
      return;
    }
    if (state != AppLifecycleState.resumed || !_wasHidden) return;
    _wasHidden = false;
    if (mounted && _returns.onTop) _reread();
  }

  /// De retour sur la vitrine.
  void _onBack() {
    _opening = false;
    _reread();
    _logShown();
  }

  /// Relit la fiche des colis à commander, puis la liste. La fiche, parce que
  /// la liste du back est gardée 8 s ; tous ces colis, parce que le site d'une
  /// boutique propose « C'est commandé » pour chacun des siens, d'où
  /// qu'il ait été ouvert.
  void _reread() {
    final changed = {
      ?_openedBidId,
      for (final bid in _ongoing.state.toOrder) bid.id,
    };
    _openedBidId = null;
    if (changed.isEmpty) unawaited(_ongoing.refresh());
    for (final id in changed) {
      unawaited(_ongoing.refresh(changedBidId: id));
    }
  }

  void _logShown() {
    if (!mounted || !_visible || !_returns.onTop) return;
    _ongoing.shown(selectionItems: _selectionItems);
  }

  /// Joue [open] si rien d'autre ne s'ouvre, et mesure le geste.
  void _once(
    VoidCallback open, {
    ShoppingOngoingAction? action,
    String? merchantCode,
  }) {
    if (_opening) return;
    _opening = true;
    if (action != null) _ongoing.tapped(action, merchantCode: merchantCode);
    open();
  }

  /// Écran poussé par-dessus la vitrine ; la garde est rendue au retour
  /// ([_onBack]).
  void _push(String route, {Object? extra, String? bidId}) {
    _openedBidId = bidId;
    unawaited(context.push<void>(route, extra: extra));
  }

  /// Site du marchand dans l'app ; sans adresse sûre, [browser] dans le
  /// navigateur du téléphone.
  void _openSite(ShoppingSiteArgs? args, {required Uri browser}) =>
      unawaited(args != null ? _openSiteInApp(args) : _openBrowser(browser));

  /// Le site dans l'app ; la commande du colis enregistrée là-bas ouvre sa
  /// fiche, qui en montre le suivi.
  Future<void> _openSiteInApp(ShoppingSiteArgs args) async {
    _openedBidId = args.bidId;
    final result = await context.push<Object?>(kShoppingSiteRoute, extra: args);
    if (result != kShoppingSiteOrdered || !mounted) return;
    unawaited(context.push<void>('/bids/${args.bidId}'));
  }

  Future<void> _openBrowser(Uri url) async {
    final launcher = getItSafe<ExternalUrlLauncher>() ?? ExternalUrlLauncher();
    final opened = await launcher.open(url);
    _opening = false;
    if (opened || !mounted) return;
    DonySnackbar.show(
      context,
      message: context.l10n.shoppingShopOpenFailed,
      type: DonySnackbarType.error,
    );
  }

  /// Feuille « Ma liste » sur la boutique [merchantKey]. Un écran qu'elle
  /// ouvre en se fermant passe par le routeur, comme les autres ; « Reprendre
  /// chez » rouvre le site d'ici.
  Future<void> _openSelection(String merchantKey) async {
    List<ShoppingSelectionItem>? resumed;
    await ShoppingSelectionSheet.show(
      context,
      initialMerchantKey: merchantKey,
      merchants: widget.merchants,
      onResume: (items) => resumed = items,
    );
    _opening = false;
    if (resumed case final items? when mounted) _resume(items);
  }

  void _openThread(BidModel bid, ShoppingOngoingAction action) => _once(
    () => _push('/bids/${bid.id}/negotiation', bidId: bid.id),
    action: action,
    merchantCode: bid.shopping?.merchantCode,
  );

  void _openParcel(BidModel bid) => _once(
    () => _push('/bids/${bid.id}', extra: bid, bidId: bid.id),
    action: ShoppingOngoingAction.parcel,
    merchantCode: bid.shopping?.merchantCode,
  );

  void _orderAt(BidModel bid, Uri browser) => _once(
    () => _openSite(shoppingSiteArgsForParcel(bid), browser: browser),
    action: ShoppingOngoingAction.order,
    merchantCode: bid.shopping?.merchantCode,
  );

  void _resume(List<ShoppingSelectionItem> items) => _once(
    () => _openSite(
      shoppingSiteArgsForSelection(items, widget.merchants),
      browser: items.first.productUrl.resolve('/'),
    ),
    action: ShoppingOngoingAction.resume,
    merchantCode: items.first.merchantCode,
  );

  /// Mesuré par le cubit de la sélection (`shopping_find_traveler_tapped`),
  /// pas par la section.
  void _findTraveler(String merchantKey) => _once(() {
    final draft = context.read<ShoppingSelectionCubit>().findTraveler(
      merchantKey,
      surface: 'home',
    );
    _push(kShoppingTripsRoute, extra: ShoppingTripsArgs.forNewOrder(draft));
  });

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final ongoing = context.watch<ShoppingOngoingCubit>();
    final selection = context
        .select<ShoppingSelectionCubit, List<ShoppingSelectionItem>>(
          (cubit) => cubit.state.items,
        );
    return DonyReplayMask(
      // Back ou drapeau PostHog du compte : la section suit les deux
      // (`ShoppingOngoingCubit.available`).
      child: ListenableBuilder(
        listenable: shoppingVisibilityListenable,
        builder: (context, _) {
          _visible =
              ongoing.available &&
              (selection.isNotEmpty || !ongoing.state.isEmpty);
          _selectionItems = selection.length;
          WidgetsBinding.instance.addPostFrameCallback((_) => _logShown());
          final child = _visible
              ? _blocks(context, ongoing.state, selection)
              : const SizedBox(width: double.infinity);
          // Pas d'`AnimatedSize` à durée nulle : il se remettrait en page
          // pendant sa propre mise en page (assertion).
          if (MediaQuery.disableAnimationsOf(context)) return child;
          return AnimatedSize(
            duration: DonyDuration.base,
            curve: DonyCurve.enter,
            alignment: Alignment.topCenter,
            child: child,
          );
        },
      ),
    );
  }

  Widget _blocks(
    BuildContext context,
    ShoppingOngoingState state,
    List<ShoppingSelectionItem> selection,
  ) {
    final l = context.l10n;
    // Boutiques dans l'ordre de leur premier article.
    final shops = <String, List<ShoppingSelectionItem>>{};
    for (final item in selection) {
      (shops[item.merchantKey] ??= []).add(item);
    }
    final rows = <Widget>[
      for (final bid in state.toOrder)
        _OrderRow(
          key: Key('shopping-ongoing-order-${bid.id}'),
          bid: bid,
          onOrder: (browser) => _orderAt(bid, browser),
          onTap: () => _openParcel(bid),
        ),
      for (final bid in state.toPay)
        _PayRow(
          key: Key('shopping-ongoing-pay-${bid.id}'),
          bid: bid,
          onPay: () => _openThread(bid, ShoppingOngoingAction.pay),
          onTap: () => _openThread(bid, ShoppingOngoingAction.thread),
        ),
      for (final MapEntry(:key, value: items) in shops.entries)
        _SelectionRow(
          key: Key('shopping-ongoing-selection-$key'),
          items: items,
          onReserve: () => _findTraveler(key),
          onTap: () => _once(
            () => unawaited(_openSelection(key)),
            action: ShoppingOngoingAction.edit,
            merchantCode: items.first.merchantCode,
          ),
        ),
      for (final bid in state.inDiscussion)
        _TalkRow(
          key: Key('shopping-ongoing-talk-${bid.id}'),
          bid: bid,
          onTap: () => _openThread(bid, ShoppingOngoingAction.thread),
        ),
    ];
    return Column(
      key: const Key('shopping-ongoing'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          key: const Key('shopping-ongoing-title'),
          header: true,
          child: Text(
            l.shoppingOngoingTitle,
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        for (final row in rows)
          Padding(
            key: ValueKey(row.key),
            padding: const EdgeInsets.only(top: DonySpacing.md),
            child: row,
          ),
        const SizedBox(height: DonySpacing.lg),
      ],
    );
  }
}

/// Boutique d'un colis, « le marchand » sans nom.
String _merchantOf(AppLocalizations l, BidModel bid) {
  final name = bid.shopping?.merchantName.trim() ?? '';
  return name.isEmpty ? l.shoppingMerchantFallback : name;
}

/// Colis accepté, à commander chez le marchand.
class _OrderRow extends StatelessWidget {
  const _OrderRow({
    super.key,
    required this.bid,
    required this.onOrder,
    required this.onTap,
  });

  final BidModel bid;

  /// Reçoit l'adresse du site pour le navigateur du téléphone.
  final void Function(Uri browser) onOrder;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final shopping = bid.shopping;
    final departure = bid.departureDate;
    final site = shopping == null ? null : shoppingMerchantUri(shopping);
    return _Row(
      mark: ShoppingMerchantLogo(code: shopping?.merchantCode),
      title: l.shoppingOngoingOrderTitle(_merchantOf(l, bid)),
      line: departure == null
          ? l.shoppingOngoingOrderLineNoDate(shoppingTravelerMid(l, bid))
          : l.shoppingOngoingOrderLine(
              shoppingTravelerStart(l, bid),
              // La date ne se coupe pas en fin de ligne.
              shoppingDayLabel(l, departure).replaceAll(' ', '\u00A0'),
            ),
      onTap: onTap,
      // Sans site à ouvrir, reste le colis.
      action: site == null
          ? null
          : DonyButton(
              key: Key('shopping-ongoing-shop-${bid.id}'),
              label: l.shoppingOngoingOrder,
              flat: true,
              compact: true,
              fullWidth: false,
              onPressed: () => onOrder(site),
            ),
    );
  }
}

/// Prix accordé, transport à payer.
class _PayRow extends StatelessWidget {
  const _PayRow({
    super.key,
    required this.bid,
    required this.onPay,
    required this.onTap,
  });

  final BidModel bid;
  final VoidCallback onPay;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return _Row(
      mark: ShoppingMerchantLogo(code: bid.shopping?.merchantCode),
      title: l.shoppingOngoingPayTitle(_merchantOf(l, bid)),
      line: l.shoppingOngoingOrderLineNoDate(shoppingTravelerMid(l, bid)),
      onTap: onTap,
      action: DonyButton(
        key: Key('shopping-ongoing-pay-button-${bid.id}'),
        label: l.shoppingOngoingPay,
        flat: true,
        compact: true,
        fullWidth: false,
        onPressed: onPay,
      ),
    );
  }
}

/// Articles de la sélection d'une boutique.
class _SelectionRow extends StatelessWidget {
  const _SelectionRow({
    super.key,
    required this.items,
    required this.onReserve,
    required this.onTap,
  });

  /// Au moins un article, tous de la même boutique.
  final List<ShoppingSelectionItem> items;
  final VoidCallback onReserve;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final first = items.first;
    return _Row(
      mark: ShoppingMerchantLogo(code: first.merchantCode),
      title: l.shoppingOngoingSelectionTitle(first.merchantName),
      line: l.shoppingSelectionItems(items.length),
      onTap: onTap,
      action: DonyButton(
        key: Key('shopping-ongoing-find-${first.merchantKey}'),
        label: l.shoppingSelectionReserve,
        variant: DonyButtonVariant.secondary,
        compact: true,
        fullWidth: false,
        onPressed: onReserve,
      ),
    );
  }
}

/// Proposition en discussion, ou accord en espèces que le voyageur doit
/// encore confirmer.
class _TalkRow extends StatelessWidget {
  const _TalkRow({super.key, required this.bid, required this.onTap});

  final BidModel bid;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final confirming = shoppingCashAgreementPending(bid);
    final traveler = shoppingTravelerMid(l, bid);
    final name = bid.shopping?.merchantName.trim() ?? '';
    final merchant = name.isEmpty ? l.shoppingRequestTitleBare : name;
    final departure = bid.departureDate;
    return _Row(
      mark: DonyIconContainer(
        iconAsset: confirming ? 'hourglass' : 'messages-square',
        backgroundColor: cs.primary.withValues(alpha: 0.12),
        iconColor: cs.primary,
      ),
      title: confirming
          ? l.shoppingOngoingConfirming(traveler)
          : l.shoppingOngoingTalkTitle(traveler),
      line: departure == null
          ? merchant
          : l.shoppingSiteCardParcelLine(
              merchant,
              shoppingDayLabel(l, departure),
            ),
      onTap: onTap,
    );
  }
}

/// Une ligne de la section : logo ou icône, titre, une phrase, puis son seul
/// bouton, ou un chevron. En grand texte, le bouton passe dessous.
class _Row extends StatelessWidget {
  const _Row({
    required this.mark,
    required this.title,
    required this.line,
    required this.onTap,
    this.action,
  });

  final Widget mark;
  final String title;
  final String line;
  final VoidCallback onTap;
  final Widget? action;

  static const double _sideBySideMaxScale = 1.2;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final action = this.action;
    final below =
        action != null &&
        MediaQuery.textScalerOf(context).scale(1) > _sideBySideMaxScale;
    final row = Row(
      children: [
        mark,
        const SizedBox(width: DonySpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: DonySpacing.xxs),
              Text(
                line,
                style: tt.bodySmall?.copyWith(
                  color: cs.onSurfaceVariant,
                  height: 1.35,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
        if (!below) ...[
          const SizedBox(width: DonySpacing.sm),
          action ??
              DonyIcon('chevron-right', size: 20, color: cs.onSurfaceVariant),
        ],
      ],
    );
    return Semantics(
      button: true,
      child: DonyCard(
        onTap: onTap,
        child: below
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: DonySpacing.sm,
                children: [
                  row,
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: action,
                  ),
                ],
              )
            : row,
      ),
    );
  }
}
