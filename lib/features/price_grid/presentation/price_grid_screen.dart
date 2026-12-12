import 'dart:async';

import 'package:dony/core/currency/active_currency.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/error/error_presenter.dart';
import 'package:dony/core/pricing/commission_pricing.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/price_grid/bloc/price_grid_bloc.dart';
import 'package:dony/features/price_grid/bloc/price_grid_event.dart';
import 'package:dony/features/price_grid/bloc/price_grid_state.dart';
import 'package:dony/features/price_grid/data/models/price_grid_item_model.dart';
import 'package:dony/features/price_grid/data/models/price_grid_suggestion.dart';
import 'package:dony/features/price_grid/presentation/vitrine/price_item_sheet.dart';
import 'package:dony/features/price_grid/presentation/vitrine/price_item_tile.dart';
import 'package:dony/features/price_grid/presentation/vitrine/price_other_sheet.dart';
import 'package:dony/features/price_grid/presentation/vitrine/vitrine_tiles.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// « Mes prix par article » : la vitrine des objets que le voyageur
/// transporte. Toucher une carte ouvre sa feuille, le prix y est tapé et
/// enregistré aussitôt ; « Terminé » revient à l'écran précédent.
///
/// Quitter l'écran (« Terminé », retour de la barre, retour Android, geste
/// iOS) attend la fin de l'enregistrement en cours : l'écran précédent relit
/// la grille au retour, et la relirait sans l'article.
class PriceGridScreen extends StatelessWidget {
  const PriceGridScreen({super.key, this.suggestions = const []});

  /// Prix habituels sur la route d'un trajet (publication, carte du trajet
  /// publié) : prix de départ de la carte correspondante, ou carte « pas
  /// prise » de plus. Rien n'est ajouté sans un toucher du voyageur.
  final List<PriceGridSuggestion> suggestions;

  @override
  Widget build(BuildContext context) {
    return _SavePopGuard(child: _buildContent(context));
  }

  Widget _buildContent(BuildContext context) {
    return BlocConsumer<PriceGridBloc, PriceGridState>(
      listener: (context, state) {
        if (state is PriceGridError) {
          unawaited(ErrorPresenter.show(context, state.error));
        }
      },
      // Une action refusée émet l'erreur puis rend la grille précédente : la
      // vitrine reste à l'écran (le message passe par le listener) au lieu de
      // clignoter vers la vue d'erreur.
      buildWhen: (previous, current) =>
          !(previous is PriceGridLoaded && current is PriceGridError),
      builder: (context, state) {
        if (state is PriceGridInitial) {
          // Premier rendu : chargement différé pour ne pas émettre pendant le
          // build.
          WidgetsBinding.instance.addPostFrameCallback((_) {
            context.read<PriceGridBloc>().add(const PriceGridLoadRequested());
          });
        }
        return Scaffold(
          // `maybePop` plutôt que `pop` : il passe par le [PopScope] du
          // garde, qui retient le retour pendant un enregistrement.
          appBar: DonyAppBar(title: '', onBack: () => _back(context)),
          body: switch (state) {
            PriceGridError(:final error) => _ErrorView(
              message: ErrorPresenter.resolve(
                error,
                l10n: context.l10n,
              ).message,
              onRetry: () => context.read<PriceGridBloc>().add(
                const PriceGridLoadRequested(),
              ),
            ),
            PriceGridLoaded(:final items) => _VitrineBody(
              items: items,
              suggestions: suggestions,
            ),
            _ => const _VitrineBody.loading(),
          },
          bottomNavigationBar: state is PriceGridLoaded
              ? _VitrineFooter(count: state.items.length)
              : null,
        );
      },
    );
  }
}

/// Retour de la barre. Sans écran où revenir (écran ouvert seul), l'accueil.
Future<void> _back(BuildContext context) async {
  if (await Navigator.of(context).maybePop()) return;
  if (context.mounted) context.go('/home');
}

// ── Retour pendant un enregistrement ─────────────────────────────────────────

/// Retient le retour arrière (barre, retour Android, geste iOS) tant qu'une
/// action est en cours, puis revient une fois qu'elle a répondu.
///
/// L'écran précédent relit la grille au retour (l'interrupteur des prix par
/// article d'un trajet ne reste allumé que si elle est enregistrée) : revenir
/// avant la réponse la lui ferait relire sans l'article. Le geste iOS n'est
/// coupé que pendant l'enregistrement.
class _SavePopGuard extends StatefulWidget {
  const _SavePopGuard({required this.child});

