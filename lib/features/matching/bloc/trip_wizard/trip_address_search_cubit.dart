import 'dart:async';

import 'package:dony/core/services/address_autocomplete_service.dart';
import 'package:dony/features/matching/data/models/address_data.dart';
import 'package:dony/features/matching/data/models/address_suggestion.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';

class TripAddressSearchState extends Equatable {
  const TripAddressSearchState({
    this.suggestions = const [],
    this.loading = false,
    this.offline = false,
    this.noResult = false,
  });

  final List<AddressSuggestion> suggestions;

  /// Une recherche ou la résolution d'une suggestion est en cours.
  final bool loading;

  /// La recherche ou la résolution a échoué (réseau, serveur).
  final bool offline;

  /// La recherche a répondu sans rien.
  final bool noResult;

  @override
  List<Object?> get props => [suggestions, loading, offline, noResult];
}

/// Recherche d'adresse en ligne des écrans d'adresses (3 et 4) : saisie, suggestions
/// et résolution de la suggestion touchée.
///
/// Une requête part après [debounce] sans frappe et dès [minLength]
/// caractères ; la réponse d'une saisie dépassée est écartée. Un jeton de
/// session sert toute une saisie (renouvelé après 3 minutes, remis à zéro
/// après la résolution d'une suggestion), comme les autres champs d'adresse.
class TripAddressSearchCubit extends Cubit<TripAddressSearchState> {
  TripAddressSearchCubit(
    this._service, {
    this.debounce = const Duration(milliseconds: 300),
    DateTime Function()? now,
    String Function()? newToken,
  }) : _now = now ?? DateTime.now,
       _newToken = newToken ?? (() => const Uuid().v4()),
       super(const TripAddressSearchState());

  final AddressAutocompleteService _service;
  final Duration debounce;
  final DateTime Function() _now;
  final String Function() _newToken;

  /// Nombre de caractères avant d'interroger le service.
  static const int minLength = 2;

  Timer? _timer;
  String _query = '';
  String? _token;
  DateTime? _tokenAt;

  /// Un jeton de session par saisie, renouvelé après 3 minutes.
  String _sessionToken() {
    final now = _now();
    final at = _tokenAt;
    if (_token == null ||
        at == null ||
        now.difference(at) > const Duration(minutes: 3)) {
      _token = _newToken();
      _tokenAt = now;
    }
    return _token!;
  }

  /// Le texte du champ a changé. [city] est jointe à la requête pour que
  /// « Almadies » mène à Dakar.
  void queryChanged(String text, {required String city}) {
    _timer?.cancel();
    final query = text.trim();
    _query = query;
    if (query.length < minLength) {
      emit(const TripAddressSearchState());
      return;
    }
    _timer = Timer(debounce, () => unawaited(_search(query, city)));
  }

  Future<void> _search(String query, String city) async {
    if (isClosed) return;
    emit(const TripAddressSearchState(loading: true));
    try {
      final results = await _service.search(
        city.isEmpty ? query : '$query, $city',
        _sessionToken(),
      );
      if (isClosed || _query != query) return;
      emit(
        TripAddressSearchState(suggestions: results, noResult: results.isEmpty),
      );
    } catch (_) {
      if (isClosed) return;
      emit(const TripAddressSearchState(offline: true));
    }
  }

  /// Résout la suggestion touchée. Rend l'adresse, ou `null` si elle ne se
  /// résout pas (l'état dit alors « hors ligne », les suggestions restent).
  Future<AddressData?> select(AddressSuggestion suggestion) async {
    _timer?.cancel();
    emit(TripAddressSearchState(suggestions: state.suggestions, loading: true));
    try {
      final address = await _service.resolvePlace(
        suggestion.placeId,
        _sessionToken(),
        placeName: suggestion.mainText,
      );
      _resetSession();
      if (!isClosed) emit(const TripAddressSearchState());
      return address;
    } catch (_) {
      _resetSession();
      if (!isClosed) {
        emit(
          TripAddressSearchState(suggestions: state.suggestions, offline: true),
        );
      }
      return null;
    }
  }

  void _resetSession() {
    _token = null;
    _tokenAt = null;
  }

  @override
  Future<void> close() {
    _timer?.cancel();
    return super.close();
  }
}
