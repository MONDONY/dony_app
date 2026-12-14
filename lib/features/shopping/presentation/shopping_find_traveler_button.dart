import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/features/home/domain/home_search_filters.dart';
import 'package:dony/features/matching/data/models/transport_mode.dart';
import 'package:dony/features/shopping/bloc/shopping_site_cubit.dart';
import 'package:dony/features/shopping/presentation/shopping_routes.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// « Trouver un voyageur » sur le site d'un marchand : lit l'adresse de la
/// page affichée ([readPage], `https` seulement), garde le panier en
/// brouillon (`ShoppingSiteCubit.findTraveler`, qui n'en garde que le
/// schéma, l'hôte et le chemin, et aucun lien pour une page illisible ou la
/// page de départ du site), puis ouvre la recherche des trajets en avion
/// (un achat en ligne ne voyage qu'en avion).
///
/// La page n'est jamais lue : seule son adresse l'est, par le navigateur.
/// L'expéditeur joindra lui-même la capture de son panier dans la demande.
///
/// Doit vivre sous un `ShoppingSiteCubit` (écran du site marchand). Posé
/// dans l'état 1 de la carte du bas (`ShoppingSiteBottomCard`).
class ShoppingFindTravelerButton extends StatefulWidget {
  const ShoppingFindTravelerButton({
    super.key,
    required this.readPage,
    this.merchantName,
  });

  /// Adresse `https` de la page affichée, nulle si elle ne peut pas être lue
  /// (`ShoppingSiteController.currentUrl`).
  final Future<Uri?> Function() readPage;

  /// Nom de la boutique de la vitrine, nul pour un autre site.
  final String? merchantName;

  @override
  State<ShoppingFindTravelerButton> createState() =>
      _ShoppingFindTravelerButtonState();
}

class _ShoppingFindTravelerButtonState
    extends State<ShoppingFindTravelerButton> {
  /// Geste en cours : un second appui pendant la lecture de l'adresse ne
  /// pose pas un second brouillon. Garde-fou local, aucun état affiché.
  bool _going = false;

  Future<void> _onPressed() async {
    if (_going) return;
    _going = true;
    final page = await _readPage();
    if (!mounted) return;
    context.read<ShoppingSiteCubit>().findTraveler(
      page: page,
      merchantName: widget.merchantName,
    );
    context.go(
      kShoppingFindTravelerRoute,
      extra: const HomeSearchFilters(transportMode: TransportMode.plane),
    );
  }

  /// Page affichée si elle est en `https` avec un hôte, nulle sinon (page
  /// illisible, WebView détruite, autre schéma) : le brouillon part alors
  /// sans lien, jamais avec l'adresse de départ à sa place.
  Future<Uri?> _readPage() async {
    try {
      final page = await widget.readPage();
      if (page != null && page.scheme == 'https' && page.host.isNotEmpty) {
        return page;
      }
    } catch (_) {
      // Lecture impossible : le brouillon part sans lien.
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return DonyButton(
      key: const Key('shopping-find-traveler'),
      label: context.l10n.shoppingFindTraveler,
      iconAsset: 'plane',
      // Carte du bas, sous la page : sans halo qui déborderait sur le site.
      flat: true,
      onPressed: () => unawaited(_onPressed()),
    );
  }
}
