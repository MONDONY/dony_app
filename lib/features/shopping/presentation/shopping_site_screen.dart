import 'dart:async';

import 'package:dony/core/config/shopping_flag.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/services/external_url_launcher.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/shopping/bloc/shopping_merchants_cubit.dart';
import 'package:dony/features/shopping/bloc/shopping_selection_cubit.dart';
import 'package:dony/features/shopping/bloc/shopping_site_card_cubit.dart';
import 'package:dony/features/shopping/bloc/shopping_site_cubit.dart';
import 'package:dony/features/shopping/data/models/shopping_merchant.dart';
import 'package:dony/features/shopping/presentation/shopping_card_refused_sheet.dart';
import 'package:dony/features/shopping/presentation/shopping_copy_bar.dart';
import 'package:dony/features/shopping/presentation/shopping_find_traveler_button.dart';
import 'package:dony/features/shopping/presentation/shopping_product_reader.dart';
import 'package:dony/features/shopping/presentation/shopping_routes.dart';
import 'package:dony/features/shopping/presentation/shopping_selection_bar.dart';
import 'package:dony/features/shopping/presentation/shopping_selection_sheet.dart';
import 'package:dony/features/shopping/presentation/shopping_site_bottom_card.dart';
import 'package:dony/features/shopping/presentation/shopping_site_controller.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:webview_flutter/webview_flutter.dart';

