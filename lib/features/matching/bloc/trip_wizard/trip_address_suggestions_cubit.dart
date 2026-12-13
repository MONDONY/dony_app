import 'dart:async';

import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/company_stores/data/models/store_model.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_address_city.dart';
import 'package:dony/features/matching/data/models/address_data.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/data/models/store_address_data.dart';
import 'package:dony/features/matching/data/repositories/announcement_repository.dart';
import 'package:dony/features/pickup_addresses/data/models/pickup_address.dart';
import 'package:dony/features/pickup_addresses/data/repositories/pickup_address_repository.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Côté d'un écran d'adresses : adresse où l'on remet les colis (écran 3,
/// ville de départ) ou où on les récupère (écran 4, ville d'arrivée).
enum TripAddressSide {
  pickup('pickup'),
  delivery('delivery');

  const TripAddressSide(this.analytics);

  /// Valeur de la propriété `side` de `trip_address_option_chosen`.
  final String analytics;
}

/// D'où vient une carte d'adresse proposée.
enum AddressOptionSource { store, recent, saved }

/// Comment une adresse a été choisie : valeur de la propriété `source` de
/// `trip_address_option_chosen`.
enum TripAddressChoice {
  recent('recent'),
  saved('saved'),
  position('position'),
  search('search'),
  store('store');

  const TripAddressChoice(this.analytics);

  final String analytics;

  static TripAddressChoice fromOption(AddressOptionSource source) =>
      switch (source) {
        AddressOptionSource.store => store,
        AddressOptionSource.recent => recent,
        AddressOptionSource.saved => saved,
      };
}

/// Une carte à choisir sur un écran d'adresses.
class AddressOption extends Equatable {
  const AddressOption({
    required this.address,
    required this.source,
    this.lastUsed = false,
  });

  final AddressData address;
  final AddressOptionSource source;

  /// Adresse du trajet le plus récent du voyageur.
  final bool lastUsed;

  @override
  List<Object?> get props => [address, source, lastUsed];
}

class TripAddressSuggestionsState extends Equatable {
  const TripAddressSuggestionsState({
    this.loaded = false,
    this.saved = const [],
    this.pickups = const [],
    this.deliveries = const [],
  });

  /// Les deux lectures sont finies (réussies ou non).
  final bool loaded;

  /// Adresses enregistrées, la par défaut en tête.
  final List<AddressData> saved;

  /// Adresses de remise des trajets précédents, la plus récente d'abord.
  final List<AddressData> pickups;

  /// Adresses de livraison des trajets précédents, la plus récente d'abord.
  final List<AddressData> deliveries;

  @override
  List<Object?> get props => [loaded, saved, pickups, deliveries];
}

/// Cartes d'adresses déjà utilisées des écrans « Où vous remet-on les
/// colis ? » et « Où récupère-t-on les colis ? » : adresses enregistrées et
/// adresses des trajets précédents, lues une fois par parcours.
///
/// Une lecture qui échoue ne cache pas l'autre ; sans rien, l'écran garde
/// son champ de recherche.
class TripAddressSuggestionsCubit extends Cubit<TripAddressSuggestionsState> {
  TripAddressSuggestionsCubit(
    this._pickupAddresses,
    this._announcements,
    this._analytics,
  ) : super(const TripAddressSuggestionsState());

  final PickupAddressRepository _pickupAddresses;
  final AnnouncementRepository _announcements;
  final AnalyticsService _analytics;

  /// Nombre de cartes au plus par bloc.
  static const int maxOptions = 3;

  bool _started = false;

  /// Lit les deux sources en parallèle, une seule fois.
  Future<void> load() async {
    if (_started) return;
    _started = true;
    final results = await Future.wait<Object>([_loadSaved(), _loadTrips()]);
    if (isClosed) return;
    final saved = results[0] as List<AddressData>;
    final trips = results[1] as List<AnnouncementModel>;
    emit(
      TripAddressSuggestionsState(
        loaded: true,
        saved: saved,
        pickups: [
          for (final t in trips)
            if (t.pickupAddress != null) t.pickupAddress!,
        ],
        deliveries: [
          for (final t in trips)
            if (t.deliveryAddress != null) t.deliveryAddress!,
        ],
      ),
    );
  }

  Future<List<AddressData>> _loadSaved() async {
    try {
      final all = await _pickupAddresses.getAll();
      // La par défaut d'abord, les autres dans l'ordre reçu.
      final sorted = [
        ...all.where((a) => a.isDefault),
        ...all.where((a) => !a.isDefault),
      ];
      return [for (final a in sorted) _fromSaved(a)];
    } catch (_) {
      return const [];
    }
  }

  /// Trajets précédents, le plus récemment publié d'abord.
  Future<List<AnnouncementModel>> _loadTrips() async {
    try {
      final mine = await _announcements.getMyAnnouncements();
      return [...mine.announcements]
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    } catch (_) {
      return const [];
    }
  }

  static AddressData _fromSaved(PickupAddress a) {
    String? orNull(String v) => v.trim().isEmpty ? null : v.trim();
    return AddressData(
      label: [
        a.label,
        a.street,
        a.postalCode,
        a.city,
      ].where((s) => s.isNotEmpty).join(', '),
      lat: a.latitude ?? 0.0,
      lng: a.longitude ?? 0.0,
      street: orNull(a.street),
      city: orNull(a.city),
      postalCode: orNull(a.postalCode),
      country: orNull(a.country),
    );
  }

  /// Cartes proposées pour [side] dans [city] : magasins de la ville
  /// ([stores], société), adresses des trajets précédents, puis adresses
  /// enregistrées. Seules les adresses de la ville sont gardées ; deux
  /// adresses au même libellé ou à moins de 50 m n'en font qu'une ; trois au
  /// plus. L'adresse du trajet le plus récent porte `lastUsed`.
  List<AddressOption> optionsFor({
    required String city,
    required TripAddressSide side,
    List<StoreModel> stores = const [],
  }) {
    if (tripCityKey(city).isEmpty) return const [];
    final candidates = <AddressOption>[
      for (final store in stores)
        if (!store.isArchived)
          if (addressMatchesCity(StoreAddressData(store), city))
            AddressOption(
              address: StoreAddressData(store),
              source: AddressOptionSource.store,
            ),
      ..._recent(side, city),
      for (final a in state.saved)
        if (addressMatchesCity(a, city))
          AddressOption(address: a, source: AddressOptionSource.saved),
    ];
    final kept = <AddressOption>[];
    for (final c in candidates) {
      if (kept.any((k) => sameTripPlace(k.address, c.address))) continue;
      kept.add(c);
      if (kept.length == maxOptions) break;
    }
    return kept;
  }

  Iterable<AddressOption> _recent(TripAddressSide side, String city) sync* {
    final source = side == TripAddressSide.pickup
        ? state.pickups
        : state.deliveries;
    var first = true;
    for (final a in source) {
      if (!addressMatchesCity(a, city)) continue;
      // La plus récente de la ville porte l'étiquette, même si un doublon
      // plus ancien est écarté ensuite.
      yield AddressOption(
        address: a,
        source: AddressOptionSource.recent,
        lastUsed: first,
      );
      first = false;
    }
  }

  /// Une adresse vient d'être choisie pour [side] : mesure, sans l'adresse.
  void chosen(TripAddressSide side, TripAddressChoice source) {
    unawaited(
      _analytics.logEvent(
        AnalyticsEvents.tripAddressOptionChosen,
        properties: {'side': side.analytics, 'source': source.analytics},
      ),
    );
  }
}
