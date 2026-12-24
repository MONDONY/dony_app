import 'dart:async';

import 'package:dony/core/config/shopping_flag.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/services/external_url_launcher.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/shopping/bloc/shopping_cart_checks_cubit.dart';
import 'package:dony/features/shopping/bloc/shopping_merchants_cubit.dart';
import 'package:dony/features/shopping/bloc/shopping_selection_cubit.dart';
import 'package:dony/features/shopping/bloc/shopping_site_card_cubit.dart';
import 'package:dony/features/shopping/bloc/shopping_site_cubit.dart';
import 'package:dony/features/shopping/data/models/shopping_merchant.dart';
import 'package:dony/features/shopping/domain/shopping_journey_step.dart';
import 'package:dony/features/shopping/domain/shopping_product_snapshot.dart';
import 'package:dony/features/shopping/domain/shopping_selection.dart';
import 'package:dony/features/shopping/presentation/shopping_card_refused_sheet.dart';
import 'package:dony/features/shopping/presentation/shopping_cart_panel.dart';
import 'package:dony/features/shopping/presentation/shopping_copy_bar.dart';
import 'package:dony/features/shopping/presentation/shopping_order_sheet.dart';
import 'package:dony/features/shopping/presentation/shopping_parcel_site_bar.dart';
import 'package:dony/features/shopping/presentation/shopping_pay_guard_sheet.dart';
import 'package:dony/features/shopping/presentation/shopping_product_reader.dart';
import 'package:dony/features/shopping/presentation/shopping_routes.dart';
import 'package:dony/features/shopping/presentation/shopping_selection_bar.dart';
import 'package:dony/features/shopping/presentation/shopping_selection_sheet.dart';
import 'package:dony/features/shopping/presentation/shopping_site_bottom_card.dart';
import 'package:dony/features/shopping/presentation/shopping_site_controller.dart';
import 'package:dony/features/shopping/presentation/shopping_steps_header.dart';
import 'package:dony/features/shopping/presentation/shopping_traveler_strip.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:webview_flutter/webview_flutter.dart';

/// Site d'un marchand affiché dans l'app (`/shopping/site`), sous un bandeau
/// Yadony. La page n'est jamais modifiée ; elle n'est lue que par le script
/// constant du lecteur de fiche produit, au tap sur « Ajouter » (`ShoppingSiteController.runReaderScript`).
///
/// De haut en bas : la barre
/// (croix de sortie, nom de la boutique ou hôte seul d'un « Autre site »,
/// bouton « Aide »), avec dessous la ligne « acs.banque.fr dans Yadony » au
/// cadenas seulement quand la page quitte le site ouvert (banque du 3-D
/// Secure, autre site : `shoppingIsSameSite` pour une boutique de la
/// vitrine, hôte lié seulement pour un « Autre site ») ; les trois étapes du parcours
/// (`ShoppingStepsBar`) ; le voyageur choisi et son dernier jour pour
/// commander ici ([ShoppingTravelerStrip]) ; le rappel de paiement
/// (« Vous payez Zara directement, avec votre carte… »), à la première
/// visite seulement et fermable (`ShoppingSiteBannerMemory`, ensuite dans
/// l'aide) ; la page ; la carte du colis accepté (`ShoppingSiteBottomCard`,
/// rien tant qu'aucun colis n'attend sa commande, sinon une ligne « Livrer
/// chez Moussa » qui se déplie sur l'adresse et « C'est commandé ») ;
/// enfin, drapeau Shopping allumé, la barre du bas (`ShoppingSelectionBar` :
/// la ligne « Ma liste », qui ouvre `ShoppingSelectionSheet`, puis
/// « Ajouter » et « Réserver », qui ouvre les voyageurs). Sur le site d'une boutique de la vitrine, seuls les colis de
/// cette boutique sont proposés. Ouvert par « Commander chez » d'un colis
/// ([ShoppingSiteArgs.bidId]), ce colis est choisi d'office. Clavier ouvert
/// (champ du formulaire du marchand), le rappel, la carte et la barre
/// s'effacent, et la barre de copie (`ShoppingCopyBar`, 52 dp, juste
/// au-dessus du clavier) s'affiche quand un colis est affiché avec son
/// adresse : elle reste copiable au moment où le marchand la demande.
///
/// Page de paiement affichée sans l'adresse d'un voyageur : la feuille
/// « Attendez avant de payer » ([ShoppingPayGuardSheet]) prévient, une fois.
///
/// Retour du téléphone : la page précédente du site, puis la sortie. La
/// croix sort aussitôt. Sortie : l'écran d'où le site a été ouvert, la
/// vitrine sinon.
///
/// Pas de scarabée de signalement : sa capture d'écran partirait chez
/// Sentry avec la page du marchand (panier, adresse, carte). Le replay est
/// en pause sur cette route et la bulle de l'assistant masquée.
class ShoppingSiteScreen extends StatelessWidget {
  const ShoppingSiteScreen({super.key, required this.args});

