import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dony/core/storage/form_draft_store.dart';
import 'package:dony/features/shopping/domain/shopping_selection.dart';
import 'package:dony/features/shopping/domain/shopping_trip_choice.dart';
import 'package:flutter/foundation.dart';

/// Garde la liste d'articles ([ShoppingSelectionStore]) et le voyageur choisi
/// ([ShoppingTripChoiceStore]) sur le téléphone, chiffrés (trousseau iOS,
/// Keystore Android), 7 jours après leur dernier changement : le téléphone peut fermer l'app pendant la validation
/// bancaire ou la recherche d'un voyageur sans faire perdre les articles.
///
/// La liste est celle d'un compte : son identifiant est écrit avec elle, et
/// un autre compte ne la lit jamais (elle est alors effacée). Sans compte
/// connecté, rien n'est écrit. Les photos restent des fichiers
/// (`ShoppingImageFetcher`) ; seul leur nom est gardé, le dossier de l'app
/// change de chemin à une mise à jour iOS.
///
/// Toute erreur du trousseau est avalée : la liste marche alors en mémoire,
/// comme sans ce coffre. Jamais un article dans un journal.
class ShoppingSelectionVault {
  ShoppingSelectionVault({
    required FormDraftStorage storage,
    required String? Function() currentUid,
    required Future<Directory> Function() imageDirectory,
    DateTime Function()? clock,
    Duration writeDelay = const Duration(milliseconds: 400),
  }) : _storage = storage,
       _currentUid = currentUid,
       _imageDirectory = imageDirectory,
       _clock = clock ?? DateTime.now,
       _writeDelay = writeDelay;

  /// Au-delà, la liste ne revient plus : prix et dates de départ ont changé.
  static const maxAge = Duration(days: 7);

  static const _key = 'shopping_selection';
  static const _formatVersion = 1;

  final FormDraftStorage _storage;

  /// Compte connecté, nul sans compte (visiteur compris).
  final String? Function() _currentUid;

  /// Dossier où sont les photos des articles.
  final Future<Directory> Function() _imageDirectory;
  final DateTime Function() _clock;

  /// Attente après le dernier changement avant d'écrire.
  final Duration _writeDelay;

  bool _listening = false;

  /// Vrai pendant [restore] : la liste relue ne se réécrit pas, ses 7 jours
  /// courent depuis le vrai dernier changement.
  bool _restoring = false;
  Timer? _timer;

  /// Accès au trousseau, un par un : un effacement ne double jamais une
  /// lecture ni une écriture lancée avant lui.
  Future<void> _last = Future.value();

  /// Avance à chaque [forget] : une relecture commencée avant ne rend plus
  /// rien.
  int _generation = 0;

  /// Le contenu gardé a été relu (ou n'est plus à relire) : écrire par-dessus
  /// n'en perd rien.
  bool _settled = false;

  /// Remet la liste gardée dans [ShoppingSelectionStore] et le voyageur dans
  /// [ShoppingTripChoiceStore], chacun seulement si la session n'a pas déjà le
  /// sien. Rien si le contenu est celui d'un autre compte, trop vieux ou
  /// illisible (il est alors effacé).
  ///
  /// Rend faux si le trousseau n'a pas répondu : la liste gardée existe
  /// peut-être encore, ses photos ne doivent pas être effacées.
  ///
  /// Une déconnexion ou un changement de compte pendant la relecture la rend
  /// sans effet : la liste du compte parti ne revient jamais.
  Future<bool> restore() async {
    var readable = true;
    await _enqueue(() async => readable = await _restore());
    return readable;
  }

  Future<bool> _restore() async {
    final uid = _uid();
    final generation = _generation;
    try {
      final raw = await _storage.read(_key);
      if (raw == null) return _settled = true;
      final saved = await _read(raw);
      if (saved == null) {
        await _storage.delete(_key);
        return _settled = true;
      }
      // Dernier contrôle, sans attente avant de rendre les articles.
      if (generation != _generation || uid != _uid()) return true;
      _restoring = true;
      try {
        // Un voyageur est choisi d'office dès l'accueil : sa présence ne doit
        // pas faire perdre les articles relus après lui.
        if (ShoppingSelectionStore.items.isEmpty) {
          ShoppingSelectionStore.restore(saved.items);
        }
        final trip = saved.trip;
        if (trip != null && ShoppingTripChoiceStore.value == null) {
          ShoppingTripChoiceStore.choose(trip);
        }
      } finally {
        _restoring = false;
      }
      return _settled = true;
    } on Object catch (e) {
      _log('restore', e);
      return false;
    }
  }