/// Site d'un marchand affiché dans l'app (`/shopping/site`), sous un bandeau
/// Yadony. La page n'est jamais modifiée ; elle n'est lue que par le script
/// constant du lecteur de fiche produit, au tap sur « Ajouter à ma
/// sélection » (`ShoppingSiteController.runReaderScript`).
///
/// De haut en bas : la barre (croix de sortie, nom de la boutique ou hôte
/// seul d'un « Autre site », bouton « Aide » qui ouvre la feuille « carte
/// refusée », puis une ligne « zara.com dans Yadony » avec un cadenas : le
/// site réellement affiché), le rappel de paiement repliable (« Vous payez
/// Zara directement, avec votre carte… »), drapeau Shopping allumé la barre
/// « Ajouter à ma sélection » et son sac (`ShoppingSelectionBar`, grisée
/// hors d'une fiche produit ; le sac ouvre « Ma sélection »,
/// `ShoppingSelectionSheet`), la page, puis la carte du bas
/// (`ShoppingSiteBottomCard`, sous la page, réductible) : « Trouver un
/// voyageur » tant qu'aucun colis n'attend de commande (achat gardé en
/// brouillon avec les articles de la boutique dans la sélection, recherche
/// des trajets en avion), sinon l'adresse du voyageur
/// et « J'ai passé commande », avec le choix du colis s'il y en a plusieurs.
/// Sur le site d'une boutique de la vitrine, seuls les colis de cette
/// boutique sont proposés. Ouvert par « Commander chez » d'un colis
/// ([ShoppingSiteArgs.bidId]), ce colis est choisi d'office. Clavier ouvert
/// (champ du formulaire du marchand), le rappel de paiement et la barre de
/// sélection s'effacent, et la carte laisse place à la barre de copie
/// (`ShoppingCopyBar`, 52 dp, juste au-dessus du clavier) quand un colis est
/// affiché avec son adresse : elle reste copiable au moment où le marchand
/// la demande. Sans colis affiché, rien : la page garde toute la place.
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

  void _openHelp() {
    context.read<ShoppingSiteCubit>().helpOpened();
    unawaited(ShoppingCardRefusedSheet.show(context));
  }

  void _retry() {
    context.read<ShoppingSiteCubit>().retry();
    unawaited(_site.retry());
  }

  /// La page dans le navigateur du téléphone : celle affichée si elle est en
  /// `https`, sinon l'adresse de départ.
  Future<void> _openInBrowser() async {
    final url = await _site.currentUrl() ?? widget.args.startUrl;
    final launcher = getIt.isRegistered<ExternalUrlLauncher>()
        ? getIt<ExternalUrlLauncher>()
        : ExternalUrlLauncher();
    final opened = await launcher.open(url);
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

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final merchant = _merchant(context.watch<ShoppingMerchantsCubit>().state);
    // Nom de la boutique, ou hôte seul : jamais l'adresse complète, elle
    // peut porter un jeton de session.
    final title =
        merchant?.name ?? shoppingSiteDisplayHost(widget.args.startUrl.host);
    // Boutique des articles de la sélection : code de la vitrine, sinon hôte
    // affiché (une demande porte une seule boutique).
    final merchantKey =
        widget.args.merchantCode ??
        shoppingSiteDisplayHost(widget.args.startUrl.host);
    // Lu au-dessus du Scaffold : son corps ne voit plus le clavier
    // (`resizeToAvoidBottomInset`). Aussi sous la feuille de commande : la
    // carte a lu son cubit avant de l'ouvrir, son retrait ne gêne rien.
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    return PopScope(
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
          bottom: const _SiteHostLine(),
        ),
        body: SafeArea(
          top: false,
          // Android 15 impose l'edge-to-edge : sans cette marge, le bas de la
          // page (bouton « Payer » de la caisse) passe sous la barre de
          // navigation.
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Clavier ouvert : le rappel s'efface comme la barre de
              // sélection, pour que le champ du marchand reste visible au
              // dessus de la barre de copie (360×640 : ~110 dp de page
              // sinon).
              if (!keyboardOpen) _PaymentReminder(merchantName: merchant?.name),
              if (!keyboardOpen)
                ValueListenableBuilder<ShoppingConfig>(
                  valueListenable: shoppingConfigListenable,
                  builder: (context, config, _) => config.enabled
                      ? ShoppingSelectionBar(
                          reader: _reader,
                          merchantKey: merchantKey,
                          merchantCode: widget.args.merchantCode,
                          merchantName: title,
                          // Un article lu sur un autre site que celui
                          // ouvert (lien suivi vers une autre boutique)
                          // devient un « Autre site » sous son hôte.
                          siteHost: widget.args.startUrl.host,
                          onOpenSelection: () => unawaited(
                            ShoppingSelectionSheet.show(
                              context,
                              initialMerchantKey: merchantKey,
                            ),
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
              Expanded(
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
                            onOpenInBrowser: () => unawaited(_openInBrowser()),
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
              // Clavier ouvert (champ du marchand) : la carte, trop haute,
              // laisse place à la barre de copie quand un colis est affiché
              // avec son adresse, pour la coller au moment où le marchand la
              // demande ; rien sinon. Le Scaffold se redimensionne : la barre
              // reste juste au-dessus du clavier.
              if (keyboardOpen)
                BlocSelector<
                  ShoppingSiteCardCubit,
                  ShoppingSiteCardState,
                  BidModel?
                >(
                  selector: shoppingCopyBarBid,
                  // Clé du colis : un autre colis (commande enregistrée,
                  // colis suivant) repart d'une barre neuve, jamais avec le
                  // numéro ni le « Copié » du précédent.
                  builder: (context, bid) => bid == null
                      ? const SizedBox.shrink()
                      : ShoppingCopyBar(key: ValueKey(bid.id), bid: bid),
                )
              else
                ShoppingSiteBottomCard(
                  findTraveler: ShoppingFindTravelerButton(
                    merchantKey: merchantKey,
                    merchantName: merchant?.name,
                  ),
                ),
            ],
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
/// Repliable sur une ligne ; le repli est gardé d'une page à l'autre et
/// pour la session (`ShoppingSiteBannerMemory`).
class _PaymentReminder extends StatelessWidget {
  const _PaymentReminder({required this.merchantName});

  /// Nom de la boutique, `null` pour un autre site (« ce marchand »).
  final String? merchantName;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final collapsed = context.select<ShoppingSiteCubit, bool>(
      (c) => c.state.reminderCollapsed,
    );
    final name = merchantName;
    final text = collapsed
        ? (name == null
              ? l.shoppingSiteReminderShortGeneric
              : l.shoppingSiteReminderShort(name))
        : (name == null
              ? l.shoppingSiteReminderGeneric
              : l.shoppingSiteReminder(name));
    final toggle = context.read<ShoppingSiteCubit>().toggleReminder;
    return Material(
      key: const Key('shopping-site-reminder'),
      color: cs.primaryContainer,
      child: InkWell(
        onTap: toggle,
        child: AnimatedSize(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          alignment: Alignment.topCenter,
          child: Padding(
            padding: EdgeInsetsDirectional.only(
              start: DonyLayout.hPadding(context),
              end: DonySpacing.xs,
            ),
            child: Row(
              crossAxisAlignment: collapsed
                  ? CrossAxisAlignment.center
                  : CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: EdgeInsets.only(
                    top: collapsed ? 0 : DonySpacing.md + 1,
                  ),
                  child: ExcludeSemantics(
                    child: DonyIcon('credit-card', size: 16, color: cs.primary),
                  ),
                ),
                const SizedBox(width: DonySpacing.sm),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      vertical: collapsed ? 0 : DonySpacing.md,
                    ),
                    child: Text(
                      text,
                      maxLines: collapsed ? 1 : null,
                      overflow: collapsed ? TextOverflow.ellipsis : null,
                      style: tt.bodySmall?.copyWith(
                        color: cs.onPrimaryContainer,
                        fontWeight: FontWeight.w700,
                        height: 1.35,
                      ),
                    ),
                  ),
                ),
                IconButton(
                  key: const Key('shopping-site-reminder-toggle'),
                  tooltip: collapsed
                      ? l.shoppingSiteReminderExpand
                      : l.shoppingSiteReminderCollapse,
                  onPressed: toggle,
                  icon: AnimatedRotation(
                    turns: collapsed ? 0 : 0.5,
                    duration: const Duration(milliseconds: 180),
                    child: DonyIcon(
                      'chevron-down',
                      size: 18,
                      color: cs.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),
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
