import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/features/shopping/bloc/shopping_selection_cubit.dart';
import 'package:dony/features/shopping/domain/shopping_selection.dart';
import 'package:dony/features/shopping/presentation/shopping_item_row.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Feuille « Dans votre sélection », ouverte par « Déjà ajouté » de la barre
/// du site d'un marchand quand la page affichée est déjà dans la sélection
/// (C5, lot 2c) : les lignes de cette page
/// (`ShoppingSelectionStore.linesForPage`, une par taille ou couleur),
/// chacune avec « Retirer », et « Ajouter une autre taille » dans le pied
/// collant (la feuille se ferme, puis [onAddAnother] ajoute une nouvelle
/// ligne, qui ouvre ses précisions). Se ferme d'elle-même quand sa dernière
/// ligne est retirée.
///
/// Un second appui sur une page déjà dans la sélection passe par ici : il
/// n'ajoute jamais de ligne. L'adresse de la page reste dans la feuille,
/// jamais dans une mesure ni un journal. Masquée du replay.
abstract final class ShoppingPageLinesSheet {
  /// Nom de la feuille dans les mesures d'écran (`/sheet/...`).
  static const analyticsName = 'shopping/page-lines';

  static Future<void> show(
    BuildContext context, {
    required Uri page,
    required VoidCallback onAddAnother,
  }) async {
    var addAnother = false;
    await DonyBottomSheet.show<void>(
      context,
      maskReplay: true,
      analyticsName: analyticsName,
      title: context.l10n.shoppingPageLinesTitle,
      wrapper: (child) => BlocProvider<ShoppingSelectionCubit>(
        create: (_) => getIt<ShoppingSelectionCubit>(),
        child: child,
      ),
      stickyBottom: Builder(
        builder: (context) => DonyButton(
          key: const Key('shopping-page-lines-add-another'),
          label: context.l10n.shoppingPageLinesAddAnother,
          iconAsset: 'plus',
          variant: DonyButtonVariant.secondary,
          onPressed: () {
            if (addAnother) return;
            addAnother = true;
            Navigator.of(context).pop();
          },
        ),
      ),
      child: _PageLines(page: page),
    );
    // Feuille fermée d'abord : l'ajout ouvre ensuite les précisions sur
    // l'écran du site.
    if (addAnother) onAddAnother();
  }
}

class _PageLines extends StatefulWidget {
  const _PageLines({required this.page});

  final Uri page;

  @override
  State<_PageLines> createState() => _PageLinesState();
}

class _PageLinesState extends State<_PageLines> {
  /// La fermeture d'elle-même n'est demandée qu'une fois.
  bool _closing = false;

  void _closeWhenEmpty() {
    if (_closing) return;
    _closing = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final route = ModalRoute.of(context);
      if (route != null && route.isCurrent) Navigator.of(context).pop();
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ShoppingSelectionCubit, ShoppingSelectionState>(
      builder: (context, state) {
        final lines = ShoppingSelectionStore.linesForPage(widget.page);
        if (lines.isEmpty) _closeWhenEmpty();
        return DonyReplayMask(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final item in lines) ...[
                ShoppingItemRow(
                  item: item,
                  keyPrefix: 'shopping-page-lines',
                  onRemove: () => unawaited(
                    context.read<ShoppingSelectionCubit>().remove(item.localId),
                  ),
                ),
                if (item != lines.last) const Divider(height: DonySpacing.base),
              ],
            ],
          ),
        );
      },
    );
  }
}
