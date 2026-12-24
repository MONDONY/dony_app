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
import 'package:dony/features/shopping/data/models/shopping_view.dart';
import 'package:dony/features/shopping/domain/shopping_cash.dart';
import 'package:dony/features/shopping/domain/shopping_parcel_progress.dart';
import 'package:dony/features/shopping/domain/shopping_selection.dart';
import 'package:dony/features/shopping/domain/shopping_site_targets.dart';
import 'package:dony/features/shopping/presentation/shopping_item_row.dart';
import 'package:dony/features/shopping/presentation/shopping_items_list.dart';
import 'package:dony/features/shopping/presentation/shopping_parcel_labels.dart';
import 'package:dony/features/shopping/presentation/shopping_return_watcher.dart';
import 'package:dony/features/shopping/presentation/shopping_routes.dart';
import 'package:dony/features/shopping/presentation/shopping_selection_sheet.dart';
import 'package:dony/features/shopping/presentation/shopping_sender_footer.dart'
    show shoppingButtonMerchant;
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// Articles montrés par carte avant « + N autres articles ».
const int _kMaxItems = 5;

/// « En cours » : ce que l'expéditeur a laissé en route, en tête de la
/// vitrine Shopping, du plus urgent au moins urgent.
///
/// 1. **À commander** : colis accepté sans commande. Articles, « Commander
///    chez [boutique] » (le site dans l'app avec le colis : adresse à copier
///    au-dessus du clavier, panier du marchand, « C'est commandé ») et
///    « Voir mon colis ». Seul bloc qui invite à payer un marchand.
/// 2. **Transport à payer** : « Payer le transport », qui ouvre le fil.
/// 3. **Votre liste**, une carte par boutique : articles, « Modifier »
///    (feuille « Ma liste »), « Trouver un voyageur », « Reprendre chez
///    [boutique] ».
/// 4. **En discussion** : une ligne par proposition, qui ouvre le fil.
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
  /// navigateur du téléphone, avec [failure] s'il ne s'ouvre pas.
  void _openSite(
    ShoppingSiteArgs? args, {
    required Uri browser,
    required String failure,
  }) {
    if (args != null) {
      unawaited(_openSiteInApp(args));
    } else {
      unawaited(_openBrowser(browser, failure));
    }
  }

  /// Le site dans l'app ; la commande du colis enregistrée là-bas ouvre sa
  /// fiche, qui en montre le suivi.
  Future<void> _openSiteInApp(ShoppingSiteArgs args) async {
    _openedBidId = args.bidId;
    final result = await context.push<Object?>(kShoppingSiteRoute, extra: args);
    if (result != kShoppingSiteOrdered || !mounted) return;
    unawaited(context.push<void>('/bids/${args.bidId}'));
  }

  Future<void> _openBrowser(Uri url, String failure) async {
    final launcher = getItSafe<ExternalUrlLauncher>() ?? ExternalUrlLauncher();
    final opened = await launcher.open(url);
    _opening = false;
    if (opened || !mounted) return;
    DonySnackbar.show(context, message: failure, type: DonySnackbarType.error);
  }

  /// Feuille « Ma liste » sur la boutique [merchantKey]. Un écran qu'elle
  /// ouvre en se fermant passe par le routeur, comme les autres.
  Future<void> _openSelection(String merchantKey) async {
    await ShoppingSelectionSheet.show(
      context,
      initialMerchantKey: merchantKey,
      merchants: widget.merchants,
    );
    _opening = false;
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
    () => _openSite(
      shoppingSiteArgsForParcel(bid),
      browser: browser,
      failure: context.l10n.shoppingShopOpenFailed,
    ),
    action: ShoppingOngoingAction.order,
    merchantCode: bid.shopping?.merchantCode,
  );

  void _openItem(Uri url, {String? merchantCode, String? bidId}) => _once(
    () => _openSite(
      shoppingSiteArgsForItem(
        url,
        merchantCode: merchantCode,
        bidId: bidId,
        merchants: widget.merchants,
      ),
      browser: url,
      failure: context.l10n.shoppingItemOpenFailed,
    ),
    action: ShoppingOngoingAction.item,
    merchantCode: merchantCode,
  );

  void _resume(List<ShoppingSelectionItem> items) => _once(
    () => _openSite(
      shoppingSiteArgsForSelection(items, widget.merchants),
      browser: items.first.productUrl.resolve('/'),
      failure: context.l10n.shoppingShopOpenFailed,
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
    final cards = <Widget>[
      for (final bid in state.toOrder)
        _OrderCard(
          key: Key('shopping-ongoing-order-${bid.id}'),
          bid: bid,
          onOrder: (browser) => _orderAt(bid, browser),
          onParcel: () => _openParcel(bid),
          onItem: (item) => _openItem(
            item.productUrl,
            merchantCode: item.merchantCode ?? bid.shopping?.merchantCode,
            bidId: bid.id,
          ),
        ),
      for (final bid in state.toPay)
        _PayCard(
          key: Key('shopping-ongoing-pay-${bid.id}'),
          bid: bid,
          onPay: () => _openThread(bid, ShoppingOngoingAction.pay),
        ),
      for (final MapEntry(:key, value: items) in shops.entries)
        _SelectionCard(
          key: Key('shopping-ongoing-selection-$key'),
          items: items,
          onEdit: () => _once(
            () => unawaited(_openSelection(key)),
            action: ShoppingOngoingAction.edit,
            merchantCode: items.first.merchantCode,
          ),
          onMore: () => _once(() => unawaited(_openSelection(key))),
          onFindTraveler: () => _findTraveler(key),
          onResume: () => _resume(items),
          onItem: (item) =>
              _openItem(item.productUrl, merchantCode: item.merchantCode),
        ),
      for (final bid in state.inDiscussion)
        _TalkCard(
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
        for (final card in cards)
          Padding(
            key: ValueKey(card.key),
            padding: const EdgeInsets.only(top: DonySpacing.md),
            child: card,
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
class _OrderCard extends StatelessWidget {
  const _OrderCard({
    super.key,
    required this.bid,
    required this.onOrder,
    required this.onParcel,
    required this.onItem,
  });

  final BidModel bid;

  /// Reçoit l'adresse du site pour le navigateur du téléphone.
  final void Function(Uri browser) onOrder;
  final VoidCallback onParcel;
  final void Function(ShoppingItem item) onItem;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final shopping = bid.shopping;
    final items = shopping?.items ?? const <ShoppingItem>[];
    final named = shopping != null && shopping.merchantName.trim().isNotEmpty;
    final traveler = shoppingTravelerMid(l, bid);
    final departure = bid.departureDate;
    final cash = shoppingCashToCollectLabel(bid);
    final inApp = shoppingSiteArgsForParcel(bid) != null;
    final site = shopping == null ? null : shoppingMerchantUri(shopping);
    return DonyCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _CardTitle(l.shoppingOngoingOrderTitle(_merchantOf(l, bid))),
          const SizedBox(height: DonySpacing.xxs),
          _Line(
            departure == null
                ? l.shoppingOngoingOrderLineNoDate(traveler)
                : l.shoppingOngoingOrderLine(
                    traveler,
                    shoppingDayLabel(l, departure),
                  ),
          ),
          if (cash != null) ...[
            const SizedBox(height: DonySpacing.sm),
            _CashLine(l.shoppingOngoingCash(cash)),
          ],
          if (items.isNotEmpty) ...[
            const SizedBox(height: DonySpacing.md),
            ShoppingItemsList(
              items: items,
              maxRows: _kMaxItems,
              forTraveler: false,
              merchantCode: shopping?.merchantCode,
              merchantName: shopping?.merchantName,
              onOpenItem: onItem,
            ),
          ],
          const SizedBox(height: DonySpacing.base),
          if (site != null) ...[
            // Le navigateur du téléphone n'a pas la barre de copie.
            if (inApp) ...[
              _Line(l.shoppingOngoingOrderHint, align: TextAlign.center),
              const SizedBox(height: DonySpacing.sm),
            ],
            DonyButton(
              key: Key('shopping-ongoing-shop-${bid.id}'),
              label: named
                  ? l.shoppingOrderAt(
                      shoppingButtonMerchant(shopping.merchantName),
                    )
                  : l.shoppingOpenShop,
              iconAsset: inApp ? 'store' : 'external-link',
              flat: true,
              onPressed: () => onOrder(site),
            ),
            const SizedBox(height: DonySpacing.sm),
          ],
          DonyButton(
            key: Key('shopping-ongoing-parcel-${bid.id}'),
            label: l.shoppingOngoingParcel,
            flat: true,
            variant: site == null
                ? DonyButtonVariant.primary
                : DonyButtonVariant.secondary,
            onPressed: onParcel,
          ),
        ],
      ),
    );
  }
}

/// Prix accordé, transport à payer.
class _PayCard extends StatelessWidget {
  const _PayCard({super.key, required this.bid, required this.onPay});

  final BidModel bid;
  final VoidCallback onPay;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return DonyCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _CardTitle(l.shoppingOngoingPayTitle(_merchantOf(l, bid))),
          const SizedBox(height: DonySpacing.md),
          DonyButton(
            key: Key('shopping-ongoing-pay-button-${bid.id}'),
            label: l.shoppingThreadPayTransport,
            flat: true,
            onPressed: onPay,
          ),
        ],
      ),
    );
  }
}

