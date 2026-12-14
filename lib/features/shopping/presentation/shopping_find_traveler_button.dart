import 'package:dony/core/design/design_system.dart';
import 'package:dony/features/home/domain/home_search_filters.dart';
import 'package:dony/features/matching/data/models/transport_mode.dart';
import 'package:dony/features/shopping/bloc/shopping_site_cubit.dart';
import 'package:dony/features/shopping/presentation/shopping_routes.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// « Trouver un voyageur » sur le site d'un marchand : garde l'achat en
/// brouillon avec les articles de la boutique du site dans la sélection
/// (`ShoppingSiteCubit.findTraveler`, même sans article : la capture du
/// panier reste possible), puis ouvre la recherche des trajets en avion (un
/// achat en ligne ne voyage qu'en avion).
///
/// La page n'est jamais lue, pas même son adresse : un lien de panier
/// menait le voyageur à l'accueil du site.
///
/// Doit vivre sous un `ShoppingSiteCubit` (écran du site marchand). Posé
/// dans l'état 1 de la carte du bas (`ShoppingSiteBottomCard`).
class ShoppingFindTravelerButton extends StatefulWidget {
  const ShoppingFindTravelerButton({
    super.key,
    required this.merchantKey,
    this.merchantName,
  });

  /// Boutique du site dans la sélection : code de la vitrine, sinon hôte
  /// affiché.
  final String merchantKey;

  /// Nom de la boutique de la vitrine, nul pour un autre site.
  final String? merchantName;

  @override
  State<ShoppingFindTravelerButton> createState() =>
      _ShoppingFindTravelerButtonState();
}

class _ShoppingFindTravelerButtonState
    extends State<ShoppingFindTravelerButton> {
  /// Geste déjà parti : un second appui avant le changement d'écran ne pose
  /// pas un second brouillon. Garde-fou local, aucun état affiché.
  bool _going = false;

  void _onPressed() {
    if (_going) return;
    _going = true;
    context.read<ShoppingSiteCubit>().findTraveler(
      merchantKey: widget.merchantKey,
      merchantName: widget.merchantName,
    );
    context.go(
      kShoppingFindTravelerRoute,
      extra: const HomeSearchFilters(transportMode: TransportMode.plane),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DonyButton(
      key: const Key('shopping-find-traveler'),
      label: context.l10n.shoppingFindTraveler,
      iconAsset: 'plane',
      // Carte du bas, sous la page : sans halo qui déborderait sur le site.
      flat: true,
      onPressed: _onPressed,
    );
  }
}