  final ShoppingSiteArgs args;

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<ShoppingMerchantsCubit>(
          create: (_) => getIt<ShoppingMerchantsCubit>()..load(),
        ),
        BlocProvider<ShoppingSiteCubit>(
          create: (_) => getIt<ShoppingSiteCubit>()
            ..opened(
              merchantCode: args.merchantCode,
              startUrl: args.startUrl,
              withParcel: args.bidId != null,
            ),
        ),
        BlocProvider<ShoppingSelectionCubit>(
          create: (_) => getIt<ShoppingSelectionCubit>(),
        ),
        BlocProvider<ShoppingSiteCardCubit>(
          create: (_) {
            final cubit = getIt<ShoppingSiteCardCubit>();
            unawaited(
              cubit.load(bidId: args.bidId, merchantCode: args.merchantCode),
            );
            return cubit;
          },
        ),
        BlocProvider<ShoppingCartChecksCubit>(
          create: (_) => getIt<ShoppingCartChecksCubit>(),
        ),
      ],
      child: _ShoppingSiteView(args: args),
    );
  }
}

class _ShoppingSiteView extends StatefulWidget {
  const _ShoppingSiteView({required this.args});

  final ShoppingSiteArgs args;

  @override
  State<_ShoppingSiteView> createState() => _ShoppingSiteViewState();
}

class _ShoppingSiteViewState extends State<_ShoppingSiteView> {
  late final ShoppingSiteController _site;

  /// Lecteur de la fiche produit affichée : seul chemin vers le script
  /// constant du contrôleur.
  late final ShoppingProductReader _reader;

  /// Sortie en cours : un second retour ou un second appui sur la croix ne
  /// relance pas la navigation.
  bool _leaving = false;

  @override
  void initState() {
    super.initState();
    final cubit = context.read<ShoppingSiteCubit>();
    _site = ShoppingSiteController(
      startUrl: widget.args.startUrl,
      onPageStarted: cubit.pageStarted,
      onPageFinished: cubit.pageFinished,
      onPageShown: cubit.pageShown,
      onMainFrameError: cubit.mainFrameFailed,
      onBlockedLink: _onBlockedLink,
    )..webView;
    _reader = ShoppingProductReader(
      runScript: (_) => _site.runReaderScript(),
      currentUrl: _site.currentUrl,
      title: _site.title,
    );
  }

  void _onBlockedLink() {
    if (!mounted) return;
    DonySnackbar.show(context, message: context.l10n.shoppingSiteLinkBlocked);
  }

