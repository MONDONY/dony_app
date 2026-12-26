import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/shopping/data/models/shopping_view.dart';
import 'package:dony/features/shopping/domain/shopping_parcel_progress.dart';

/// Où est un achat commandé, dit en grand : « En route vers Moussa », « Resté à
/// Paris »…
enum ShoppingTrackPlace {
  /// Commandé, en route vers le voyageur.
  toTraveler,

  /// Pas encore reçu alors que le voyageur part dans deux jours ou moins.
  notArrived,

  /// Reçu par le voyageur, qui n'est pas encore parti.
  atTraveler,

  /// Le voyageur a signalé un problème à la réception.
  problem,

  /// Le voyageur est parti sans lui.
  leftBehind,

  /// Parti avec le voyageur.
  toCity,

  /// Arrivé dans la ville de retrait.
  atCity,

  /// Remis au destinataire.
  delivered,
}

/// Les quatre dates du suivi, dans l'ordre.
enum ShoppingTrackStep { ordered, received, departure, pickup }

/// Ce que vaut une date du suivi : passée ou fixée ([exact]), estimée
/// ([around], « vers le »), au plus tôt ([from], « dès le »), dite d'après le
/// départ quand le trajet n'a pas d'heure d'arrivée ([after], « après le »),
/// ou pas encore connue ([unknown]). Jamais une date inventée.
enum ShoppingTrackDateKind { exact, around, from, after, unknown }

class ShoppingTrackLine {
  const ShoppingTrackLine(
    this.step, {
    required this.done,
    this.current = false,
    this.date,
    this.kind = ShoppingTrackDateKind.unknown,
  });

  final ShoppingTrackStep step;
  final bool done;

  /// Première étape pas encore faite : celle qu'on attend.
  final bool current;
  final DateTime? date;
  final ShoppingTrackDateKind kind;
}

class ShoppingTrack {
  const ShoppingTrack({
    required this.place,
    required this.lines,
    this.daysToDeparture,
  });

  final ShoppingTrackPlace place;
  final List<ShoppingTrackLine> lines;

  /// Jours avant le départ, pour [ShoppingTrackPlace.notArrived] seulement.
  final int? daysToDeparture;
}

/// À partir de ce nombre de jours avant le départ, un achat pas reçu se dit
/// (même moment que le premier rappel du back).
const int kShoppingNotArrivedDays = 2;

/// Statuts où l'achat est parti avec le voyageur, arrivé, ou remis.
const _delivered = {'COMPLETED', 'DELIVERED'};