  final Widget child;

  @override
  State<_SavePopGuard> createState() => _SavePopGuardState();
}

class _SavePopGuardState extends State<_SavePopGuard> {
  /// Un retour attend déjà la fin de l'enregistrement : un second geste n'en
  /// ajoute pas un autre. Rien d'affiché ne dépend de ce drapeau.
  bool _popQueued = false;

  Future<void> _popWhenSaved() async {
    if (_popQueued) return;
    _popQueued = true;
    await context.read<PriceGridBloc>().whenIdle();
    _popQueued = false;
    if (!mounted) return;
    // Déjà parti (« Terminé » attendait aussi), ou une feuille ouverte
    // entre-temps : `pop` fermerait autre chose que la vitrine.
    if (ModalRoute.of(context)?.isCurrent != true) return;
    if (context.canPop()) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: context.read<PriceGridBloc>().saving,
      builder: (context, saving, child) => PopScope<Object?>(
        canPop: !saving,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) unawaited(_popWhenSaved());
        },
        child: child!,
      ),
      child: widget.child,
    );
  }
}

// ── Corps ────────────────────────────────────────────────────────────────────

/// Grand titre, sous-titre et cartes sur deux colonnes, même à 360 dp.
class _VitrineBody extends StatelessWidget {
  const _VitrineBody({required this.items, required this.suggestions})
    : loading = false;

  const _VitrineBody.loading()
    : items = const [],
      suggestions = const [],
      loading = true;

  final List<PriceGridItemModel> items;
  final List<PriceGridSuggestion> suggestions;
  final bool loading;

  static const _skeletonCount = 8;

  @override
  Widget build(BuildContext context) {
    final rows = loading ? _skeletonRows() : _tileRows(context);
    final animate = !loading && !MediaQuery.disableAnimationsOf(context);

    return CustomScrollView(
      slivers: [
        const SliverPadding(
          padding: EdgeInsets.fromLTRB(
            DonySpacing.lg,
            DonySpacing.lg,
            DonySpacing.lg,
            0,
          ),
          sliver: SliverToBoxAdapter(child: _Header()),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            DonySpacing.lg,
            DonySpacing.base,
            DonySpacing.lg,
            DonySpacing.xl,
          ),
          sliver: SliverList.separated(
            itemCount: rows.length,
            separatorBuilder: (_, _) => const SizedBox(height: DonySpacing.md),
            itemBuilder: (context, index) => animate
                ? rows[index]
                      .animate()
                      .fadeIn(delay: (index * 40).ms, duration: 220.ms)
                      .slideY(begin: 0.04, curve: Curves.easeOutCubic)
                : rows[index],
          ),
        ),
      ],
    );
  }

  List<Widget> _skeletonRows() => [
    for (var i = 0; i < _skeletonCount; i += 2)
      const _TileRow(left: _TileSkeleton(), right: _TileSkeleton()),
  ];

  List<Widget> _tileRows(BuildContext context) {
    final l = context.l10n;
    final tiles = buildVitrineTiles(
      items: items,
      suggestions: suggestions,
      current: l,
      matchLocales: vitrineMatchLocales(),
    );
    final cells = <Widget>[
      for (final tile in tiles)
        PriceItemTile(
          key: ValueKey(
            'price-tile-${tile.item?.id ?? tile.kind?.name ?? tile.label}',
          ),
          tile: tile,
          onTap: () => PriceItemSheet.show(context, tile: tile),
        ),
      PriceOtherTile(
        key: const Key('price-tile-other'),
        onTap: () => PriceOtherSheet.show(context, tiles: tiles),
      ),
    ];
    return [
      for (var i = 0; i < cells.length; i += 2)
        _TileRow(
          left: cells[i],
          right: i + 1 < cells.length ? cells[i + 1] : null,
        ),
    ];
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final l = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            l.priceGridScreenTitle,
            style: DonyTypography.tabTitle.copyWith(
              fontSize: 30,
              letterSpacing: -0.9,
              height: 1.1,
              color: cs.onSurface,
            ),
          ),
        ),
        const SizedBox(height: DonySpacing.sm),
        Text(
          l.priceGridVitrineSubtitle,
          style: tt.bodyLarge?.copyWith(
            fontSize: 15,
            color: cs.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

/// Deux cartes côte à côte, à la hauteur de la plus haute. Une carte seule
/// garde sa demi-largeur.
class _TileRow extends StatelessWidget {
  const _TileRow({required this.left, this.right});

  final Widget left;
  final Widget? right;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: left),
          const SizedBox(width: DonySpacing.md),
          Expanded(child: right ?? const SizedBox.shrink()),
        ],
      ),
    );
  }
}

