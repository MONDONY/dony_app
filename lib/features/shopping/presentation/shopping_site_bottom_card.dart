import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/shopping/bloc/shopping_site_card_cubit.dart';
import 'package:dony/features/shopping/presentation/shopping_delivery_card.dart';
import 'package:dony/features/shopping/presentation/shopping_order_sheet.dart';
import 'package:dony/features/shopping/presentation/shopping_parcel_labels.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Carte du bas du site marchand, sous la page (jamais par-dessus, jamais
/// modale), quand un colis attend sa commande :
///
/// 1. aucun colis n'attend de commande : rien (la page garde la place ;
///    « Trouver un voyageur » est dans « Ma sélection ») ;
/// 2. un colis attend sa commande : « Livrer chez [prénom] », l'adresse à
///    recopier chez le marchand (`ShoppingDeliveryCard`) et « J'ai passé
///    commande » ;
/// 3. plusieurs colis : le choix du colis (boutique, voyageur, date de
///    départ), puis son adresse et « J'ai passé commande ».
///
/// Aux états 2 et 3, repliée par défaut sur une ligne de 48 dp (titre et
/// chevron) : un tap sur la ligne la déplie. Pendant la lecture du colis de
/// « Commander chez », une attente.
///
/// Toute la carte est masquée du replay. L'adresse ne vient que de la fiche
/// relue du colis choisi (`ShoppingSiteCardCubit`). Doit vivre sous un
/// `ShoppingSiteCardCubit`. Clavier ouvert, l'écran la remplace par la barre
/// de copie (`ShoppingCopyBar`) quand un colis est affiché avec son adresse,
/// par rien sinon.
class ShoppingSiteBottomCard extends StatelessWidget {
  const ShoppingSiteBottomCard({super.key});

  /// Part de la hauteur de l'écran que peut prendre le contenu qui défile
  /// (adresse, choix du colis) : la page reste visible au-dessus.
  static const double _bodyMaxShare = 0.35;

  /// « J'ai passé commande » : la feuille de commande s'ouvre une seule
  /// fois ; la fiche qu'elle rend met la carte à jour.
  static Future<void> _order(BuildContext context) async {
    // Lu avant la feuille : la carte peut être retirée pendant qu'elle est
    // ouverte (clavier de la feuille), le cubit de l'écran reste.
    final cubit = context.read<ShoppingSiteCardCubit>();
    final bid = cubit.beginOrder();
    if (bid == null) return;
    BidModel? updated;
    try {
      updated = await ShoppingOrderSheet.show(context, bid: bid);
    } finally {
      unawaited(cubit.orderFinished(updated));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final state = context.watch<ShoppingSiteCardCubit>().state;
    final waiting =
        state.view == ShoppingSiteCardView.loading && state.expectParcel;
    // État 1, ou lecture sans colis attendu : rien sous la page.
    if (!waiting &&
        (state.view == ShoppingSiteCardView.none ||
            state.view == ShoppingSiteCardView.loading)) {
      return const SizedBox.shrink();
    }
    final selected = state.selected;
    final maxBody = MediaQuery.sizeOf(context).height * _bodyMaxShare;
    final hPad = DonyLayout.hPadding(context);
    final collapsed = !waiting && state.collapsed;

    final Widget content;
    if (waiting) {
      content = const _Waiting();
    } else {
      // Repliée avec un colis choisi (état 3 compris) : la ligne dit chez
      // qui livrer.
      final title = switch (state.view) {
        ShoppingSiteCardView.single when selected != null =>
          l.shoppingDeliverTo(shoppingTravelerMid(l, selected)),
        ShoppingSiteCardView.many when selected != null && state.collapsed =>
          l.shoppingDeliverTo(shoppingTravelerMid(l, selected)),
        _ => l.shoppingSiteCardChooseTitle,
      };
      final canOrder = selected != null && !state.readingSelection;
      content = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Header(
            title: title,
            collapsed: state.collapsed,
            onToggle: context.read<ShoppingSiteCardCubit>().toggleCollapsed,
          ),
          if (!state.collapsed) ...[
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: maxBody),
              child: SingleChildScrollView(child: _ParcelBody(state: state)),
            ),
            if (canOrder) ...[
              const SizedBox(height: DonySpacing.sm),
              DonyButton(
                key: const Key('shopping-site-card-ordered'),
                label: l.shoppingOrderPlaced,
                iconAsset: 'clipboard-check',
                // Sous la page : sans halo qui déborderait sur le site.
                flat: true,
                onPressed: state.ordering
                    ? null
                    : () => unawaited(_order(context)),
              ),
            ],
          ],
        ],
      );
    }

    return DonyReplayMask(
      child: DecoratedBox(
        key: const Key('shopping-site-card'),
        decoration: BoxDecoration(
          color: cs.surface,
          border: Border(top: BorderSide(color: cs.outlineVariant)),
        ),
        child: Padding(
          // Repliée : la ligne seule, 48 dp sous la bordure.
          padding: EdgeInsetsDirectional.fromSTEB(
            hPad,
            collapsed ? 0 : DonySpacing.xs,
            // Le chevron garde sa place, repliée ou dépliée.
            hPad - DonySpacing.xs,
            collapsed ? 0 : DonySpacing.sm,
          ),
          // Hauteur animée d'un état à l'autre et au repli : la page suit
          // sans sauter.
          child: AnimatedSize(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOut,
            alignment: Alignment.bottomCenter,
            child: content,
          ),
        ),
      ),
    );
  }
}

