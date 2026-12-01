import 'package:dony/core/phone/phone_country.dart';
import 'package:dony/features/company_stores/bloc/store_hours_draft.dart';
import 'package:dony/features/company_stores/data/models/store_hours_model.dart';
import 'package:dony/features/company_stores/data/models/store_model.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:intl/intl.dart';

/// Un lundi de référence : `DateTime(2024, 1, 1 + i)` est le jour `i` de
/// [StoreHoursModel.dayKeys].
DateTime _dateOf(String dayKey) =>
    DateTime(2024, 1, 1 + StoreHoursModel.dayKeys.indexOf(dayKey));

/// Nom complet du jour dans la langue de [l] (« lundi », « Monday »).
String storeDayName(AppLocalizations l, String dayKey) =>
    DateFormat.EEEE(l.localeName).format(_dateOf(dayKey));

/// Même nom, initiale en majuscule (« Lundi »), pour un titre.
String storeDayTitle(AppLocalizations l, String dayKey) =>
    _capitalize(storeDayName(l, dayKey));

/// Abréviation de trois lettres, sans point (« Lun », « Mon »), pour les
/// puces des jours d'ouverture.
String storeDayShort(AppLocalizations l, String dayKey) {
  final short = DateFormat.E(
    l.localeName,
  ).format(_dateOf(dayKey)).replaceAll('.', '');
  return _capitalize(short);
}

/// Heure d'un magasin : « 8h », « 17h30 », « minuit » ; « 8 AM », « 5:30 PM »,
/// « midnight ». [minutes] depuis minuit, 1440 = minuit de fin.
String storeTimeLabel(AppLocalizations l, int minutes) {
  final m = minutes % kEndOfDay;
  if (m == 0) return l.storeTimeMidnight;
  final pattern = m % 60 == 0
      ? l.storeTimePatternHour
      : l.storeTimePatternHourMinutes;
  return DateFormat(
    pattern,
    l.localeName,
  ).format(DateTime(2024, 1, 1, m ~/ 60, m % 60));
}

/// Une ligne par groupe de jours aux mêmes horaires, dans l'ordre de la
/// semaine : « Lundi au samedi, 8h à 18h ». Suite de trois jours ou plus :
/// « du … au … » ; sinon les jours sont cités un par un.
List<String> storeHoursSummary(AppLocalizations l, StoreHoursModel hours) {
  final draft = StoreHoursDraft.fromModel(hours);
  final open = draft.orderedOpenDays;
  if (open.isEmpty) return [l.storeHoursClosedAllWeek];

  final groups = <List<HoursRange>, List<String>>{};
  final keys = <List<HoursRange>>[];
  for (final day in open) {
    final ranges = draft.rangesFor(day);
    final key = keys.firstWhere(
      (k) => _sameRanges(k, ranges),
      orElse: () {
        keys.add(ranges);
        return ranges;
      },
    );
    groups.putIfAbsent(key, () => []).add(day);
  }

  return [
    for (final key in keys)
      _capitalize(
        l.storeHoursLine(
          _daysText(l, groups[key]!),
          key
              .map(
                (r) => l.storeHoursRange(
                  storeTimeLabel(l, r.open),
                  storeTimeLabel(l, r.close),
                ),
              )
              .join(', '),
        ),
      ),
  ];
}

/// Pastille de l'état du moment : « Ouvert · jusqu'à 18h », « Fermé · ouvre
/// lundi, 9h », ou « Ouvert » / « Fermé » sans libellé du serveur.
String storeStatusLabel(AppLocalizations l, StoreModel store) {
  final next = store.nextChangeLabel?.trim();
  if (next == null || next.isEmpty) {
    return store.openNow ? l.storeStatusOpen : l.storeStatusClosed;
  }
  return store.openNow
      ? l.storeStatusOpenNext(next)
      : l.storeStatusClosedNext(next);
}

/// Téléphone d'un magasin, groupé pour se lire d'un coup d'œil (maquette 2) :
/// `+225 07 00 00 00 00`, `+33 1 42 00 00 00`, `+1 212 555 0100`,
/// `+221 77 123 45 67`. Indicatif inconnu ou numéro qui n'est pas au format
/// international : affiché tel quel.
String storePhoneLabel(String raw) {
  final compact = raw.replaceAll(RegExp(r'[\s.\-()]'), '');
  if (!RegExp(r'^\+\d{7,15}$').hasMatch(compact)) return raw;
  String? dial;
  for (final country in kPhoneCountries) {
    final code = country.dialCode;
    if (compact.startsWith(code) &&
        (dial == null || code.length > dial.length)) {
      dial = code;
    }
  }
  if (dial == null) return raw;
  final national = compact.substring(dial.length);
  final List<int> groups;
  if (dial == '+1' && national.length == 10) {
    groups = const [3, 3, 4];
  } else if (dial == '+221' && national.length == 9) {
    groups = const [2, 3, 2, 2];
  } else {
    // Par deux depuis la fin, un chiffre seul en tête s'il en reste un.
    groups = [
      if (national.length.isOdd) 1,
      for (var i = 0; i < national.length ~/ 2; i++) 2,
    ];
  }
  final parts = <String>[];
  var index = 0;
  for (final size in groups) {
    parts.add(national.substring(index, index + size));
    index += size;
  }
  return '$dial ${parts.join(' ')}';
}

String _daysText(AppLocalizations l, List<String> days) {
  if (days.length == StoreHoursModel.dayKeys.length) {
    return l.storeHoursEveryDay;
  }
  final runs = <List<String>>[];
  for (final day in days) {
    final index = StoreHoursModel.dayKeys.indexOf(day);
    final last = runs.isEmpty ? null : runs.last;
    if (last != null &&
        StoreHoursModel.dayKeys.indexOf(last.last) == index - 1) {
      last.add(day);
    } else {
      runs.add([day]);
    }
  }
  return runs
      .map(
        (run) => run.length >= 3
            ? l.storeHoursDayRange(
                storeDayName(l, run.first),
                storeDayName(l, run.last),
              )
            : run.map((d) => storeDayName(l, d)).join(', '),
      )
      .join(', ');
}

bool _sameRanges(List<HoursRange> a, List<HoursRange> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

String _capitalize(String text) =>
    text.isEmpty ? text : '${text[0].toUpperCase()}${text.substring(1)}';