  /// Quitte le site : l'écran d'où il a été ouvert, la vitrine sinon (route
  /// ouverte seule, par un lien ou une restauration).
  void _leave() {
    if (_leaving || !mounted) return;
    _leaving = true;
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(kShoppingHomeRoute);
    }
  }

  /// Retour du téléphone : d'abord la page précédente du site, puis la
  /// sortie. Sans ce relais, le retour quittait le site depuis n'importe
  /// quelle page, panier compris.
  Future<void> _onSystemBack(bool didPop, Object? _) async {
    if (didPop || _leaving) return;
    if (await _site.goBack()) return;
    _leave();
  }

  /// Page de paiement sans l'adresse d'un voyageur : prévient une fois par
  /// ouverture du site.
  Future<void> _guardPayment() async {
    if (!_shouldGuardPayment()) return;
    final cards = context.read<ShoppingSiteCardCubit>();
    if (!await cards.confirmNoParcelToOrder()) return;
    // La page ou l'écran a pu changer pendant la relecture des colis.
    if (!mounted || !_shouldGuardPayment()) return;
    if (!context.read<ShoppingSiteCubit>().takePayGuard()) return;
    await _showPayGuard();
  }

  /// Rien pour un site ouvert par « Commander chez », ni tant que les colis
  /// ne sont pas lus ([ShoppingSiteCardState.noParcelToOrder]), ni hors du
  /// site ouvert (page de la banque : la validation 3-D Secure ne se coupe
  /// pas), ni sous un autre écran.
  bool _shouldGuardPayment() {
    final site = context.read<ShoppingSiteCubit>().state;
    return widget.args.bidId == null &&
        site.paymentPage &&
        _onOpenSite(site.host) &&
        context.read<ShoppingSiteCardCubit>().state.noParcelToOrder &&
        shoppingVisible() &&
        (ModalRoute.of(context)?.isCurrent ?? true);
  }

  Future<void> _showPayGuard() async {
    final site = context.read<ShoppingSiteCubit>();
    final choice = await ShoppingPayGuardSheet.show(
      context,
      hasItems: ShoppingSelectionStore.forMerchant(_merchantKey).isNotEmpty,
    );
    site.payGuardAnswered(choice);
    if (!mounted) return;
    switch (choice) {
      case ShoppingPayGuardChoice.findTraveler:
        unawaited(_openTrips(surface: 'pay_guard'));
      case ShoppingPayGuardChoice.makeList:
        unawaited(_site.goToStart());
      case ShoppingPayGuardChoice.payAnyway || null:
        break;
    }
  }

  /// Voyageurs déjà en train de s'ouvrir : un second appui n'ouvre et ne
  /// mesure rien.
  bool _openingTrips = false;

  /// Les voyageurs qui peuvent recevoir les articles de cette boutique,
  /// par-dessus le site : le retour y ramène.
  Future<void> _openTrips({required String surface}) async {
    if (_openingTrips || !mounted) return;
    _openingTrips = true;
    final draft = context.read<ShoppingSelectionCubit>().findTraveler(
      _merchantKey,
      surface: surface,
    );
    await context.push<Object?>(
      kShoppingTripsRoute,
      extra: ShoppingTripsArgs.forNewOrder(draft),
    );
    _openingTrips = false;
  }

  /// « C'est commandé » : la feuille, puis, une fois la commande enregistrée,
  /// l'écran d'où le site a été ouvert, qui montre le suivi du colis. Il n'y a
  /// plus rien à faire chez le marchand.
  Future<void> _order() async {
    final cards = context.read<ShoppingSiteCardCubit>();
    final bid = cards.beginOrder();
    if (bid == null) return;
    BidModel? updated;
    try {
      updated = await ShoppingOrderSheet.show(context, bid: bid);
    } finally {
      if (updated == null || !mounted) unawaited(cards.orderFinished(updated));
    }
    if (updated == null || !mounted || _leaving) return;
    _leaving = true;
    if (context.canPop()) {
      context.pop<Object?>(kShoppingSiteOrdered);
    } else {
      context.go('/bids/${bid.id}');
    }
  }

  /// Boutique des articles de la liste : code de la vitrine, sinon hôte
  /// affiché (une demande porte une seule boutique).
  String get _merchantKey =>
      widget.args.merchantCode ??
      shoppingSiteDisplayHost(widget.args.startUrl.host);

  void _openHelp() {
    context.read<ShoppingSiteCubit>().helpOpened();
    // Nom de la boutique de la vitrine seulement : un autre site reçoit le
    // rappel générique (jamais l'hôte dans une phrase de rappel).
    final merchant = _merchant(context.read<ShoppingMerchantsCubit>().state);
    unawaited(
      ShoppingCardRefusedSheet.show(
        context,
        merchantName: merchant?.name,
        onOpenInBrowser: () => unawaited(_openInBrowser(surface: 'help')),
      ),
    );
  }

  void _retry() {
    context.read<ShoppingSiteCubit>().retry();
    unawaited(_site.retry());
  }

  /// Le site dans le navigateur du téléphone : la page affichée si elle est
  /// sur le site ouvert ([_onOpenSite]), sinon l'adresse de départ. Jamais la
  /// page de la banque (3-D Secure) ni celle d'un autre site : sans les
  /// données du paiement, elle n'ouvrirait qu'une erreur. Secours de la carte refusée ou de la
  /// banque qui ne s'affiche pas ([surface] `help`, feuille d'aide) et de la
  /// page en échec (`error`) ; mesuré une fois le navigateur ouvert.
  Future<void> _openInBrowser({required String surface}) async {
    final cubit = context.read<ShoppingSiteCubit>();
    final shown = await _site.currentUrl();
    final url = shown != null && _onOpenSite(shown.host)
        ? shown
        : widget.args.startUrl;
    final launcher = getIt.isRegistered<ExternalUrlLauncher>()
        ? getIt<ExternalUrlLauncher>()
        : ExternalUrlLauncher();
    final opened = await launcher.open(url);
    if (opened) cubit.browserOpened(surface: surface);
    if (opened || !mounted) return;
    DonySnackbar.show(
      context,
      message: context.l10n.shoppingSiteBrowserFailed,
      type: DonySnackbarType.error,
    );
  }

  /// Boutique de la vitrine ouverte, `null` pour un autre site.
  ShoppingMerchant? _merchant(List<ShoppingMerchant> merchants) {
    final code = widget.args.merchantCode;
    if (code == null) return null;
    return shoppingMerchantByCode(merchants, code) ??
        shoppingMerchantByCode(kEmbeddedShoppingMerchants, code);
  }

  /// La page d'hôte [host] est-elle sur le site ouvert ? Boutique de la
  /// vitrine : son domaine entier (`m.zara.com` sur `www.zara.com`,
  /// `shoppingIsSameSite`). « Autre site » : même hôte ou sous-domaine de
  /// l'un ou l'autre seulement (`shoppingHostsRelated`), jamais un voisin
  /// sous le même domaine parent : sur un hébergeur
  /// (`maboutique.myshopify.com`), `autre.myshopify.com` est un autre
  /// marchand et la ligne au cadenas doit le dire. Même prédicat que le
  /// rangement d'un article dans « Ma liste » (`shoppingIsOnOpenSite`).
  bool _onOpenSite(String host) => shoppingIsOnOpenSite(
    host,
    widget.args.startUrl.host,
    vitrine: widget.args.merchantCode != null,
  );

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final merchants = context.watch<ShoppingMerchantsCubit>().state;
    final merchant = _merchant(merchants);
    // Nom de la boutique, ou hôte seul : jamais l'adresse complète, elle
    // peut porter un jeton de session.
    final title =
        merchant?.name ?? shoppingSiteDisplayHost(widget.args.startUrl.host);
    final merchantKey = _merchantKey;
    // Lu au-dessus du Scaffold : son corps ne voit plus le clavier
    // (`resizeToAvoidBottomInset`). Aussi sous la feuille de commande : la
    // carte a lu son cubit avant de l'ouvrir, son retrait ne gêne rien.
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    // Ligne au cadenas seulement hors du site ouvert : sur la boutique elle
    // répète le titre et prend 29 dp à la page.
    final host = context.select<ShoppingSiteCubit, String>((c) => c.state.host);
    final offSite = host.isNotEmpty && !_onOpenSite(host);
    // Colis pour lequel le site a été ouvert, sa fiche relue : on commande, on
    // n'ajoute plus rien à une liste.
    final ordering = context.select<ShoppingSiteCardCubit, BidModel?>((c) {
      final selected = c.state.selected;
      return selected != null && selected.id == widget.args.bidId
          ? selected
          : null;
    });
    // Fiche de ce colis encore en lecture : ni « Ajouter » ni « Réserver », qui
    // disparaîtraient aussitôt.
    final waiting = context.select<ShoppingSiteCardCubit, bool>(
      (c) =>
          c.state.expectParcel && c.state.view == ShoppingSiteCardView.loading,
    );
    final site = (
      merchantKey: merchantKey,
      merchantCode: widget.args.merchantCode,
      merchantName: merchant?.name,
    );
    return MultiBlocListener(
      listeners: [
        BlocListener<ShoppingSiteCubit, ShoppingSiteState>(
          // Chaque page de paiement affichée : après celle de la banque, la
          // caisse du marchand prévient encore.
          listenWhen: (a, b) => b.paymentPage && a.pageSerial != b.pageSerial,
          listener: (_, _) => unawaited(_guardPayment()),
        ),
        BlocListener<ShoppingSiteCardCubit, ShoppingSiteCardState>(
          listenWhen: (a, b) => !a.noParcelToOrder && b.noParcelToOrder,
          listener: (_, _) => unawaited(_guardPayment()),
        ),
        BlocListener<ShoppingSiteCardCubit, ShoppingSiteCardState>(
          listenWhen: (a, b) => a.selected?.id != b.selected?.id,
          listener: (context, state) {
            final bid = state.selected;
            if (bid == null || bid.id != widget.args.bidId) return;
            unawaited(context.read<ShoppingCartChecksCubit>().start(bid));
          },
        ),
      ],
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: _onSystemBack,
        child: Scaffold(
          resizeToAvoidBottomInset: true,
          appBar: DonyAppBar(
            title: title,
            // Croix : quitter le site. Le retour du téléphone, lui, recule
            // d'abord dans le site.
            leadingIcon: Icons.close_rounded,
            leadingIconAsset: 'x',
            onBack: _leave,
            showFeedback: false,
            actions: [
              IconButton(
                key: const Key('shopping-site-help'),
                tooltip: l.shoppingSiteHelp,
                icon: DonyIcon('circle-help', color: cs.onSurface),
                onPressed: _openHelp,
              ),
            ],
            bottom: offSite ? const _SiteHostLine() : null,
          ),
          body: SafeArea(
            top: false,
            // Android 15 impose l'edge-to-edge : sans cette marge, le bas de la
            // page (bouton « Payer » de la caisse) passe sous la barre de
            // navigation.
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Les trois étapes ; clavier ouvert, elles rendent leur place au
                // formulaire du marchand.
                if (!keyboardOpen)
                  ShoppingStepsBar(
                    step: widget.args.bidId == null
                        ? ShoppingJourneyStep.choose
                        : ShoppingJourneyStep.order,
                  ),
                // Voyageur choisi sur l'accueil Shopping et dernier jour pour
                // commander ici ; rien pour un colis déjà accepté.
                if (!keyboardOpen && widget.args.bidId == null)
                  ShoppingTravelerStrip(
                    merchantCode: widget.args.merchantCode,
                    merchantName: merchant?.name,
                  ),
                // Première visite seulement ; clavier ouvert, il s'efface
                // pour que le champ du marchand reste visible au-dessus de la
                // barre de copie.
                if (!keyboardOpen)
                  BlocSelector<ShoppingSiteCubit, ShoppingSiteState, bool>(
                    selector: (state) => state.reminderVisible,
                    builder: (context, visible) => visible
                        ? _PaymentReminder(merchantName: merchant?.name)
                        : const SizedBox.shrink(),
                  ),
                if (!keyboardOpen && ordering != null)
                  ShoppingCartPanel(
                    items: ordering.shopping?.items ?? const [],
                    onOpen: (item) =>
                        unawaited(_site.openItem(item.productUrl)),
                  ),
                Expanded(
                  key: const Key('shopping-site-page'),
                  // La page occupe toute la place sous le rappel ; la vue
                  // d'erreur la recouvre sans la démonter (la WebView garde
                  // son historique pour « Réessayer » et le retour).
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      WebViewWidget(controller: _site.webView),
                      BlocBuilder<ShoppingSiteCubit, ShoppingSiteState>(
                        buildWhen: (a, b) =>
                            a.loading != b.loading || a.failed != b.failed,
                        builder: (context, state) {
                          if (state.failed) {
                            return _SiteErrorView(
                              onRetry: _retry,
                              onOpenInBrowser: () =>
                                  unawaited(_openInBrowser(surface: 'error')),
                            );
                          }
                          if (!state.loading) return const SizedBox.shrink();
                          return const Positioned(
                            top: 0,
                            left: 0,
                            right: 0,
                            child: LinearProgressIndicator(minHeight: 2),
                          );
                        },
                      ),
                    ],
                  ),
                ),
                // Clavier ouvert (champ du marchand) : le bas de la page laisse
                // place à la barre de copie quand un colis est affiché avec son
                // adresse, pour la coller au moment où le marchand la demande ;
                // rien sinon. Le Scaffold se redimensionne : la barre reste
                // juste au-dessus du clavier. Clavier fermé, elle reste montée :
                // les lignes déjà copiées ne se perdent pas d'un champ à
                // l'autre.
                //
                // Clé obligatoire : au passage du clavier, ses voisins du haut
                // et du bas changent de type ; sans elle, la colonne recrée la
                // barre et les lignes copiées repartent à zéro.
                BlocSelector<
                  ShoppingSiteCardCubit,
                  ShoppingSiteCardState,
                  BidModel?
                >(
                  key: const Key('shopping-site-copy-bar'),
                  selector: shoppingCopyBarBid,
                  // Clé du colis : un autre colis (commande enregistrée,
                  // colis suivant) repart d'une barre neuve, jamais avec le
                  // numéro ni les lignes cochées du précédent.
                  builder: (context, bid) => bid == null
                      ? const SizedBox.shrink()
                      : Visibility(
                          key: ValueKey(bid.id),
                          visible: keyboardOpen,
                          maintainState: true,
                          child: ShoppingCopyBar(bid: bid),
                        ),
                ),
                if (keyboardOpen)
                  const SizedBox.shrink()
                else if (ordering != null)
                  BlocSelector<
                    ShoppingSiteCardCubit,
                    ShoppingSiteCardState,
                    bool
                  >(
                    selector: (state) => state.ordering,
                    builder: (context, busy) => ShoppingParcelSiteBar(
                      bid: ordering,
                      ordering: busy,
                      onOrdered: () => unawaited(_order()),
                    ),
                  )
                else ...[
                  // Rien à l'état 1 ; une ligne repliée aux états 2 et 3.
                  // Carte du colis accepté : affichage d'un achat déjà créé,
                  // interrupteur du back seul (`ShoppingSiteCardCubit`).
                  const ShoppingSiteBottomCard(),
                  // « Ma liste », « Ajouter » et « Réserver » : point d'entrée d'un nouvel
                  // achat, seulement si le Shopping est visible pour ce compte
                  // (back ET drapeau PostHog), même quand le site est ouvert
                  // par « Commander chez ».
                  ListenableBuilder(
                    listenable: shoppingVisibilityListenable,
                    builder: (context, _) => shoppingVisible() && !waiting
                        ? ShoppingSelectionBar(
                            reader: _reader,
                            merchantKey: merchantKey,
                            merchantCode: widget.args.merchantCode,
                            merchantName: title,
                            // Un article lu sur un autre site que celui
                            // ouvert (lien suivi vers une autre boutique)
                            // devient un « Autre site » sous son hôte.
                            siteHost: widget.args.startUrl.host,
                            onReserve: () =>
                                unawaited(_openTrips(surface: 'site_bar')),
                            onOpenSelection: () => unawaited(
                              ShoppingSelectionSheet.show(
                                context,
                                initialMerchantKey: merchantKey,
                                site: site,
                                // Vitrine du back, repli embarqué si vide.
                                merchants: merchants.isEmpty
                                    ? kEmbeddedShoppingMerchants
                                    : merchants,
                              ),
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Ligne sous la barre du haut : cadenas et site réellement affiché
/// (« zara.com dans Yadony »), qui suit la page (banque du 3-D Secure,
/// autre site, redirection du serveur) : mise à jour par les changements
/// d'adresse de la WebView et relue à la fin de chaque page, jamais par le
/// début provisoire d'une navigation. Hôte seul, jamais le chemin ni les
/// paramètres.
class _SiteHostLine extends StatelessWidget implements PreferredSizeWidget {
  const _SiteHostLine();

  static const double _height = 28;

  @override
  Size get preferredSize => const Size.fromHeight(_height + 1);

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final host = context.select<ShoppingSiteCubit, String>((c) => c.state.host);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: _height,
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: DonyLayout.hPadding(context),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ExcludeSemantics(
                  child: DonyIcon('lock', size: 12, color: cs.onSurfaceVariant),
                ),
                const SizedBox(width: DonySpacing.xs),
                Flexible(
                  child: Text(
                    l.shoppingSiteHostLine(shoppingSiteDisplayHost(host)),
                    key: const Key('shopping-site-host'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: tt.labelMedium?.copyWith(color: cs.onSurfaceVariant),
                  ),
                ),
              ],
            ),
          ),
        ),
        const Divider(height: 1),
      ],
    );
  }
}

