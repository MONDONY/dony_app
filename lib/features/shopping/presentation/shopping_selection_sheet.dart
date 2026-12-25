import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/shopping/bloc/shopping_selection_cubit.dart';
import 'package:dony/features/shopping/data/models/shopping_merchant.dart';
import 'package:dony/features/shopping/domain/shopping_selection.dart';
import 'package:dony/features/shopping/presentation/shopping_item_details_sheet.dart';
import 'package:dony/features/shopping/presentation/shopping_item_row.dart';
import 'package:dony/features/shopping/presentation/shopping_parcel_labels.dart'
    show shoppingReserveLabel;
import 'package:dony/features/shopping/presentation/shopping_routes.dart';
import 'package:dony/features/shopping/presentation/shopping_sender_footer.dart'
    show shoppingButtonMerchant;
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// Feuille « Ma liste », ouverte par la ligne du même nom sous le site d'un
/// marchand ou par une liste de la vitrine (« En cours »), qui y ajoute
/// « Reprendre chez » : les articles de la sélection Yadony, boutique par
/// boutique.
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
/// boutique affichée (`ShoppingSelectionCubit.findTraveler`) puis ouvre
/// « Choisir un voyageur » (`kShoppingTripsRoute`, poussée par-dessus
/// le site : le retour y ramène). Actif si la boutique affichée a des
/// articles, ou si c'est celle du site ouvert ([ShoppingSelectionSite] : la
/// capture du panier reste la preuve de secours) ; grisé sinon.
///
/// Sous la liste, « Continuer vos achats » : une puce (icône magasin et nom)
/// par boutique de la vitrine (`merchants`, triées par `order`, celle du
/// site ouvert exclue ; rien sans boutique). Un tap mesure le geste
/// (`ShoppingSelectionCubit.merchantSwitched`), ferme la feuille puis
/// REMPLACE l'écran du site (`GoRouter.pushReplacement`, pas `push` : la
/// pile ne s'allonge pas, le retour ramène d'où le premier site est parti).
/// Ouverte depuis la vitrine (sans `site`), elle pousse le site par-dessus :
/// le remplacement ferait disparaître la vitrine. La sélection, globale,
/// reste.
///
/// Masquée du replay. Ouverture mesurée (`shopping_selection_opened`).
abstract final class ShoppingSelectionSheet {
  /// Nom de la feuille dans les mesures d'écran (`/sheet/...`).
  static const analyticsName = 'shopping/selection';

  /// [site] : boutique du site d'où la feuille est ouverte, nulle depuis
  /// la vitrine. [merchants] : boutiques de la vitrine proposées dans
  /// « Continuer vos achats » (vide : pas de rangée). [onResume] : ajoute
  /// « Reprendre chez » la boutique affichée ; reçoit ses articles quand la
  /// feuille se referme.
  static Future<void> show(
    BuildContext context, {
    required String initialMerchantKey,
    ShoppingSelectionSite? site,
    List<ShoppingMerchant> merchants = const [],
    ValueChanged<List<ShoppingSelectionItem>>? onResume,
  }) {
    // Lu avant la feuille : elle vit sur le navigateur racine.
    final router = GoRouter.maybeOf(context);
    // Écrit par les gestes (puce touchée) ; disposé par le State du contenu,
    // jamais en `whenComplete` : la feuille reste affichée pendant son
    // animation de sortie.
    final chosen = ValueNotifier<String>(initialMerchantKey);
    var going = false;
    final others = _switchTargets(merchants, site);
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
                final items = [
                  for (final i in state.items)
                    if (i.merchantKey == key) i,
                ];
                final ofSite = site != null && site.merchantKey == key;
                final find = DonyButton(
                  key: const Key('shopping-selection-find-traveler'),
                  label: shoppingReserveLabel(context.l10n),
                  iconAsset: 'plane',
                  onPressed: items.isNotEmpty || ofSite
                      ? () {
                          if (going) return;
                          going = true;
                          final draft = context
                              .read<ShoppingSelectionCubit>()
                              .findTraveler(
                                key,
                                siteMerchantCode: ofSite
                                    ? site.merchantCode
                                    : null,
                                siteMerchantName: ofSite
                                    ? site.merchantName
                                    : null,
                              );
                          Navigator.of(context).pop();
                          if (router != null) {
                            unawaited(
                              router.push(
                                kShoppingTripsRoute,
                                extra: ShoppingTripsArgs.forNewOrder(draft),
                              ),
                            );
                          }
                        }
                      : null,
                );
                if (onResume == null || items.isEmpty) return find;
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  spacing: DonySpacing.sm,
                  children: [
                    find,
                    DonyButton(
                      key: const Key('shopping-selection-resume'),
                      label: context.l10n.shoppingOngoingResume(
                        shoppingButtonMerchant(items.first.merchantName),
                      ),
                      iconAsset: 'store',
                      variant: DonyButtonVariant.secondary,
                      onPressed: () {
                        if (going) return;
                        going = true;
                        Navigator.of(context).pop();
                        onResume(items);
                      },
                    ),
                  ],
                );
              },
            ),
      ),
      child: _SelectionContent(
        chosen: chosen,
        switchTargets: others,
        onSwitch: (sheetContext, merchant) {
          if (going) return;
          going = true;
          sheetContext.read<ShoppingSelectionCubit>().merchantSwitched(
            merchant.code,
          );
          Navigator.of(sheetContext).pop();
          if (router != null) {
            final args = ShoppingSiteArgs(
              merchantCode: merchant.code,
              startUrl: merchant.startUrl,
            );
            unawaited(
              site == null
                  ? router.push(kShoppingSiteRoute, extra: args)
                  : router.pushReplacement(kShoppingSiteRoute, extra: args),
            );
          }
        },
      ),
    );
  }

  /// Même liste, ouverte par « Modifier » de « Réserver » : la seule boutique
  /// [merchantKey], sans puce ni « Continuer vos achats », et un bouton qui
  /// referme la feuille. L'écran dessous relit ensuite la liste.
  static Future<void> edit(
    BuildContext context, {
    required String merchantKey,
  }) => DonyBottomSheet.show<void>(
    context,
    maskReplay: true,
    analyticsName: analyticsName,
    title: context.l10n.shoppingSelectionTitle,
    wrapper: (child) => BlocProvider<ShoppingSelectionCubit>(
      create: (_) => getIt<ShoppingSelectionCubit>()..selectionOpened(),
      child: child,
    ),
    stickyBottom: Builder(
      builder: (context) => DonyButton(
        key: const Key('shopping-selection-done'),
        label: context.l10n.shoppingSelectionDone,
        onPressed: () => Navigator.of(context).pop(),
      ),
    ),
    child: _SelectionContent(
      chosen: ValueNotifier<String>(merchantKey),
      only: true,
      switchTargets: const [],
      onSwitch: (_, _) {},
    ),
  );

  /// Boutiques proposées : celles de la vitrine, triées par `order`, sans
  /// celle du site ouvert.
  static List<ShoppingMerchant> _switchTargets(
    List<ShoppingMerchant> merchants,
    ShoppingSelectionSite? site,
  ) {
    final open = site?.merchantCode;
    return [
      for (final m in merchants)
        if (m.code != open) m,
    ]..sort((a, b) => a.order.compareTo(b.order));
  }
}

