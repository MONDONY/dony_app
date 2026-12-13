import 'dart:math' as math;

/// Délai pour faire récupérer un carton arrivé chez le voyageur malgré
/// l'annulation : [pickupDays] jours (réglage du back) comptés depuis le jour
/// de l'arrivée ([arrivalAt]).
class ShoppingStrayDeadline {
  const ShoppingStrayDeadline({required this.deadline, required this.daysLeft});

  /// Date limite (minuit local) : jour de l'arrivée plus le délai en jours.
  final DateTime deadline;

  /// Jours restants, jamais négatifs et jamais plus que le délai.
  final int daysLeft;

  /// Le délai est écoulé : le support prend le relais.
  bool get expired => daysLeft <= 0;
}

/// Calcule le délai restant à [now]. Calendaire : seul le jour compte (pas
/// l'heure), sans jour perdu ni gagné au changement d'heure. Un réglage du
/// back négatif compte pour 0 jour : délai écoulé, jamais d'exception.
ShoppingStrayDeadline shoppingStrayDeadline({
  required DateTime arrivalAt,
  required int pickupDays,
  required DateTime now,
}) {
  final days = math.max(0, pickupDays);
  final deadlineLocal = DateTime(
    arrivalAt.year,
    arrivalAt.month,
    arrivalAt.day + days,
  );
  // En UTC pour que la différence de jours ne dépende pas de l'heure d'été.
  final deadlineUtc = DateTime.utc(
    deadlineLocal.year,
    deadlineLocal.month,
    deadlineLocal.day,
  );
  final todayUtc = DateTime.utc(now.year, now.month, now.day);
  final left = deadlineUtc.difference(todayUtc).inDays;
  return ShoppingStrayDeadline(
    deadline: deadlineLocal,
    daysLeft: left.clamp(0, days),
  );
}