/// Rappel de paiement sous la barre : « Vous payez [marchand] directement,
/// avec votre carte. Votre carte va chez le marchand, pas chez Yadony. »
///
/// Montré à la première visite d'un site seulement (`ShoppingSiteCubit`,
/// `ShoppingSiteBannerMemory`), en entier ; la croix le ferme. Ensuite, il
/// reste dans l'aide « ? ».
class _PaymentReminder extends StatelessWidget {
  const _PaymentReminder({required this.merchantName});

  /// Nom de la boutique, `null` pour un autre site (« ce marchand »).
  final String? merchantName;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final name = merchantName;
    final text = name == null
        ? l.shoppingSiteReminderGeneric
        : l.shoppingSiteReminder(name);
    return Material(
      key: const Key('shopping-site-reminder'),
      color: cs.primaryContainer,
      child: Padding(
        padding: EdgeInsetsDirectional.only(
          start: DonyLayout.hPadding(context),
          end: DonySpacing.xs,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: DonySpacing.md + 1),
              child: ExcludeSemantics(
                child: DonyIcon('credit-card', size: 16, color: cs.primary),
              ),
            ),
            const SizedBox(width: DonySpacing.sm),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: DonySpacing.md),
                child: Text(
                  text,
                  style: tt.bodySmall?.copyWith(
                    color: cs.onPrimaryContainer,
                    fontWeight: FontWeight.w700,
                    height: 1.35,
                  ),
                ),
              ),
            ),
            IconButton(
              key: const Key('shopping-site-reminder-close'),
              tooltip: l.shoppingSiteReminderClose,
              onPressed: context.read<ShoppingSiteCubit>().dismissReminder,
              icon: DonyIcon('x', size: 18, color: cs.primary),
            ),
          ],
        ),
      ),
    );
  }
}