/// Articles de la sélection d'une boutique.
class _SelectionCard extends StatelessWidget {
  const _SelectionCard({
    super.key,
    required this.items,
    required this.onEdit,
    required this.onMore,
    required this.onFindTraveler,
    required this.onResume,
    required this.onItem,
  });

  /// Au moins un article, tous de la même boutique.
  final List<ShoppingSelectionItem> items;
  final VoidCallback onEdit;
  final VoidCallback onMore;
  final VoidCallback onFindTraveler;
  final VoidCallback onResume;
  final void Function(ShoppingSelectionItem item) onItem;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final key = items.first.merchantKey;
    final merchant = items.first.merchantName;
    final shown = items.take(_kMaxItems).toList();
    final hidden = items.length - shown.length;
    return DonyCard(
      // La ligne de titre fait 48 dp à cause du lien : le haut est réduit
      // d'autant pour que le titre soit à la même hauteur que dans les
      // autres cartes.
      padding: const EdgeInsets.fromLTRB(
        DonySpacing.base,
        DonySpacing.xs,
        DonySpacing.base,
        DonySpacing.base,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: _CardTitle(l.shoppingOngoingSelectionTitle(merchant)),
              ),
              const SizedBox(width: DonySpacing.sm),
              TextButton(
                key: Key('shopping-ongoing-edit-$key'),
                onPressed: onEdit,
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(kDonyMinTapTarget, kDonyMinTapTarget),
                  // Un libellé court (« Edit ») reste calé à droite.
                  alignment: AlignmentDirectional.centerEnd,
                  foregroundColor: cs.primary,
                  textStyle: tt.labelLarge,
                ),
                child: Text(
                  l.shoppingOngoingEdit,
                  maxLines: 1,
                  softWrap: false,
                ),
              ),
            ],
          ),
          for (final (i, item) in shown.indexed) ...[
            if (i > 0) const Divider(height: DonySpacing.base),
            ShoppingItemRow(
              key: ValueKey(item.localId),
              item: item,
              keyPrefix: 'shopping-ongoing-pick',
              onOpen: isValidShoppingItemUrl(item.productUrl.toString())
                  ? () => onItem(item)
                  : null,
            ),
          ],
          if (hidden > 0)
            ShoppingMoreItemsLink(
              buttonKey: Key('shopping-ongoing-more-$key'),
              count: hidden,
              onTap: onMore,
            ),
          const SizedBox(height: DonySpacing.md),
          _Line(
            l.shoppingOngoingSelectionNote(merchant),
            align: TextAlign.center,
          ),
          const SizedBox(height: DonySpacing.sm),
          DonyButton(
            key: Key('shopping-ongoing-find-$key'),
            label: shoppingReserveLabel(l),
            iconAsset: 'plane',
            flat: true,
            onPressed: onFindTraveler,
          ),
          const SizedBox(height: DonySpacing.sm),
          DonyButton(
            key: Key('shopping-ongoing-resume-$key'),
            label: l.shoppingOngoingResume(shoppingButtonMerchant(merchant)),
            iconAsset: 'store',
            variant: DonyButtonVariant.secondary,
            onPressed: onResume,
          ),
        ],
      ),
    );
  }
}

