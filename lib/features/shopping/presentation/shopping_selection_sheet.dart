import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/home/domain/home_search_filters.dart';
import 'package:dony/features/matching/data/models/transport_mode.dart';
import 'package:dony/features/shopping/bloc/shopping_selection_cubit.dart';
import 'package:dony/features/shopping/domain/shopping_selection.dart';
import 'package:dony/features/shopping/presentation/shopping_item_details_sheet.dart';
import 'package:dony/features/shopping/presentation/shopping_item_row.dart';
import 'package:dony/features/shopping/presentation/shopping_routes.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// Feuille « Ma sélection », ouverte par le sac de la barre du site d'un
/// marchand : les articles de la sélection Yadony, boutique par boutique.
///
/// Une puce par boutique s'il y en a plusieurs (une demande porte une seule
/// boutique), la boutique du site choisie d'abord ; une ligne par article
/// de la boutique choisie (vignette de l'image gardée sur le téléphone, nom
/// sur deux lignes, quantité et précisions, prix dans la devise du lecteur
/// ou « Prix non lu », « Retirer » ; un tap sur la ligne ouvre la feuille de
/// précisions `ShoppingItemDetailsSheet`) ; un texte quand
/// la sélection est vide ; sous la liste, « Vous ne payez rien tant qu'un
/// voyageur n'a pas accepté. ». Pied collant : « Trouver un voyageur », seul
/// endroit où il vit, qui garde l'achat en brouillon avec les articles de la
/// boutique affichée (`ShoppingSelectionCubit.findTraveler`) puis ouvre la
/// recherche des trajets en avion. Actif si la boutique affichée a des
/// articles, ou si c'est celle du site ouvert ([ShoppingSelectionSite] : la
/// capture du panier reste la preuve de secours) ; grisé sinon.
///
/// Masquée du replay. Ouverture mesurée (`shopping_selection_opened`).
abstract final class ShoppingSelectionSheet {
  /// Nom de la feuille dans les mesures d'écran (`/sheet/...`).
  static const analyticsName = 'shopping/selection';

  /// [site] : boutique du site d'où la feuille est ouverte, nulle
  /// ailleurs.
  static Future<void> show(
    BuildContext context, {
    required String initialMerchantKey,
    ShoppingSelectionSite? site,
  }) {
    // Lu avant la feuille : elle vit sur le navigateur racine.
    final router = GoRouter.maybeOf(context);
    // Écrit par les gestes (puce touchée) ; disposé par le State du contenu,
    // jamais en `whenComplete` : la feuille reste affichée pendant son
    // animation de sortie.
    final chosen = ValueNotifier<String>(initialMerchantKey);
    var going = false;
    return DonyBottomSheet.show<void>(
      context,
      maskReplay: true,
      analyticsName: analyticsName,
      title: context.l10n.shoppingSelectionTitle,
      wrapper: (child) => BlocProvider<ShoppingSelectionCubit>(
        create: (_) => getIt<ShoppingSelectionCubit>()..selectionOpened(),
        child: child,
      ),
      stickyBottom: ValueListenableBuilder<String>(
        valueListenable: chosen,
        builder: (context, chosenKey, _) =>
            BlocBuilder<ShoppingSelectionCubit, ShoppingSelectionState>(
              builder: (context, state) {
                final key = shoppingSelectionShownMerchant(
                  state.items,
                  chosenKey,
                );
                final hasItems = state.items.any((i) => i.merchantKey == key);
                final ofSite = site != null && site.merchantKey == key;
                return DonyButton(
                  key: const Key('shopping-selection-find-traveler'),
                  label: context.l10n.shoppingFindTraveler,
                  iconAsset: 'plane',
                  onPressed: hasItems || ofSite
                      ? () {
                          if (going) return;
                          going = true;
                          context.read<ShoppingSelectionCubit>().findTraveler(
                            key,
                            siteMerchantCode: ofSite ? site.merchantCode : null,
                            siteMerchantName: ofSite ? site.merchantName : null,
                          );
                          Navigator.of(context).pop();
                          router?.go(
                            kShoppingFindTravelerRoute,
                            extra: const HomeSearchFilters(
                              transportMode: TransportMode.plane,
                            ),
                          );
                        }
                      : null,
                );
              },
            ),
      ),
      child: _SelectionContent(chosen: chosen),
    );
  }
}