/// Vue d'erreur de la page principale : « Réessayer » recharge, et un lien
/// ouvre la page dans le navigateur du téléphone (un site qui refuse d'être
/// affiché dans une app y fonctionne).
class _SiteErrorView extends StatelessWidget {
  const _SiteErrorView({required this.onRetry, required this.onOpenInBrowser});

  final VoidCallback onRetry;
  final VoidCallback onOpenInBrowser;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return ColoredBox(
      key: const Key('shopping-site-error'),
      color: cs.surface,
      child: Center(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(
            horizontal: DonyLayout.hPadding(context),
            vertical: DonySpacing.xl,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ExcludeSemantics(
                child: DonyIcon(
                  'wifi-off',
                  size: 48,
                  color: cs.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: DonySpacing.base),
              Text(
                l.shoppingSiteErrorTitle,
                style: tt.titleLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: DonySpacing.sm),
              Text(
                l.shoppingSiteErrorBody,
                style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: DonySpacing.xl),
              DonyButton(
                key: const Key('shopping-site-retry'),
                label: l.commonRetry,
                onPressed: onRetry,
              ),
              const SizedBox(height: DonySpacing.sm),
              TextButton.icon(
                key: const Key('shopping-site-open-browser'),
                onPressed: onOpenInBrowser,
                icon: DonyIcon('external-link', size: 16, color: cs.primary),
                label: Text(
                  l.shoppingSiteOpenInBrowser,
                  maxLines: 1,
                  softWrap: false,
                ),
                style: TextButton.styleFrom(
                  minimumSize: const Size(kDonyMinTapTarget, kDonyMinTapTarget),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
