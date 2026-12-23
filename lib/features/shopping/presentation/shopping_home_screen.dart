import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/utils/maybe_read.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/auth/bloc/auth_bloc.dart';
import 'package:dony/features/auth/bloc/auth_state.dart';
import 'package:dony/features/connectivity/bloc/connectivity_cubit.dart';
import 'package:dony/features/connectivity/bloc/connectivity_state.dart';
import 'package:dony/features/shopping/bloc/shopping_departures_cubit.dart';
import 'package:dony/features/shopping/bloc/shopping_home_cubit.dart';
import 'package:dony/features/shopping/bloc/shopping_merchants_cubit.dart';
import 'package:dony/features/shopping/bloc/shopping_ongoing_cubit.dart';
import 'package:dony/features/shopping/bloc/shopping_selection_cubit.dart';
import 'package:dony/features/shopping/data/models/shopping_merchant.dart';
import 'package:dony/features/shopping/domain/shopping_journey_step.dart';
import 'package:dony/features/shopping/domain/shopping_merchant_labels.dart';
import 'package:dony/features/shopping/domain/shopping_merchant_search.dart';
import 'package:dony/features/shopping/domain/shopping_site_url.dart';
import 'package:dony/features/shopping/presentation/shopping_departures_view.dart';
import 'package:dony/features/shopping/presentation/shopping_merchant_tile.dart';
import 'package:dony/features/shopping/presentation/shopping_ongoing_section.dart';
import 'package:dony/features/shopping/presentation/shopping_other_site_field.dart';
import 'package:dony/features/shopping/presentation/shopping_return_watcher.dart';
import 'package:dony/features/shopping/presentation/shopping_routes.dart';
import 'package:dony/features/shopping/presentation/shopping_steps_header.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// Accueil Shopping (`/shopping`), ouvert par la tuile « Shopping » du nouvel
/// accueil quand la fonction est allumée.
///
/// Voyageur d'abord ([ShoppingDeparturesView]) : ville, qui y part, boutiques
/// à temps. Quand le back ne sait pas donner les départs
/// ([ShoppingDeparturesStatus.unavailable] : version antérieure, panne), la
/// vitrine d'avant s'affiche, sans message ([_Showcase]), et les départs se
/// redemandent dès que possible ([_DeparturesRetry]).
class ShoppingHomeScreen extends StatelessWidget {
  const ShoppingHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<ShoppingMerchantsCubit>(
          create: (_) => getIt<ShoppingMerchantsCubit>()..load(),
        ),
        BlocProvider<ShoppingHomeCubit>(
          create: (_) => getIt<ShoppingHomeCubit>()..opened(),
        ),
        BlocProvider<ShoppingOngoingCubit>(
          create: (_) {
            final cubit = getIt<ShoppingOngoingCubit>();
            unawaited(cubit.load());
            return cubit;
          },
        ),
        BlocProvider<ShoppingSelectionCubit>(
          create: (_) => getIt<ShoppingSelectionCubit>(),
        ),
        BlocProvider<ShoppingDeparturesCubit>(
          create: (_) {
            // Ville du profil : seulement si aucune n'a encore été choisie.
            final user = maybeRead<AuthBloc>(context)?.state.currentUser;
            final cubit = getIt<ShoppingDeparturesCubit>();
            unawaited(
              cubit.load(
                profileCity: user?.city,
                profileCountry: user?.country,
              ),
            );
            return cubit;
          },
        ),
      ],
      child: const _ShoppingHomeView(),
    );
  }
}

class _ShoppingHomeView extends StatelessWidget {
  const _ShoppingHomeView();

