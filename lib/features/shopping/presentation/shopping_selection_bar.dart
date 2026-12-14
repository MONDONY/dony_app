import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/shopping/bloc/shopping_selection_cubit.dart';
import 'package:dony/features/shopping/bloc/shopping_site_cubit.dart';
import 'package:dony/features/shopping/domain/shopping_product_snapshot.dart';
import 'package:dony/features/shopping/presentation/shopping_manual_item_sheet.dart';
import 'package:dony/features/shopping/presentation/shopping_product_reader.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Barre « Ajouter à ma sélection » du site d'un marchand, sous le rappel
/// de paiement : le bouton lit la fiche produit affichée ([reader], au tap
/// seulement) et l'ajoute à la sélection Yadony ; le sac, à droite, porte le
/// nombre d'articles de la sélection (« Ma sélection, N articles » pour le
/// lecteur d'écran) et ouvre la sélection ([onOpenSelection], inerte tant
/// qu'il est nul).
///
/// Hors d'une page lisible (`ShoppingSiteState.productPage` faux : panier,
/// caisse, paiement, connexion, compte), le bouton est grisé et l'indice
/// s'affiche dessous ; son appui relit quand même la page, l'état de l'écran
/// pouvant avoir un temps de retard sur la WebView. Chaque geste se termine
/// par un message (ajouté, mis à jour, sélection pleine, page refusée…).
/// Quand la page ne se lit pas mais qu'elle reste une page d'article (pas
/// d'informations, cadre de paiement, réponse illisible), le message porte
/// l'action « Ajouter à la main », qui ouvre `ShoppingManualItemSheet`
/// préremplie avec le lien et le titre de la page.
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

  /// Délai d'un message qui propose l'ajout à la main : le temps de lire le
  /// message puis de toucher l'action.
  static const _manualNoticeDuration = Duration(seconds: 8);

  Future<void> _add(BuildContext context) async {
    await context.read<ShoppingSelectionCubit>().addFromPage(
      reader,
      merchantKey: merchantKey,
      merchantCode: merchantCode,
      merchantName: merchantName,
      siteHost: siteHost,
    );
  }

  /// « Ajouter à la main » : la feuille s'ouvre avec le lien et le titre de
  /// la page ; elle annonce elle-même l'ajout.
  Future<void> _openManual(
    BuildContext context,
    ShoppingProductManual manual,
  ) async {
    if (!context.mounted) return;
    await ShoppingManualItemSheet.show(
      context,
      productUrl: manual.productUrl,
      title: manual.title,
      merchantKey: merchantKey,
      merchantCode: merchantCode,
      merchantName: merchantName,
      siteHost: siteHost,
    );
  }

  void _showNotice(
    BuildContext context,
    ShoppingSelectionNotice notice,
    ShoppingProductManual? manual,
  ) {
    final l = context.l10n;
    final (message, type) = switch (notice) {
      ShoppingSelectionNotice.added => (
        l.shoppingSelectionAdded,
        DonySnackbarType.success,
      ),
      ShoppingSelectionNotice.replaced => (
        l.shoppingSelectionReplaced,
        DonySnackbarType.info,
      ),
      ShoppingSelectionNotice.full => (
        l.shoppingSelectionFull,
        DonySnackbarType.warning,
      ),
      ShoppingSelectionNotice.notProductPage => (
        l.shoppingSelectionNotProductPage,
        DonySnackbarType.info,
      ),
      ShoppingSelectionNotice.paymentPage => (
        l.shoppingSelectionPaymentPage,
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
      ShoppingSelectionNotice.noInfo => (
        l.shoppingSelectionNoInfo,
        DonySnackbarType.info,
      ),
    };
    if (manual == null) {
      DonySnackbar.show(context, message: message, type: type);
      return;
    }
    DonySnackbar.show(
      context,
      message: message,
      type: type,
      duration: _manualNoticeDuration,
      actionLabel: l.shoppingSelectionManualAction,
      onAction: () => unawaited(_openManual(context, manual)),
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
    final tt = Theme.of(context).textTheme;
    final hPad = DonyLayout.hPadding(context);
    final productPage = context.select<ShoppingSiteCubit, bool>(
      (c) => c.state.productPage,
    );
    return BlocConsumer<ShoppingSelectionCubit, ShoppingSelectionState>(
      listenWhen: (a, b) => b.notice != null && a.notice != b.notice,
      listener: (context, state) =>
          _showNotice(context, state.notice!, state.manual),
      builder: (context, state) => DonyReplayMask(
        child: DecoratedBox(
          key: const Key('shopping-selection-bar'),
          decoration: BoxDecoration(
            color: cs.surface,
            border: Border(bottom: BorderSide(color: cs.outlineVariant)),
          ),
          child: Padding(
            padding: EdgeInsetsDirectional.fromSTEB(
              hPad,
              DonySpacing.xs,
              hPad - DonySpacing.md,
              DonySpacing.xs,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      // Grisé hors fiche, mais toujours actif : l'appui
                      // relit la page.
                      child: Opacity(
                        opacity: productPage ? 1 : 0.5,
                        child: DonyButton(
                          key: const Key('shopping-selection-add'),
                          label: l.shoppingSelectionAdd,
                          iconAsset: 'plus',
                          // Sous le rappel, au-dessus de la page : sans halo
                          // qui déborderait sur le site.
                          flat: true,
                          isLoading: state.busy,
                          onPressed: () => unawaited(_add(context)),
                        ),
                      ),
                    ),
                    const SizedBox(width: DonySpacing.xs),
                    _SelectionBag(
                      count: state.items.length,
                      onPressed: onOpenSelection,
                    ),
                  ],
                ),
                if (!productPage)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(
                      top: DonySpacing.xs,
                      end: DonySpacing.md,
                    ),
                    child: Text(
                      l.shoppingSelectionNotProductPage,
                      key: const Key('shopping-selection-hint'),
                      style: tt.bodySmall?.copyWith(
                        color: cs.onSurfaceVariant,
                        height: 1.35,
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

/// Sac de la sélection, avec la pastille du nombre d'articles.
class _SelectionBag extends StatelessWidget {
  const _SelectionBag({required this.count, required this.onPressed});

  final int count;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final label = context.l10n.shoppingSelectionOpen(count);
    return Semantics(
      key: const Key('shopping-selection-open'),
      container: true,
      button: true,
      enabled: onPressed != null,
      label: label,
      onTap: onPressed,
      excludeSemantics: true,
      child: IconButton(
        // Infobulle à l'appui long ; le nom lu par le lecteur d'écran reste
        // celui du `Semantics` (les nœuds de l'enfant sont exclus).
        tooltip: label,
        onPressed: onPressed,
        icon: Badge(
          isLabelVisible: count > 0,
          backgroundColor: cs.primary,
          textColor: cs.onPrimary,
          label: Text('$count'),
          child: DonyIcon('shopping-bag', color: cs.onSurface),
        ),
      ),
    );
  }
}
