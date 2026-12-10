import 'package:flutter/foundation.dart';

/// Demande de relecture de « Ma vitrine » : une notification
/// `VITRINE_POSTER_*` reçue app ouverte (affiche validée ou refusée).
class VitrineRefreshNotifier extends ChangeNotifier {
  void requestRefresh() => notifyListeners();
}