/// Titre de la carte et bouton qui la réduit ou la déplie (toute la ligne
/// est touchable).
class _Header extends StatelessWidget {
  const _Header({
    required this.title,
    required this.collapsed,
    required this.onToggle,
  });

  final String title;
  final bool collapsed;
  final VoidCallback onToggle;

  /// Hauteur de la ligne repliée.
  static const double _height = 48;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final label = collapsed
        ? l.shoppingSiteCardExpand
        : l.shoppingSiteCardCollapse;
    return InkWell(
      key: const Key('shopping-site-card-header'),
      onTap: onToggle,
      borderRadius: BorderRadius.circular(DonyRadius.sm),
      excludeFromSemantics: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: _height),
        child: Row(
          children: [
            Expanded(
              child: Text(
                title,
                // Repliée : une seule ligne.
                maxLines: collapsed ? 1 : 2,
                overflow: TextOverflow.ellipsis,
                style: tt.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: cs.onSurface,
                ),
              ),
            ),
            IconButton(
              key: const Key('shopping-site-card-toggle'),
              tooltip: label,
              onPressed: onToggle,
              icon: AnimatedRotation(
                // Repliée : chevron vers le haut (la carte s'ouvre vers le
                // haut) ; dépliée : vers le bas.
                turns: collapsed ? 0.5 : 0,
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOut,
                child: DonyIcon('chevron-down', size: 20, color: cs.primary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Contenu des états 2 et 3 (sous le titre, dans la zone qui défile).
class _ParcelBody extends StatelessWidget {
  const _ParcelBody({required this.state});

  final ShoppingSiteCardState state;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cubit = context.read<ShoppingSiteCardCubit>();
    final selected = state.selected;
    if (state.view == ShoppingSiteCardView.single && selected != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Note(text: _parcelLine(l, selected), align: TextAlign.start),
          const SizedBox(height: DonySpacing.sm),
          ShoppingDeliveryCard(
            bid: selected,
            travelerFirstName: shoppingTravelerMid(l, selected),
            showTitle: false,
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final parcel in state.parcels)
          _ParcelOption(
            bid: parcel,
            selected: parcel.id == state.selectedId,
            onTap: state.ordering
                ? null
                : () => unawaited(cubit.select(parcel.id)),
          ),
        if (state.readingSelection)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: DonySpacing.base),
            child: Center(
              child: SizedBox.square(
                dimension: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          )
        else if (selected != null) ...[
          const SizedBox(height: DonySpacing.sm),
          ShoppingDeliveryCard(
            bid: selected,
            travelerFirstName: shoppingTravelerMid(l, selected),
          ),
        ],
      ],
    );
  }

  /// « Zara, départ le jeu. 10 janv. », ou la boutique seule sans date.
  static String _parcelLine(AppLocalizations l, BidModel bid) {
    final merchant = _merchantLabel(l, bid);
    final date = bid.departureDate;
    if (date == null) return merchant;
    return l.shoppingSiteCardParcelLine(merchant, shoppingDayLabel(l, date));
  }
}

/// Boutique d'un colis, « Achat en ligne » sans nom.
String _merchantLabel(AppLocalizations l, BidModel bid) {
  final name = bid.shopping?.merchantName.trim() ?? '';
  return name.isEmpty ? l.shoppingRequestTitleBare : name;
}

/// Un colis à choisir (état 3) : boutique, voyageur et date de départ.
class _ParcelOption extends StatelessWidget {
  const _ParcelOption({
    required this.bid,
    required this.selected,
    required this.onTap,
  });

  final BidModel bid;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final traveler = shoppingTravelerMid(l, bid);
    final date = bid.departureDate;
    final detail = date == null
        ? l.shoppingSiteCardOptionTraveler(traveler)
        : l.shoppingSiteCardOptionDetail(traveler, shoppingDayLabel(l, date));
    return Semantics(
      key: Key('shopping-site-card-parcel-${bid.id}'),
      container: true,
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(DonyRadius.sm),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: kDonyMinTapTarget),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: DonySpacing.sm),
            child: Row(
              children: [
                DonyIcon(
                  selected ? 'circle-dot' : 'circle',
                  size: 20,
                  color: selected ? cs.primary : cs.onSurfaceVariant,
                ),
                const SizedBox(width: DonySpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _merchantLabel(l, bid),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: tt.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: cs.onSurface,
                        ),
                      ),
                      Text(
                        detail,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: tt.bodySmall?.copyWith(
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ],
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

/// Attente de la fiche du colis pour lequel le site a été ouvert.
class _Waiting extends StatelessWidget {
  const _Waiting();

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: kDonyMinTapTarget),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox.square(
            dimension: 16,
            child: CircularProgressIndicator(strokeWidth: 2, color: cs.primary),
          ),
          const SizedBox(width: DonySpacing.sm),
          Flexible(
            child: Text(
              context.l10n.shoppingSiteCardLoading,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }
}

/// Petite ligne grise (rappel de l'état 1, colis de l'état 2).
class _Note extends StatelessWidget {
  const _Note({required this.text, this.align = TextAlign.center});

  final String text;
  final TextAlign align;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Text(
      text,
      textAlign: align,
      style: Theme.of(
        context,
      ).textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant, height: 1.35),
    );
  }
}