/// Boutique du site d'où « Ma sélection » est ouverte : sa clé dans la
/// sélection (code de la vitrine, sinon hôte affiché), son code (nul pour un
/// autre site) et son nom (ou hôte).
typedef ShoppingSelectionSite = ({
  String merchantKey,
  String? merchantCode,
  String merchantName,
});

/// Boutique affichée : celle choisie si elle a des articles, sinon la
/// première de la sélection (ouverte depuis une boutique sans article, ou
/// dernier article de la boutique retiré), sinon celle choisie.
@visibleForTesting
String shoppingSelectionShownMerchant(
  List<ShoppingSelectionItem> items,
  String chosen,
) {
  if (items.isEmpty || items.any((i) => i.merchantKey == chosen)) {
    return chosen;
  }
  return items.first.merchantKey;
}

class _SelectionContent extends StatefulWidget {
  const _SelectionContent({required this.chosen});

  final ValueNotifier<String> chosen;

  @override
  State<_SelectionContent> createState() => _SelectionContentState();
}

class _SelectionContentState extends State<_SelectionContent> {
  @override
  void dispose() {
    widget.chosen.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ShoppingSelectionCubit, ShoppingSelectionState>(
      builder: (context, state) => ValueListenableBuilder<String>(
        valueListenable: widget.chosen,
        builder: (context, chosenKey, _) => _content(
          context,
          state.items,
          shoppingSelectionShownMerchant(state.items, chosenKey),
        ),
      ),
    );
  }

  Widget _content(
    BuildContext context,
    List<ShoppingSelectionItem> items,
    String shown,
  ) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    if (items.isEmpty) {
      return Padding(
        key: const Key('shopping-selection-empty'),
        padding: const EdgeInsets.symmetric(vertical: DonySpacing.xl),
        child: Column(
          children: [
            ExcludeSemantics(
              child: DonyIcon(
                'shopping-bag',
                size: 40,
                color: cs.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: DonySpacing.md),
            Text(
              l.shoppingSelectionEmpty,
              textAlign: TextAlign.center,
              style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
            ),
            const SizedBox(height: DonySpacing.base),
            const _NothingToPayNote(),
          ],
        ),
      );
    }
    final merchants = <String, String>{
      for (final i in items) i.merchantKey: i.merchantName,
    };
    final shownItems = [
      for (final i in items)
        if (i.merchantKey == shown) i,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (merchants.length > 1) ...[
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final MapEntry(:key, :value) in merchants.entries)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(
                      end: DonySpacing.sm,
                    ),
                    child: DonyChip(
                      key: Key('shopping-selection-merchant-$key'),
                      label: value,
                      selected: key == shown,
                      singleLine: true,
                      onTap: () => widget.chosen.value = key,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: DonySpacing.base),
        ],
        Text(
          l.shoppingSelectionItems(shownItems.length),
          style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
        ),
        const SizedBox(height: DonySpacing.sm),
        for (final item in shownItems) ...[
          ShoppingItemRow(
            item: item,
            keyPrefix: 'shopping-selection',
            onEdit: () => unawaited(
              ShoppingItemDetailsSheet.show(context, localId: item.localId),
            ),
            onRemove: () => unawaited(
              context.read<ShoppingSelectionCubit>().remove(item.localId),
            ),
          ),
          if (item != shownItems.last) const Divider(height: DonySpacing.base),
        ],
        const SizedBox(height: DonySpacing.base),
        const _NothingToPayNote(),
      ],
    );
  }
}

/// « Vous ne payez rien tant qu'un voyageur n'a pas accepté. », sous la
/// liste, au-dessus de « Trouver un voyageur ».
class _NothingToPayNote extends StatelessWidget {
  const _NothingToPayNote();

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Text(
      context.l10n.shoppingSiteCardFindNote,
      key: const Key('shopping-selection-note'),
      textAlign: TextAlign.center,
      style: Theme.of(
        context,
      ).textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant, height: 1.35),
    );
  }
}