  /// Articles et voyageur de [raw], ou `null` si rien n'est à garder. Un
  /// voyageur déjà parti est écarté, les articles restent.
  Future<({List<ShoppingSelectionItem> items, ShoppingTripChoice? trip})?>
  _read(String raw) async {
    final Object? json;
    try {
      json = jsonDecode(raw);
    } on FormatException {
      return null;
    }
    if (json is! Map<String, dynamic>) return null;
    final uid = _uid();
    final savedAt = DateTime.tryParse('${json['savedAt']}');
    final items = json['items'];
    if (json['v'] != _formatVersion ||
        uid == null ||
        json['uid'] != uid ||
        savedAt == null ||
        _clock().difference(savedAt) > maxAge ||
        items is! List) {
      return null;
    }
    final directory = await _imageDirectory();
    final read = <ShoppingSelectionItem>[];
    for (final entry in items) {
      final item = ShoppingSelectionItem.fromJsonOrNull(
        entry,
        imageDirectory: directory.path,
      );
      if (item == null) continue;
      final image = item.localImagePath;
      read.add(
        image == null || await File(image).exists()
            ? item
            : item.withoutImage(),
      );
    }
    final trip = ShoppingTripChoice.fromJsonOrNull(json['trip']);
    final now = _clock().toUtc();
    final left =
        trip != null &&
        trip.departureDate.isBefore(DateTime(now.year, now.month, now.day));
    return (items: read, trip: left ? null : trip);
  }

  /// Écrit la liste et le voyageur à chaque changement, [_writeDelay] après
  /// le dernier.
  void start() {
    if (_listening) return;
    _listening = true;
    _changes.addListener(_onChanged);
  }

  static final Listenable _changes = Listenable.merge([
    ShoppingSelectionStore.listenable,
    ShoppingTripChoiceStore.listenable,
  ]);

  void _onChanged() {
    if (_restoring) return;
    // Compte de ce changement : s'il part avant l'écriture, sa liste ne
    // s'écrit jamais au nom du suivant.
    final uid = _uid();
    _timer?.cancel();
    _timer = Timer(_writeDelay, () => unawaited(_enqueue(() => _write(uid))));
  }

  Future<void> _write(String? uid) async {
    // Trousseau muet au lancement : la liste gardée se relit avant d'être
    // remplacée. Toujours muet, une session sans article n'écrit rien.
    if (!_settled &&
        ShoppingSelectionStore.items.isEmpty &&
        uid != null &&
        uid == _uid() &&
        !await _restore()) {
      return;
    }
    final items = ShoppingSelectionStore.items;
    final trip = ShoppingTripChoiceStore.value;
    if (items.isEmpty && trip == null) {
      await _storage.delete(_key);
      _settled = true;
      return;
    }
    if (uid == null || uid != _uid()) return;
    await _storage.write(
      _key,
      jsonEncode({
        'v': _formatVersion,
        'uid': uid,
        'savedAt': _clock().toIso8601String(),
        'items': [for (final item in items) item.toJson()],
        'trip': ?trip?.toJson(),
      }),
    );
    _settled = true;
  }

  /// Efface la liste gardée (déconnexion, changement de compte), sans
  /// attendre qu'un changement la vide. Ne lève jamais.
  Future<void> forget() {
    _generation++;
    _settled = true;
    _timer?.cancel();
    _timer = null;
    return _enqueue(() => _storage.delete(_key));
  }

  Future<void> dispose() async {
    _timer?.cancel();
    _timer = null;
    if (_listening) {
      _changes.removeListener(_onChanged);
      _listening = false;
    }
    await _last;
  }

  Future<void> _enqueue(Future<void> Function() action) =>
      _last = _last.then((_) async {
        try {
          await action();
        } on Object catch (e) {
          _log('write', e);
        }
      });

  String? _uid() {
    final uid = _currentUid();
    return uid == null || uid.isEmpty ? null : uid;
  }

  /// Jamais `$e` : une FormatException recopie la source, donc les articles.
  void _log(String action, Object e) =>
      debugPrint('ShoppingSelectionVault.$action failed: ${e.runtimeType}');
}
