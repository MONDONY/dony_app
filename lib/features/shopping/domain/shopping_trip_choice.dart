import 'package:dony/features/shopping/data/models/shopping_departure.dart';
import 'package:dony/features/shopping/data/models/shopping_merchant.dart'
    show kShoppingOtherMerchantCode;
import 'package:dony/features/shopping/domain/shopping_destination.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';

/// Ce qu'une boutique permet encore avec le voyageur choisi.
sealed class ShoppingShopTiming extends Equatable {
  const ShoppingShopTiming();
}

/// À commander au plus tard le [day], ce jour compris.
final class ShoppingShopOnTime extends ShoppingShopTiming {
  const ShoppingShopOnTime(this.day);

  final DateTime day;

  @override
  List<Object?> get props => [day];
}

/// La boutique livrerait après son départ.
final class ShoppingShopLate extends ShoppingShopTiming {
  const ShoppingShopLate();

  @override
  List<Object?> get props => const [];
}

/// Voyageur choisi sur l'accueil Shopping, rappelé sur le site de la boutique
/// et repris par « Réserver ». Une copie de ce qu'il faut afficher : le trajet
/// est toujours relu avant la proposition (`ShoppingTripCheckCubit`).
///
/// [toString] ne montre ni le prénom ni la ville.
class ShoppingTripChoice extends Equatable {
  const ShoppingTripChoice({
    required this.tripId,
    required this.travelerName,
    required this.departureDate,
    required this.destination,
    this.orderBefore = const {},
    this.lateMerchants = const {},
  });

  /// Choix du départ [departure] vers [destination].
  factory ShoppingTripChoice.of(
    ShoppingDeparture departure,
    ShoppingDestination destination,
  ) => ShoppingTripChoice(
    tripId: departure.trip.id,
    travelerName: departure.trip.traveler?.displayName?.trim() ?? '',
    departureDate: departure.trip.departureDate,
    destination: destination,
    orderBefore: departure.orderBefore,
    lateMerchants: {...departure.lateMerchants},
  );

  final String tripId;

  /// Nom affiché du voyageur, vide s'il est inconnu.
  final String travelerName;
  final DateTime departureDate;
  final ShoppingDestination destination;

  /// Dernier jour pour commander, par code de boutique (`other` : site hors
  /// vitrine).
  final Map<String, DateTime> orderBefore;
  final Set<String> lateMerchants;

  /// Ce que la boutique [merchantCode] (nul : autre site) permet [today], jour
  /// UTC comme au back. Nul quand rien n'est connu d'elle.
  ShoppingShopTiming? timingOf(
    String? merchantCode, {
    required DateTime today,
  }) {
    final code = merchantCode ?? kShoppingOtherMerchantCode;
    final day = orderBefore[code];
    if (day != null) {
      return day.isBefore(DateTime(today.year, today.month, today.day))
          ? const ShoppingShopLate()
          : ShoppingShopOnTime(day);
    }
    return lateMerchants.contains(code) ? const ShoppingShopLate() : null;
  }

  Map<String, dynamic> toJson() => {
    'tripId': tripId,
    'traveler': travelerName,
    'departure': _day(departureDate),
    'destination': destination.toJson(),
    'orderBefore': {
      for (final entry in orderBefore.entries) entry.key: _day(entry.value),
    },
    'late': [...lateMerchants],
  };

  /// Relit [toJson], nul au moindre champ obligatoire absent.
  static ShoppingTripChoice? fromJsonOrNull(Object? json) {
    if (json is! Map<String, dynamic>) return null;
    final tripId = json['tripId'];
    final traveler = json['traveler'];
    final departure = DateTime.tryParse('${json['departure']}');
    final destination = ShoppingDestination.fromJsonOrNull(json['destination']);
    if (tripId is! String ||
        tripId.isEmpty ||
        departure == null ||
        destination == null) {
      return null;
    }
    final days = json['orderBefore'];
    final late = json['late'];
    return ShoppingTripChoice(
      tripId: tripId,
      travelerName: traveler is String ? traveler : '',
      departureDate: departure,
      destination: destination,
      orderBefore: {
        if (days is Map)
          for (final entry in days.entries)
            '${entry.key}': ?DateTime.tryParse('${entry.value}'),
      },
      lateMerchants: {
        if (late is List)
          for (final code in late)
            if (code is String) code,
      },
    );
  }

  static String _day(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  @override
  List<Object?> get props => [
    tripId,
    travelerName,
    departureDate,
    destination,
    orderBefore,
    lateMerchants,
  ];

  @override
  String toString() => 'ShoppingTripChoice($tripId)';
}

/// Voyageur choisi pour la session, sur le modèle de `ShoppingSelectionStore` :
/// un seul choix en mémoire, gardé avec la liste par `ShoppingSelectionVault`,
/// vidé à la déconnexion (`resetShoppingSessionMemory`).
abstract final class ShoppingTripChoiceStore {
  static final ValueNotifier<ShoppingTripChoice?> _notifier = ValueNotifier(
    null,
  );

  static ValueListenable<ShoppingTripChoice?> get listenable => _notifier;

  static ShoppingTripChoice? get value => _notifier.value;

  static void choose(ShoppingTripChoice choice) => _notifier.value = choice;

  static void clear() => _notifier.value = null;
}
