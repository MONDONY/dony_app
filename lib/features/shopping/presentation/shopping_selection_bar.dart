import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/shopping/bloc/shopping_selection_cubit.dart';
import 'package:dony/features/shopping/bloc/shopping_site_cubit.dart';
import 'package:dony/features/shopping/domain/shopping_selection.dart';
import 'package:dony/features/shopping/presentation/shopping_item_details_sheet.dart';
import 'package:dony/features/shopping/presentation/shopping_page_lines_sheet.dart';
import 'package:dony/features/shopping/presentation/shopping_product_reader.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Barre du bas du site d'un marchand, sous la page : la ligne « Ma liste :
/// N articles », qui ouvre la liste ([onOpenSelection], inerte tant qu'il
/// est nul), puis deux boutons de même largeur, « Ajouter » et « Réserver ».
///
/// « Ajouter » lit la fiche produit affichée ([reader], au tap seulement) et
/// l'ajoute à la liste. L'ajout réussit toujours sur une page d'article (lot
/// 2c) : la feuille de précisions (`ShoppingItemDetailsSheet`) s'ouvre
/// aussitôt, titrée « Ajouté à votre liste » (la confirmation de l'ajout,
/// aucun message en bas). Les refus (page qui n'est pas un article, page
/// changée, adresse illisible, liste pleine) et une fusion de lignes se
/// disent par un message.
///
/// « Réserver » ([onReserve]) cherche un voyageur pour les articles de cette
/// boutique : toujours visible, grisé seulement tant que toute la liste est
/// vide. Si seule une autre boutique a des articles, il ouvre « Ma liste » :
/// grisé à côté de « Ma liste : 1 article », il ne disait pas pourquoi. Le
/// chercher derrière une icône de sac était le premier point de blocage.
///
/// Page affichée déjà dans la liste (`ShoppingSiteCubit.shownPage`, relue à
/// chaque `ShoppingSiteState.pageSerial`, passée par
/// `ShoppingSelectionStore.linesForPage`) : « Ajouté » (coche) remplace
/// « Ajouter » et ouvre « Dans votre liste » (`ShoppingPageLinesSheet` : ses
/// lignes, « Retirer », « Ajouter une autre taille »). Un second appui sur
/// une page déjà dans la liste n'ajoute donc jamais de ligne.
///
/// Hors d'une page lisible (`ShoppingSiteState.productPage` faux : panier,
/// caisse, paiement, connexion, compte, résultats de recherche, liste ou
/// catégorie), « Ajouter » est à 50 % d'opacité, sans indice dessous ; son
/// appui relit quand même la page (l'état de l'écran peut avoir un temps de
/// retard sur la WebView) et dit pourquoi elle ne s'ajoute pas.
///
/// Effacée clavier ouvert : la page garde toute la place. Masquée du replay.
/// Doit vivre sous un `ShoppingSiteCubit` et un `ShoppingSelectionCubit`.
class ShoppingSelectionBar extends StatelessWidget {
  const ShoppingSelectionBar({
    super.key,
    required this.reader,
    required this.merchantKey,
    this.merchantCode,
    required this.merchantName,
    this.siteHost,
    this.onOpenSelection,
    this.onReserve,
    this.pickPhoto,
  });

  /// Lecteur de la fiche produit affichée.
  final ShoppingProductReader reader;

  /// Boutique des articles ajoutés : code de la vitrine, sinon hôte affiché.
  final String merchantKey;

  /// Code de la boutique de la vitrine, nul pour un autre site.
  final String? merchantCode;

  /// Nom de la boutique (vitrine) ou hôte d'un autre site.
  final String merchantName;

  /// Hôte du site ouvert : un article lu sur un autre site est rangé sous
  /// son propre hôte, jamais sous la boutique ouverte
  /// (`ShoppingSelectionCubit.addFromRead`).
  final String? siteHost;

  /// Ouvre « Ma liste » (`ShoppingSelectionSheet`) ; nul : la ligne ne fait
  /// rien.
  final VoidCallback? onOpenSelection;

  /// « Réserver » : cherche un voyageur pour les articles de cette
  /// boutique. Aucun article d'elle mais une autre boutique en a : ouvre
  /// « Ma liste » ([onOpenSelection]), où l'on choisit la boutique. Liste
  /// vide : bouton grisé.
  final VoidCallback? onReserve;

  /// Choix de la photo dans la feuille de précisions (tests) ; nul : la
  /// galerie.
  final Future<String?> Function()? pickPhoto;

  Future<void> _add(BuildContext context, {bool asNewLine = false}) async {
    if (!context.mounted) return;
    await context.read<ShoppingSelectionCubit>().addFromPage(
      reader,
      merchantKey: merchantKey,
      merchantCode: merchantCode,
      merchantName: merchantName,
      siteHost: siteHost,
      asNewLine: asNewLine,
    );
  }

  /// « Dans votre liste » pour la page [page] ; « Ajouter une autre
  /// taille » ajoute une nouvelle ligne une fois la feuille fermée.
  Future<void> _openLines(BuildContext context, Uri page) =>
      ShoppingPageLinesSheet.show(
        context,
        page: page,
        onAddAnother: () => unawaited(_add(context, asNewLine: true)),
      );

