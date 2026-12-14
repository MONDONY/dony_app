import 'package:dony/core/design/design_system.dart';
import 'package:dony/features/shopping/data/models/shopping_merchant.dart';
import 'package:dony/features/shopping/presentation/shopping_routes.dart';
import 'package:flutter/material.dart';

/// Écran PROVISOIRE de `/shopping/site` : la tâche B3 le remplace par
/// l'écran du site marchand (WebView). Aucune WebView ici, seulement la
/// barre au nom de la boutique, pour que la navigation de la vitrine soit
/// branchée et vérifiable.
///
/// Le titre est le nom de la boutique, ou l'hôte seul d'un autre site :
/// jamais l'adresse complète (elle peut porter un jeton de session). Pas de
/// scarabée de signalement, comme l'écran du site qui le remplacera.
class ShoppingSitePlaceholderScreen extends StatelessWidget {
  const ShoppingSitePlaceholderScreen({super.key, required this.args});

  final ShoppingSiteArgs args;

  @override
  Widget build(BuildContext context) {
    final code = args.merchantCode;
    final merchant = code == null
        ? null
        : shoppingMerchantByCode(kEmbeddedShoppingMerchants, code);
    return Scaffold(
      appBar: DonyAppBar(
        title: merchant?.name ?? args.startUrl.host,
        showFeedback: false,
      ),
      body: const SizedBox.shrink(),
    );
  }
}
