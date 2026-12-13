import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/services/external_url_launcher.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/shopping/domain/shopping_expected_parcels.dart';
import 'package:dony/features/shopping/presentation/shopping_expected_parcel_card.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// « Colis attendu chez vous » : section de l'écran du trajet vu par son
/// voyageur, entre « À traiter » et la ligne Colis. Une carte par achat en
/// ligne qu'il doit recevoir ([shoppingExpectedParcels]), le plus proche de
/// livrer d'abord ; le nombre s'ajoute au titre quand il y en a plusieurs.
/// Rien n'est rendu sans colis attendu.
///
/// Remplace pour ces colis les gestes de remise en main propre (présence,
/// QR de départ, absence de l'expéditeur), qui n'ont pas de sens : le colis
/// arrive chez le voyageur.
class ShoppingTripBlock extends StatelessWidget {
  const ShoppingTripBlock({super.key, required this.bids, this.launcher});

  /// Colis du trajet (tous, le filtre est ici).
  final List<BidModel> bids;

  /// Injecté en test ; sinon celui du conteneur.
  final ExternalUrlLauncher? launcher;

  /// Le bloc a des colis à montrer.
  static bool shows(List<BidModel> bids) =>
      shoppingExpectedParcels(bids).isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final parcels = shoppingExpectedParcels(bids);
    if (parcels.isEmpty) return const SizedBox.shrink();
    final l = context.l10n;
    return Column(
      key: const Key('shopping-trip-block'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l.shoppingTripBlockTitle(parcels.length),
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: DonySpacing.md),
        for (var i = 0; i < parcels.length; i++) ...[
          if (i > 0) const SizedBox(height: DonySpacing.md),
          ShoppingExpectedParcelCard(bid: parcels[i], launcher: launcher),
        ],
      ],
    );
  }
}