  void _onNotice(BuildContext context, ShoppingSelectionState state) {
    final l = context.l10n;
    final notice = state.notice!;
    final (message, type) = switch (notice) {
      ShoppingSelectionNotice.added ||
      ShoppingSelectionNotice.replaced => (null, DonySnackbarType.info),
      // Jamais posé sur le cubit de la barre : la feuille de précisions a
      // le sien et annonce elle-même la fusion.
      ShoppingSelectionNotice.merged => (null, DonySnackbarType.info),
      ShoppingSelectionNotice.full => (
        l.shoppingSelectionFull,
        DonySnackbarType.warning,
      ),
      ShoppingSelectionNotice.notProductPage => (
        l.shoppingSelectionNotProductPage,
        DonySnackbarType.info,
      ),
      ShoppingSelectionNotice.listingPage => (
        l.shoppingSelectionListingPage,
        DonySnackbarType.info,
      ),
      ShoppingSelectionNotice.pageChanged => (
        l.shoppingSelectionPageChanged,
        DonySnackbarType.info,
      ),
      ShoppingSelectionNotice.readFailed => (
        l.shoppingSelectionReadFailed,
        DonySnackbarType.error,
      ),
    };
    if (message != null) {
      DonySnackbar.show(context, message: message, type: type);
      return;
    }
    // Ajouté ou mis à jour : le titre de la feuille de précisions sert de
    // confirmation.
    final localId = state.addedLocalId;
    if (localId == null) return;
    unawaited(
      ShoppingItemDetailsSheet.show(
        context,
        localId: localId,
        justAdded: notice == ShoppingSelectionNotice.added,
        pickPhoto: pickPhoto,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Clavier ouvert (champ du marchand) : la page garde toute la place.
    if (MediaQuery.viewInsetsOf(context).bottom > 0) {
      return const SizedBox.shrink();
    }
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final hPad = DonyLayout.hPadding(context);
    final productPage = context.select<ShoppingSiteCubit, bool>(
      (c) => c.state.productPage,
    );
    // Reconstruite à chaque page affichée : l'adresse elle-même reste
    // privée au cubit, jamais dans son état.
    context.select<ShoppingSiteCubit, int>((c) => c.state.pageSerial);
    final shownPage = context.read<ShoppingSiteCubit>().shownPage;
    return BlocConsumer<ShoppingSelectionCubit, ShoppingSelectionState>(
      listenWhen: (a, b) =>
          b.notice != null &&
          (a.notice != b.notice || a.addedLocalId != b.addedLocalId),
      listener: _onNotice,
      builder: (context, state) {
        final lines = ShoppingSelectionStore.linesForPage(shownPage);
        final already = shownPage != null && lines.isNotEmpty;
        return DonyReplayMask(
          child: DecoratedBox(
            key: const Key('shopping-selection-bar'),
            decoration: BoxDecoration(
              color: cs.surface,
              border: Border(top: BorderSide(color: cs.outlineVariant)),
            ),
            child: Padding(
              padding: EdgeInsetsDirectional.fromSTEB(
                hPad,
                DonySpacing.xs,
                hPad,
                DonySpacing.sm,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _ListLine(
                    count: state.items.length,
                    onPressed: onOpenSelection,
                  ),
                  const SizedBox(height: DonySpacing.xs),
                  Row(
                    spacing: DonySpacing.sm,
                    children: [
                      Expanded(
                        child: already
                            ? DonyButton(
                                key: const Key('shopping-selection-already'),
                                label: l.shoppingSelectionAlready,
                                iconAsset: 'check',
                                variant: DonyButtonVariant.secondary,
                                flat: true,
                                compact: true,
                                // « Ajouter une autre taille » lit la page.
                                isLoading: state.busy,
                                onPressed: () =>
                                    unawaited(_openLines(context, shownPage)),
                              )
                            // À moitié transparent hors fiche, mais toujours
                            // actif : l'appui relit la page et dit pourquoi
                            // elle ne s'ajoute pas.
                            : Opacity(
                                opacity: productPage ? 1 : 0.5,
                                child: DonyButton(
                                  key: const Key('shopping-selection-add'),
                                  label: l.shoppingSelectionAdd,
                                  iconAsset: 'plus',
                                  variant: DonyButtonVariant.secondary,
                                  // Sous la page : sans halo qui déborderait
                                  // sur le site.
                                  flat: true,
                                  compact: true,
                                  isLoading: state.busy,
                                  onPressed: () => unawaited(_add(context)),
                                ),
                              ),
                      ),
                      Expanded(
                        child: DonyButton(
                          key: const Key('shopping-selection-reserve'),
                          label: l.shoppingSelectionReserve,
                          iconAsset: 'plane',
                          flat: true,
                          compact: true,
                          onPressed: state.items.isEmpty
                              ? null
                              : state.items.any(
                                  (i) => i.merchantKey == merchantKey,
                                )
                              ? onReserve
                              : onOpenSelection,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// « Ma liste : N articles », toute la ligne ouvre la liste (44 dp).
class _ListLine extends StatelessWidget {
  const _ListLine({required this.count, required this.onPressed});

  final int count;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final label = context.l10n.shoppingSelectionOpen(count);
    return Semantics(
      key: const Key('shopping-selection-open'),
      container: true,
      button: true,
      enabled: onPressed != null,
      label: label,
      onTap: onPressed,
      excludeSemantics: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(DonyRadius.md),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: kDonyMinTapTarget),
            child: Row(
              children: [
                DonyIcon('list', size: 20, color: cs.primary),
                const SizedBox(width: DonySpacing.sm),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: tt.labelLarge?.copyWith(
                      color: cs.onSurface,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                DonyIcon('chevron-right', size: 18, color: cs.onSurfaceVariant),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
