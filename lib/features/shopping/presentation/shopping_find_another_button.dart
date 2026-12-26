import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/features/shopping/data/models/shopping_view.dart';
import 'package:dony/features/shopping/domain/shopping_parcel_draft.dart';
import 'package:dony/features/shopping/presentation/shopping_routes.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// « Trouver un autre voyageur » d'un colis achat en ligne : le brouillon est
/// refait à partir de ses articles ([shoppingDraftFromParcel]) et
/// « Choisir un voyageur » s'ouvre par-dessus (le retour revient
/// ici). Sans article exploitable : « Refaire ma liste », vers la vitrine
/// Shopping.
///
/// Point d'entrée d'un nouvel achat : toujours posé sous un
/// `ShoppingEntryGate` (Shopping visible pour ce compte), sans quoi les
/// routes qu'il ouvre renverraient à l'accueil.
class ShoppingFindAnotherButton extends StatelessWidget {
  const ShoppingFindAnotherButton({
    super.key,
    required this.parcelId,
    required this.items,
    this.merchantCode,
    this.merchantName,
    this.iconAsset,
    this.variant = DonyButtonVariant.primary,
    this.flat = false,
  });

  final String parcelId;
  final List<ShoppingItem> items;
  final String? merchantCode;
  final String? merchantName;
  final String? iconAsset;
  final DonyButtonVariant variant;

  /// Sans halo, dans une barre fixe.
  final bool flat;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final draft = shoppingDraftFromParcel(
      parcelId: parcelId,
      items: items,
      merchantCode: merchantCode,
      merchantName: merchantName,
      now: DateTime.now(),
    );
    return DonyButton(
      label: draft == null ? l.shoppingRedoSelection : l.shoppingFindAnother,
      iconAsset: iconAsset,
      variant: variant,
      flat: flat,
      onPressed: draft == null
          ? () => context.go(kShoppingHomeRoute)
          : () => unawaited(
              context.push<void>(
                kShoppingTripsRoute,
                extra: ShoppingTripsArgs(draft: draft),
              ),
            ),
    );
  }
}