  @override
  Widget build(BuildContext context) {
    final merchants = context.watch<ShoppingMerchantsCubit>().state;
    final unavailable = context.select<ShoppingDeparturesCubit, bool>(
      (c) => c.state.status == ShoppingDeparturesStatus.unavailable,
    );
    return Scaffold(
      appBar: DonyAppBar(title: context.l10n.homeHubServiceShopping),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const ShoppingStepsBar(step: ShoppingJourneyStep.choose),
          Expanded(
            child: unavailable
                ? _DeparturesRetry(child: _Showcase(merchants: merchants))
                : ShoppingDeparturesView(
                    merchants: merchants,
                    onOpenMerchant: (m) => _openMerchant(context, m),
                    onOpenLink: (url) => _openLink(
                      context,
                      url,
                      merchants,
                      ShoppingSiteSource.otherSite,
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

/// Vitrine d'avant montrée après un échec : les départs se redemandent dès que
/// la connexion revient, au retour sur l'écran et à la reprise de l'app. Jamais
/// pendant une recherche : l'écran changerait sous le doigt.
class _DeparturesRetry extends StatefulWidget {
  const _DeparturesRetry({required this.child});

  final Widget child;

  @override
  State<_DeparturesRetry> createState() => _DeparturesRetryState();
}

class _DeparturesRetryState extends State<_DeparturesRetry>
    with WidgetsBindingObserver {
  late final ShoppingReturnWatcher _returns = ShoppingReturnWatcher(
    onReturn: _retry,
  );
  StreamSubscription<ConnectivityState>? _network;

  /// L'app a quitté l'écran, pas un simple coup d'œil au centre de contrôle.
  bool _wasHidden = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _network = maybeRead<ConnectivityCubit>(context)?.stream.listen((state) {
      if (state.justReconnected && _returns.onTop) _retry();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _returns.attach(context);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.hidden) _wasHidden = true;
    if (state != AppLifecycleState.resumed || !_wasHidden) return;
    _wasHidden = false;
    if (_returns.onTop) _retry();
  }

  void _retry() {
    if (context.read<ShoppingHomeCubit>().state.query.trim().isNotEmpty) return;
    unawaited(context.read<ShoppingDeparturesCubit>().retry());
  }

  @override
  void dispose() {
    unawaited(_network?.cancel());
    WidgetsBinding.instance.removeObserver(this);
    _returns.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Vitrine d'avant le choix du voyageur : l'introduction, « En cours » quand
/// l'expéditeur a un achat en route ([ShoppingOngoingSection] : colis à
/// commander, transport à payer, sélection, discussions), « Comment ça
/// marche » en trois étapes, le champ « Chercher une boutique ou coller un
/// lien », les puces de catégorie et la grille des boutiques, terminée par
/// « Autre site ». Une boutique ou un lien valide ouvre le site du marchand
/// dans l'app (`/shopping/site`, adresse en `extra`, jamais en paramètre
/// d'URL).
class _Showcase extends StatelessWidget {
  const _Showcase({required this.merchants});

  final List<ShoppingMerchant> merchants;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final h = DonyLayout.hPadding(context);
    final state = context.watch<ShoppingHomeCubit>().state;
    final categories = shoppingCategoriesOf(merchants);
    // Une catégorie disparue de la vitrine (relue depuis le back) vaut « Tout ».
    final category = categories.contains(state.category)
        ? state.category
        : null;
    final visible = filterShoppingMerchants(
      merchants,
      query: state.query,
      category: category,
    );
    final isLink = looksLikeShoppingLink(state.query);
    final check = isLink ? checkShoppingSiteUrl(state.query) : null;
    final link = check?.url;
    // La raison d'un refus s'affiche une fois le texte envoyé ou collé ;
    // pendant la frappe, une ligne neutre invite à valider.
    final issue = check?.issue;

    return ListView(
      key: const Key('shopping-home-list'),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: EdgeInsets.fromLTRB(
        h,
        DonySpacing.base,
        h,
        DonySpacing.huge + MediaQuery.paddingOf(context).bottom,
      ),
      children: [
        Text(
          l.shoppingHomeIntro,
          style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
        ),
        const SizedBox(height: DonySpacing.base),
        ShoppingOngoingSection(merchants: merchants),
        const _HowItWorksCard(),
        const SizedBox(height: DonySpacing.base),
        // Un lien collé peut porter un jeton de session : hors du replay.
        DonyReplayMask(
          child: DonySearchField(
            key: const Key('shopping-home-search'),
            hint: l.shoppingHomeSearchHint,
            onChanged: context.read<ShoppingHomeCubit>().queryChanged,
            onSubmitted: (text) {
              if (!looksLikeShoppingLink(text)) return;
              final url = parseShoppingSiteUrl(text);
              if (url == null) {
                context.read<ShoppingHomeCubit>().querySubmitted();
                return;
              }
              _openLink(context, url, merchants, ShoppingSiteSource.searchLink);
            },
          ),
        ),
        if (link != null) ...[
          const SizedBox(height: DonySpacing.sm),
          _OpenLinkCard(
            url: link,
            onTap: () => _openLink(
              context,
              link,
              merchants,
              ShoppingSiteSource.searchLink,
            ),
          ),
        ] else if (issue != null && state.linkIssueVisible) ...[
          const SizedBox(height: DonySpacing.sm),
          DonyFieldError(
            message: shoppingSiteUrlIssueMessage(l, issue),
            textKey: const Key('shopping-link-error'),
          ),
        ] else if (issue != null) ...[
          const SizedBox(height: DonySpacing.sm),
          Text(
            l.shoppingLinkPending,
            key: const Key('shopping-link-pending'),
            style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
          ),
        ],
        if (categories.length > 1) ...[
          const SizedBox(height: DonySpacing.base),
          _CategoryChips(categories: categories, selected: category),
        ],
        const SizedBox(height: DonySpacing.base),
        if (visible.isEmpty && !isLink) ...[
          Text(
            l.shoppingHomeEmpty,
            key: const Key('shopping-home-empty'),
            style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
          ),
          const SizedBox(height: DonySpacing.md),
        ],
        DonyActionTileGrid(
          tiles: [
            for (final m in visible)
              ShoppingMerchantTile(
                key: Key('shopping-merchant-${m.code}'),
                merchant: m,
                onTap: () => _openMerchant(context, m),
              ),
            ShoppingOtherSiteTile(
              key: const Key('shopping-other-site'),
              onTap: () => unawaited(_openOtherSite(context, merchants)),
            ),
          ],
        ),
      ],
    );
  }
}

/// Ouvre le site de la boutique [merchant] à son adresse de départ.
void _openMerchant(BuildContext context, ShoppingMerchant merchant) {
  context.read<ShoppingHomeCubit>().siteOpened(
    source: ShoppingSiteSource.merchant,
    merchantCode: merchant.code,
  );
  unawaited(
    context.push<Object?>(
      kShoppingSiteRoute,
      extra: ShoppingSiteArgs(
        merchantCode: merchant.code,
        startUrl: merchant.startUrl,
      ),
    ),
  );
}

/// Ouvre un lien validé. Le lien d'une boutique de la vitrine garde son code
/// (mesures, demande préremplie) ; un autre site n'en a pas.
void _openLink(
  BuildContext context,
  Uri url,
  List<ShoppingMerchant> merchants,
  ShoppingSiteSource source,
) {
  final known = shoppingMerchantForUrl(merchants, url);
  context.read<ShoppingHomeCubit>().siteOpened(
    source: source,
    merchantCode: known?.code,
  );
  unawaited(
    context.push<Object?>(
      kShoppingSiteRoute,
      extra: ShoppingSiteArgs(merchantCode: known?.code, startUrl: url),
    ),
  );
}

Future<void> _openOtherSite(
  BuildContext context,
  List<ShoppingMerchant> merchants,
) async {
  final url = await ShoppingOtherSiteSheet.show(context);
  if (url == null || !context.mounted) return;
  _openLink(context, url, merchants, ShoppingSiteSource.otherSite);
}

/// « Comment ça marche » : les trois étapes d'un achat en ligne.
class _HowItWorksCard extends StatelessWidget {
  const _HowItWorksCard();

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final steps = [
      l.shoppingHomeStep1,
      l.shoppingHomeStep2,
      l.shoppingHomeStep3,
    ];
    return DonyCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l.shoppingHomeHowTitle, style: tt.titleLarge),
          for (var i = 0; i < steps.length; i++) ...[
            const SizedBox(height: DonySpacing.md),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ExcludeSemantics(
                  child: Container(
                    width: 26,
                    height: 26,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: cs.primary,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '${i + 1}',
                      style: tt.labelLarge?.copyWith(color: cs.onPrimary),
                    ),
                  ),
                ),
                const SizedBox(width: DonySpacing.md),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Text(
                      steps[i],
                      style: tt.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Puces de catégorie : « Tout » puis les catégories de la vitrine.
class _CategoryChips extends StatelessWidget {
  const _CategoryChips({required this.categories, required this.selected});

  final List<String> categories;
  final String? selected;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cubit = context.read<ShoppingHomeCubit>();
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      child: Row(
        children: [
          DonyChip(
            key: const Key('shopping-category-all'),
            label: l.shoppingHomeCategoryAll,
            selected: selected == null,
            singleLine: true,
            onTap: () => cubit.categorySelected(null),
          ),
          for (final c in categories) ...[
            const SizedBox(width: DonySpacing.sm),
            DonyChip(
              key: Key('shopping-category-$c'),
              label: shoppingCategoryLabel(l, c),
              selected: selected == c,
              singleLine: true,
              onTap: () => cubit.categorySelected(c),
            ),
          ],
        ],
      ),
    );
  }
}

/// « Ouvrir ce site » sous un lien valide collé dans la recherche. Seul
/// l'hôte est affiché, et la carte reste hors du replay.
class _OpenLinkCard extends StatelessWidget {
  const _OpenLinkCard({required this.url, required this.onTap});

  final Uri url;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return DonyReplayMask(
      child: MergeSemantics(
        child: Semantics(
          button: true,
          child: DonyCard(
            key: const Key('shopping-open-link'),
            onTap: onTap,
            child: Row(
              children: [
                DonyIconContainer(
                  iconAsset: 'link',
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
                        l.shoppingOpenSite,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: tt.titleSmall?.copyWith(color: cs.primary),
                      ),
                      Text(
                        url.host,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: tt.bodySmall?.copyWith(
                          color: cs.onSurfaceVariant,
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
      ),
    );
  }
}