/// Carte vide pendant le chargement, à la silhouette d'une carte pas prise.
class _TileSkeleton extends StatelessWidget {
  const _TileSkeleton();

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return DonyShimmer(
      child: Container(
        key: const Key('price-tile-skeleton'),
        height: 168,
        padding: const EdgeInsets.all(DonySpacing.md + 2),
        decoration: BoxDecoration(
          color: cs.surface,
          borderRadius: BorderRadius.circular(DonyRadius.card),
          border: donyCardBorder(context),
          boxShadow: DonyShadow.sm,
        ),
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: DonySkeletonBox(
                width: 88,
                height: 70,
                radius: DonyRadius.md,
              ),
            ),
            SizedBox(height: DonySpacing.sm),
            DonySkeletonBox(width: 96, height: 14),
            Spacer(),
            DonySkeletonBox(width: 84, height: 30, radius: DonyRadius.full),
          ],
        ),
      ),
    );
  }
}

// ── Bas d'écran ──────────────────────────────────────────────────────────────

/// Compte des articles, frais de service, et « Terminé ». Chaque toucher
/// enregistre déjà : il n'y a rien à valider, seulement à revenir.
class _VitrineFooter extends StatefulWidget {
  const _VitrineFooter({required this.count});

  final int count;

  @override
  State<_VitrineFooter> createState() => _VitrineFooterState();
}

class _VitrineFooterState extends State<_VitrineFooter> {
  /// Vrai pendant l'attente du dernier enregistrement : le bouton tourne et
  /// un second toucher ne dépile pas un écran de plus. Notifier plutôt que
  /// `setState` (règle du projet).
  final _leaving = ValueNotifier<bool>(false);

  @override
  void dispose() {
    _leaving.dispose();
    super.dispose();
  }

  Future<void> _done() async {
    if (_leaving.value) return;
    _leaving.value = true;
    // La feuille d'un objet se ferme dès l'envoi : quitter avant la réponse
    // ferait relire à l'écran précédent une grille où l'article manque.
    final saved = await context.read<PriceGridBloc>().whenIdle();
    if (!mounted) return;
    // Enregistrement refusé : on reste sur la vitrine, où la carte a repris
    // son état et où le message s'affiche. Feuille ouverte pendant l'attente :
    // `pop` la fermerait à la place de l'écran. Dans les deux cas, le bouton
    // redevient actif.
    if (!saved || ModalRoute.of(context)?.isCurrent != true) {
      _leaving.value = false;
      return;
    }
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/home');
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final l = context.l10n;
    final minimum = commissionMinimumFor(ActiveCurrency.current?.code);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: cs.surface,
        border: Border(top: BorderSide(color: cs.outline)),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          DonySpacing.lg,
          DonySpacing.md,
          DonySpacing.lg,
          MediaQuery.paddingOf(context).bottom + DonySpacing.base,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l.priceGridVitrineCount(widget.count),
              key: const Key('price-grid-count'),
              textAlign: TextAlign.center,
              style: tt.bodyMedium?.copyWith(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: cs.onSurface,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: DonySpacing.xs),
            Text(
              minimum == null
                  ? l.priceGridCommissionNotice
                  : l.priceGridCommissionNoticeGrid,
              textAlign: TextAlign.center,
              style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
            ),
            const SizedBox(height: DonySpacing.md),
            ValueListenableBuilder<bool>(
              valueListenable: _leaving,
              builder: (context, leaving, _) => DonyButton(
                key: const Key('price-grid-done'),
                label: l.commonDone,
                flat: true,
                isLoading: leaving,
                onPressed: _done,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Erreur de chargement ─────────────────────────────────────────────────────

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final l = context.l10n;

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: DonySpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DonyIcon('circle-alert', size: 48, color: cs.error),
            const SizedBox(height: DonySpacing.base),
            Text(
              l.commonSomethingWentWrong,
              style: tt.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: DonySpacing.xs),
            Text(
              message,
              style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: DonySpacing.xl),
            DonyButton(
              label: l.commonRetry,
              onPressed: onRetry,
              variant: DonyButtonVariant.secondary,
            ),
          ],
        ),
      ),
    );
  }
}
