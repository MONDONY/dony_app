import 'package:dony/core/config/shopping_flag.dart';
import 'package:flutter/widgets.dart';

/// Point d'entrée vers un nouvel achat en ligne (« Trouver un autre
/// voyageur », « Refaire ma sélection ») posé dans un affichage d'achat
/// existant : [child] n'est rendu que si le Shopping est visible pour ce
/// compte ([shoppingVisible] : interrupteur du back ET drapeau PostHog
/// `shopping-achat-en-ligne`), et apparaît ou disparaît dès que l'un des
/// deux change.
///
/// Jamais autour de l'affichage de l'achat lui-même (fiche, fil, bandeaux,
/// adresse de réception, réception, commandes) : un compte hors de la liste
/// doit pouvoir traiter un achat déjà créé.
class ShoppingEntryGate extends StatelessWidget {
  const ShoppingEntryGate({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: shoppingVisibilityListenable,
    builder: (context, _) =>
        shoppingVisible() ? child : const SizedBox.shrink(),
  );
}