/// Proposition en discussion, ou accord en espèces que le voyageur doit
/// encore confirmer : toute la ligne ouvre le fil.
class _TalkCard extends StatelessWidget {
  const _TalkCard({super.key, required this.bid, required this.onTap});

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
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: DonyCard(
          onTap: onTap,
          child: Row(
            children: [
              DonyIconContainer(
                iconAsset: confirming ? 'hourglass' : 'messages-square',
                size: DonyIconContainerSize.sm,
                backgroundColor: cs.primary.withValues(alpha: 0.12),
                iconColor: cs.primary,
              ),
              const SizedBox(width: DonySpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      confirming
                          ? l.shoppingOngoingConfirming(traveler)
                          : l.shoppingOngoingTalkTitle(traveler),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: DonySpacing.xxs),
                    _Line(
                      departure == null
                          ? merchant
                          : l.shoppingSiteCardParcelLine(
                              merchant,
                              shoppingDayLabel(l, departure),
                            ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: DonySpacing.sm),
              DonyIcon('chevron-right', size: 20, color: cs.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}

/// Titre d'une carte, deux lignes au plus.
class _CardTitle extends StatelessWidget {
  const _CardTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    maxLines: 2,
    overflow: TextOverflow.ellipsis,
    style: Theme.of(
      context,
    ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
  );
}

/// Ligne d'explication grise ; chiffres à largeur fixe pour les dates.
class _Line extends StatelessWidget {
  const _Line(this.text, {this.align = TextAlign.start});

  final String text;
  final TextAlign align;

  @override
  Widget build(BuildContext context) => Text(
    text,
    textAlign: align,
    style: Theme.of(context).textTheme.bodySmall?.copyWith(
      color: Theme.of(context).colorScheme.onSurfaceVariant,
      height: 1.35,
      fontFeatures: const [FontFeature.tabularFigures()],
    ),
  );
}

/// Transport en espèces : montant que la personne qui reçoit le colis
/// prépare.
class _CashLine extends StatelessWidget {
  const _CashLine(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: DonyIcon('banknote', size: 16, color: cs.primary),
        ),
        const SizedBox(width: DonySpacing.sm),
        Expanded(
          child: Text(
            text,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }
}
