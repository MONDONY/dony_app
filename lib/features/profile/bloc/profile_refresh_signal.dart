import 'package:flutter/foundation.dart';

/// Signal « l'utilisateur a tiré pour rafraîchir l'onglet Moi ».
///
/// Les lectures propres à une section de Moi (magasins et équipe d'une
/// société) l'écoutent pour se relire, en plus du profil relu par l'AuthBloc.
/// Un compteur plutôt qu'un booléen : chaque geste réveille les écouteurs,
/// même quand le profil relu est identique (l'AuthBloc n'émet alors rien).
final ValueNotifier<int> profileRefreshRequested = ValueNotifier<int>(0);

/// À appeler au rafraîchissement de l'onglet Moi.
void notifyProfileRefreshRequested() => profileRefreshRequested.value++;