/// Suivi en quatre dates d'un achat commandé, vu par l'expéditeur ; `null`
/// avant la commande (la fiche dit alors de commander), pour un colis
/// ordinaire, et pour un colis annulé ou refusé.
ShoppingTrack? shoppingTrackOf(BidModel bid, {DateTime? now}) {
  final shopping = bid.shopping;
  if (!bid.isShopping || shopping == null) return null;
  final status = bid.status;
  final accepted = status == 'ACCEPTED';
  final handedOver = status == 'HANDED_OVER';
  final travelling = status == 'IN_TRANSIT' || (handedOver && bid.hasDeparted);
  final arrived = status == 'ARRIVED';
  final delivered = _delivered.contains(status);
  if (!accepted && !handedOver && !travelling && !arrived && !delivered) {
    return null;
  }
  final reception = shopping.reception;
  final received =
      !accepted ||
      reception?.conform == true ||
      shopping.state == ShoppingState.received ||
      shopping.state == ShoppingState.receivedDeferred;
  final problem = accepted && shopping.state == ShoppingState.problem;
  if (shopping.orders.isEmpty && !received && !problem) return null;

  final leftBehind = accepted && shoppingIsDeferred(bid);
  final today = _day(now ?? DateTime.now());
  final departure = bid.departureDate == null ? null : _day(bid.departureDate!);
  final days = departure == null
      ? null
      : DateTime.utc(
          departure.year,
          departure.month,
          departure.day,
        ).difference(DateTime.utc(today.year, today.month, today.day)).inDays;
  final notArrived =
      accepted &&
      !received &&
      !problem &&
      days != null &&
      days >= 0 &&
      days <= kShoppingNotArrivedDays;

  final place = problem
      ? ShoppingTrackPlace.problem
      : leftBehind
      ? ShoppingTrackPlace.leftBehind
      : delivered
      ? ShoppingTrackPlace.delivered
      : arrived
      ? ShoppingTrackPlace.atCity
      : travelling
      ? ShoppingTrackPlace.toCity
      : received
      ? ShoppingTrackPlace.atTraveler
      : notArrived
      ? ShoppingTrackPlace.notArrived
      : ShoppingTrackPlace.toTraveler;

  // Resté à quai : jamais les dates du voyage qu'il a manqué. Celle du prochain
  // voyage ne se dit, comme une estimation, que si l'expéditeur a choisi de
  // l'attendre : le voyageur ne l'y a pas encore ajouté.
  final next = shopping.nextTrip;
  final nextDeparture = leftBehind && (next?.waiting ?? false)
      ? next?.departureDate
      : null;
  final leaves = leftBehind ? nextDeparture : departure;
  final gone = travelling || arrived || delivered;
  final expected = shoppingExpectedArrival(shopping);

  final lines = [
    (
      step: ShoppingTrackStep.ordered,
      done: true,
      date: _firstOrderDay(shopping),
      kind: ShoppingTrackDateKind.exact,
    ),
    (
      step: ShoppingTrackStep.received,
      done: received,
      date: received ? reception?.receivedAt : expected,
      kind: received
          ? ShoppingTrackDateKind.exact
          : ShoppingTrackDateKind.around,
    ),
    (
      step: ShoppingTrackStep.departure,
      done: gone,
      date: leaves,
      kind: leftBehind
          ? ShoppingTrackDateKind.around
          : ShoppingTrackDateKind.exact,
    ),
    _pickup(bid, leaves: leaves, leftBehind: leftBehind, done: delivered),
  ];
  final current = lines.indexWhere((line) => !line.done);
  return ShoppingTrack(
    place: place,
    daysToDeparture: place == ShoppingTrackPlace.notArrived ? days : null,
    lines: [
      for (final (i, line) in lines.indexed)
        ShoppingTrackLine(
          line.step,
          done: line.done,
          current: i == current,
          date: line.date,
          kind: line.date == null ? ShoppingTrackDateKind.unknown : line.kind,
        ),
    ],
  );
}

/// L'achat commandé n'est pas encore reçu : il peut arriver trop tard.
/// Seulement avec un back qui sert la date d'enregistrement des commandes :
/// avant lui, ni l'attente ni l'annulation sans frais n'existent.
bool shoppingMayArriveLate(BidModel bid, ShoppingTrack? track) =>
    (track?.place == ShoppingTrackPlace.toTraveler ||
        track?.place == ShoppingTrackPlace.notArrived) &&
    (bid.shopping?.orders.any((o) => o.orderedAt != null) ?? false);

/// L'achat est resté à quai : pas reçu, ou reçu après le départ du voyageur.
bool shoppingIsDeferred(BidModel bid) {
  final state = bid.shopping?.state;
  return bid.isShopping &&
      bid.status == 'ACCEPTED' &&
      (state == ShoppingState.deferred ||
          state == ShoppingState.receivedDeferred);
}

typedef _Line = ({
  ShoppingTrackStep step,
  bool done,
  DateTime? date,
  ShoppingTrackDateKind kind,
});

/// Retrait : dès le jour d'arrivée du trajet. Une arrivée sans date est le jour
/// du départ quand le trajet a une heure d'arrivée ; sans date ni heure, on ne
/// sait que « après le départ ».
_Line _pickup(
  BidModel bid, {
  required DateTime? leaves,
  required bool leftBehind,
  required bool done,
}) {
  final arrival = bid.arrivalDate;
  final known = !leftBehind && (arrival != null || bid.arrivalTime != null);
  return (
    step: ShoppingTrackStep.pickup,
    done: done,
    // Colis remis : le jour de la remise n'est pas servi, celui de l'arrivée
    // passerait pour lui.
    date: done
        ? null
        : known
        ? arrival ?? leaves
        : leaves,
    kind: known ? ShoppingTrackDateKind.from : ShoppingTrackDateKind.after,
  );
}

/// Jour de la première commande, nul avec un back qui ne le sert pas.
DateTime? _firstOrderDay(ShoppingView shopping) {
  DateTime? first;
  for (final order in shopping.orders) {
    final at = order.orderedAt;
    if (at != null && (first == null || at.isBefore(first))) first = at;
  }
  return first;
}

DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);
