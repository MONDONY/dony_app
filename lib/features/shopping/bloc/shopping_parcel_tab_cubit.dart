import 'dart:async';

import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/shopping/domain/shopping_parcel_tabs.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Onglet ouvert du colis d'un achat en ligne.
class ShoppingParcelTabCubit extends Cubit<ShoppingParcelTab> {
  ShoppingParcelTabCubit(
    this._analytics, {
    ShoppingParcelTab initial = ShoppingParcelTab.parcel,
  }) : _parcelSeen = initial == ShoppingParcelTab.parcel,
       super(initial);

  final AnalyticsService _analytics;
  bool _parcelSeen;

  /// La discussion a été ouverte depuis le colis : le retour y ramène. Ouverte
  /// par un lien, le retour quitte l'écran.
  bool get returnsToParcel =>
      state == ShoppingParcelTab.discussion && _parcelSeen;

  /// Onglet touché. [role] : rôle du lecteur, `sender` ou `traveler`.
  void select(ShoppingParcelTab tab, {required String role}) {
    if (tab == state) return;
    unawaited(
      _analytics.logEvent(
        AnalyticsEvents.shoppingParcelTabOpened,
        properties: {'tab': tab.name, 'role': role},
      ),
    );
    show(tab);
  }

  /// Change d'onglet sans toucher d'onglet : un bouton de la fiche, le retour.
  void show(ShoppingParcelTab tab) {
    if (tab == ShoppingParcelTab.parcel) _parcelSeen = true;
    emit(tab);
  }
}
