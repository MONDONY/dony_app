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

/// Barre « Ajouter à ma sélection » du site d'un marchand, tout en bas sous
/// la page, 52 dp (bouton compact de 44) : le bouton lit la fiche produit
/// affichée ([reader], au tap seulement) et l'ajoute à la sélection
/// Yadony ; le bouton « Ma sélection », à droite (sac et nombre
/// d'articles, lu « Ma sélection, N articles »), ouvre la sélection
/// ([onOpenSelection], inerte tant qu'il est nul), où se trouve « Trouver un
/// voyageur ».
///
/// L'ajout réussit toujours sur une page d'article (lot 2c) : la feuille de
/// précisions (`ShoppingItemDetailsSheet`) s'ouvre aussitôt, titrée
/// « Ajouté à votre sélection » (la confirmation de l'ajout, aucun message
/// en bas). Les refus (page qui n'est pas un article, page changée, adresse
/// illisible, sélection pleine) et une fusion de lignes se disent par un
/// message.
///
/// Page affichée déjà dans la sélection (`ShoppingSiteCubit.shownPage`,
/// relue à chaque `ShoppingSiteState.pageSerial`, passée par
/// `ShoppingSelectionStore.linesForPage`) : « Déjà ajouté » (coche), qui
/// ouvre « Dans votre sélection » (`ShoppingPageLinesSheet` : ses lignes,
/// « Retirer », « Ajouter une autre taille »), puis « Retirer » (la ligne,
/// ou la feuille s'il y en a plusieurs) et le sac. Un second appui sur une
/// page déjà dans la sélection n'ajoute donc jamais de ligne.
///
/// Hors d'une page lisible (`ShoppingSiteState.productPage` faux : panier,
/// caisse, paiement, connexion, compte, résultats de recherche, liste ou
/// catégorie), le bouton est à 50 % d'opacité,
/// sans indice dessous ; son appui relit quand même la page (l'état de
/// l'écran peut avoir un temps de retard sur la WebView) et dit pourquoi
/// elle ne s'ajoute pas.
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

  /// Ouvre « Ma sélection » (`ShoppingSelectionSheet`) ; nul : le sac ne
  /// fait rien.
  final VoidCallback? onOpenSelection;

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

  /// « Dans votre sélection » pour la page [page] ; « Ajouter une autre
  /// taille » ajoute une nouvelle ligne une fois la feuille fermée.
  Future<void> _openLines(BuildContext context, Uri page) =>
      ShoppingPageLinesSheet.show(
        context,
        page: page,
        onAddAnother: () => unawaited(_add(context, asNewLine: true)),
      );

  /// « Retirer » de la barre : la seule ligne de la page, ou le choix dans
  /// « Dans votre sélection » s'il y en a plusieurs.
  void _remove(
    BuildContext context,
    Uri page,
    List<ShoppingSelectionItem> lines,
  ) {
    if (lines.length == 1) {
      unawaited(
        context.read<ShoppingSelectionCubit>().remove(lines.single.localId),
      );
      return;
    }
    unawaited(_openLines(context, page));
  }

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

  /// Hauteur de la barre : 4 + bouton de 44 + 4.
  static const double height = 52;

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
            child: ConstrainedBox(
              // 52 dp ; plus haute seulement si le texte est agrandi.
              constraints: const BoxConstraints(minHeight: height),
              child: Padding(
                padding: EdgeInsetsDirectional.symmetric(
                  horizontal: hPad,
                  vertical: DonySpacing.xs,
                ),
                child: Row(
                  children: [
                    if (already) ...[
                      Expanded(
                        child: DonyButton(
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
                        ),
                      ),
                      const SizedBox(width: DonySpacing.xs),
                      DonyButton(
                        key: const Key('shopping-selection-remove'),
                        label: l.shoppingSelectionRemove,
                        variant: DonyButtonVariant.destructiveGhost,
                        fullWidth: false,
                        compact: true,
                        onPressed: () => _remove(context, shownPage, lines),
                      ),
                    ] else
                      Expanded(
                        // À moitié transparent hors fiche, mais toujours
                        // actif : l'appui relit la page et dit pourquoi elle
                        // ne s'ajoute pas.
                        child: Opacity(
                          opacity: productPage ? 1 : 0.5,
                          child: DonyButton(
                            key: const Key('shopping-selection-add'),
                            label: l.shoppingSelectionAdd,
                            iconAsset: 'plus',
                            // Sous la page : sans halo qui déborderait sur
                            // le site.
                            flat: true,
                            compact: true,
                            isLoading: state.busy,
                            onPressed: () => unawaited(_add(context)),
                          ),
                        ),
                      ),
                    const SizedBox(width: DonySpacing.sm),
                    _SelectionButton(
                      count: state.items.length,
                      onPressed: onOpenSelection,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Bouton « Ma sélection » : sac et nombre d'articles (chiffres tabulaires),
/// lu « Ma sélection, N articles ». Bouton contour de 44 × 64 au moins, pas
/// un `IconButton` : le nombre se lit à côté du sac.
class _SelectionButton extends StatelessWidget {
  const _SelectionButton({required this.count, required this.onPressed});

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
      child: Tooltip(
        message: label,
        excludeFromSemantics: true,
        child: OutlinedButton(
          onPressed: onPressed,
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(64, kDonyMinTapTarget),
            padding: const EdgeInsets.symmetric(horizontal: DonySpacing.md),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              DonyIcon(
                'shopping-bag',
                size: 20,
                color: onPressed == null ? cs.onSurfaceVariant : cs.primary,
              ),
              const SizedBox(width: DonySpacing.xs),
              Text(
                '$count',
                maxLines: 1,
                softWrap: false,
                style: tt.labelLarge?.copyWith(
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