/// Boutique du site d'où « Ma liste » est ouverte : sa clé dans la
/// sélection (code de la vitrine, sinon hôte affiché), son code (nul pour un
/// autre site) et son nom de vitrine (nul pour un autre site).
typedef ShoppingSelectionSite = ({
  String merchantKey,
  String? merchantCode,
  String? merchantName,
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
  const _SelectionContent({
    required this.chosen,
    required this.switchTargets,
    required this.onSwitch,
    this.only = false,
  });

  final ValueNotifier<String> chosen;

  /// Montre la seule boutique [chosen], sans puce pour en changer.
  final bool only;

  /// Boutiques de « Continuer vos achats », déjà triées et filtrées.
  final List<ShoppingMerchant> switchTargets;

  /// Boutique touchée ; reçoit le contexte de la feuille.
  final void Function(BuildContext context, ShoppingMerchant merchant) onSwitch;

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
        builder: (context, chosenKey, _) {
          final items = widget.only
              ? [
                  for (final i in state.items)
                    if (i.merchantKey == chosenKey) i,
                ]
              : state.items;
          return _content(
            context,
            items,
            shoppingSelectionShownMerchant(items, chosenKey),
          );
        },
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
            _switchRow(context),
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
        _switchRow(context),
      ],
    );
  }

  Widget _switchRow(BuildContext context) {
    if (widget.switchTargets.isEmpty) return const SizedBox.shrink();
    return _SwitchRow(
      merchants: widget.switchTargets,
      onTap: (merchant) => widget.onSwitch(context, merchant),
    );
  }
}

/// « Continuer vos achats » : les boutiques de la vitrine en puces
/// (icône magasin et nom, une ligne), à faire défiler à l'horizontale.
class _SwitchRow extends StatelessWidget {
  const _SwitchRow({required this.merchants, required this.onTap});

  final List<ShoppingMerchant> merchants;
  final ValueChanged<ShoppingMerchant> onTap;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Column(
      key: const Key('shopping-selection-switch-row'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: DonySpacing.lg),
        Text(
          l.shoppingSelectionSwitchTitle,
          style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: DonySpacing.xs),
        Text(
          l.shoppingSelectionSwitchHint,
          style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
        ),
        const SizedBox(height: DonySpacing.sm),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final m in merchants)
                Padding(
                  padding: const EdgeInsetsDirectional.only(
                    end: DonySpacing.sm,
                  ),
                  child: DonyChip(
                    key: Key('shopping-selection-switch-${m.code}'),
                    label: m.name,
                    selected: false,
                    singleLine: true,
                    leading: (color) =>
                        DonyIcon('store', size: 16, color: color),
                    onTap: () => onTap(m),
                  ),
                ),
            ],
          ),
        ),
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
