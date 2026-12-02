import 'package:dony/features/company_stores/data/models/store_hours_model.dart';
import 'package:equatable/equatable.dart';

/// Plages par jour acceptées par le back (`StoreHours.MAX_RANGES_PER_DAY`).
const int kMaxStoreRangesPerDay = 3;

/// Minuit de fin de journée, en minutes.
const int kEndOfDay = 24 * 60;

/// Une plage d'ouverture en minutes depuis minuit : [open] de 0 à 1439,
/// [close] de 1 à 1440 (1440 = fermeture à minuit).
class HoursRange extends Equatable {
  const HoursRange(this.open, this.close);

  final int open;
  final int close;

  HoursRange copyWith({int? open, int? close}) =>
      HoursRange(open ?? this.open, close ?? this.close);

  @override
  List<Object?> get props => [open, close];
}

/// Ce qui empêche d'envoyer les horaires, dit en clair par l'écran.
enum HoursIssueKind { noOpenDay, openNotBeforeClose, overlap, tooManyRanges }

/// Un problème d'horaires ; [day] est nul quand les mêmes horaires valent
/// pour tous les jours (le problème est alors commun).
class HoursIssue extends Equatable {
  const HoursIssue(this.kind, [this.day]);

  final HoursIssueKind kind;
  final String? day;

  @override
  List<Object?> get props => [kind, day];
}

/// `HH:mm` en minutes. Une fermeture à `00:00` ou `24:00` est minuit de fin
/// de journée (1440), comme le relit le back.
int? parseHoursTime(String value, {bool isClose = false}) {
  final match = RegExp(r'^(\d{2}):(\d{2})$').firstMatch(value.trim());
  if (match == null) return null;
  final hour = int.parse(match.group(1)!);
  final minute = int.parse(match.group(2)!);
  if (hour == 24 && minute == 0) return isClose ? kEndOfDay : 0;
  if (hour > 23 || minute > 59) return null;
  final minutes = hour * 60 + minute;
  return (isClose && minutes == 0) ? kEndOfDay : minutes;
}

/// Minutes en `HH:mm` ; minuit de fin s'écrit `00:00`.
String formatHoursTime(int minutes) {
  final m = minutes % kEndOfDay;
  final hour = (m ~/ 60).toString().padLeft(2, '0');
  final minute = (m % 60).toString().padLeft(2, '0');
  return '$hour:$minute';
}

/// Horaires en cours de saisie : les jours ouverts, et soit les mêmes plages
/// pour tous ([sameEveryDay], [common]), soit des plages par jour ([perDay]).
///
/// Un jour fermé n'a pas de plage : il est simplement absent de [openDays].
/// Toutes les modifications rendent un nouvel objet (état de cubit).
class StoreHoursDraft extends Equatable {
  const StoreHoursDraft({
    required this.openDays,
    required this.common,
    this.sameEveryDay = true,
    this.perDay = const {},
  });

  /// Lundi au samedi, 8h à 18h : le cas le plus courant (maquette 3).
  factory StoreHoursDraft.initial() => StoreHoursDraft(
    openDays: StoreHoursModel.dayKeys.take(6).toSet(),
    common: const [_defaultRange],
  );

  /// Horaires d'un magasin existant. Mêmes plages sur tous les jours ouverts :
  /// mode « mêmes horaires » ; sinon jour par jour, sans rien perdre.
  factory StoreHoursDraft.fromModel(StoreHoursModel model) {
    final perDay = <String, List<HoursRange>>{};
    for (final day in StoreHoursModel.dayKeys) {
      final ranges = <HoursRange>[];
      for (final r in model.rangesFor(day)) {
        final open = parseHoursTime(r.open);
        final close = parseHoursTime(r.close, isClose: true);
        if (open != null && close != null) ranges.add(HoursRange(open, close));
      }
      if (ranges.isNotEmpty) perDay[day] = _sorted(ranges);
    }
    if (perDay.isEmpty) {
      return const StoreHoursDraft(openDays: {}, common: [_defaultRange]);
    }
    final first = perDay.values.first;
    final same = perDay.values.every((r) => _sameRanges(r, first));
    return StoreHoursDraft(
      openDays: perDay.keys.toSet(),
      common: first,
      sameEveryDay: same,
      perDay: same ? const {} : perDay,
    );
  }

  static const _defaultRange = HoursRange(8 * 60, 18 * 60);

  final Set<String> openDays;
  final bool sameEveryDay;
  final List<HoursRange> common;
  final Map<String, List<HoursRange>> perDay;

  bool isOpen(String day) => openDays.contains(day);

  /// Plages d'un jour : les communes, ou celles du jour en mode jour par jour.
  List<HoursRange> rangesFor(String day) =>
      sameEveryDay ? common : (perDay[day] ?? common);

  /// Jours ouverts dans l'ordre de la semaine.
  List<String> get orderedOpenDays =>
      StoreHoursModel.dayKeys.where(openDays.contains).toList();

  StoreHoursDraft toggleDay(String day) {
    final days = {...openDays};
    final opening = !days.remove(day);
    if (opening) days.add(day);
    var perDay = this.perDay;
    if (opening && !sameEveryDay && !perDay.containsKey(day)) {
      perDay = {...perDay, day: _seed()};
    }
    return _copy(openDays: days, perDay: perDay);
  }

  /// Bascule entre « mêmes horaires » et « jour par jour ». Vers jour par
  /// jour, chaque jour part des horaires communs ; dans l'autre sens, les
  /// horaires du premier jour ouvert deviennent les horaires communs.
  StoreHoursDraft withSameEveryDay(bool same) {
    if (same == sameEveryDay) return this;
    if (!same) {
      return _copy(
        sameEveryDay: false,
        perDay: {for (final day in StoreHoursModel.dayKeys) day: common},
      );
    }
    return _copy(sameEveryDay: true, common: _seed(), perDay: const {});
  }

  StoreHoursDraft withRange({
    String? day,
    required int index,
    int? open,
    int? close,
  }) {
    final ranges = [..._rangesOf(day)];
    if (index < 0 || index >= ranges.length) return this;
    ranges[index] = ranges[index].copyWith(open: open, close: close);
    return _withRanges(day, ranges);
  }

  bool canAddRange({String? day}) =>
      _rangesOf(day).length < kMaxStoreRangesPerDay;

  /// « Ajouter d'autres horaires », le plus souvent pour la pause de midi :
  /// la dernière plage est coupée de 12h à 14h quand elle les couvre
  /// (8h-18h devient 8h-12h et 14h-18h). Sinon une plage s'ajoute après la
  /// dernière (une heure plus tard, trois heures). Jamais au-delà de
  /// [kMaxStoreRangesPerDay].
  StoreHoursDraft addRange({String? day}) {
    if (!canAddRange(day: day)) return this;
    final ranges = _rangesOf(day);
    final last = ranges.isEmpty ? null : ranges.last;
    if (last == null) return _withRanges(day, const [_defaultRange]);
    if (last.open < _lunchStart && last.close > _lunchEnd) {
      return _withRanges(day, [
        ...ranges.take(ranges.length - 1),
        HoursRange(last.open, _lunchStart),
        HoursRange(_lunchEnd, last.close),
      ]);
    }
    final open = (last.close + 60).clamp(0, kEndOfDay - 60);
    final next = HoursRange(open, (open + 180).clamp(open + 1, kEndOfDay));
    return _withRanges(day, [...ranges, next]);
  }

  static const _lunchStart = 12 * 60;
  static const _lunchEnd = 14 * 60;

  /// Retire une plage ; la dernière reste (un jour ouvert a des horaires).
  StoreHoursDraft removeRange({String? day, required int index}) {
    final ranges = [..._rangesOf(day)];
    if (ranges.length <= 1 || index < 0 || index >= ranges.length) return this;
    ranges.removeAt(index);
    return _withRanges(day, ranges);
  }

  /// Problèmes à corriger avant l'envoi, dans l'ordre de la semaine.
  List<HoursIssue> validate() {
    if (openDays.isEmpty) return const [HoursIssue(HoursIssueKind.noOpenDay)];
    if (sameEveryDay) return _issuesOf(common, null);
    return [
      for (final day in orderedOpenDays) ..._issuesOf(rangesFor(day), day),
    ];
  }

  /// Corps `openingHours` du back : sept jours, plages triées, minuit écrit
  /// `00:00`, jour fermé vide.
  StoreHoursModel toModel() => StoreHoursModel({
    for (final day in StoreHoursModel.dayKeys)
      day: isOpen(day)
          ? _sorted(rangesFor(day))
                .map(
                  (r) => StoreHoursRange(
                    open: formatHoursTime(r.open),
                    close: formatHoursTime(r.close),
                  ),
                )
                .toList()
          : const [],
  });

  /// Plus grand nombre de plages sur un jour ouvert (analytics).
  int get maxRanges => openDays.isEmpty
      ? 0
      : orderedOpenDays
            .map((d) => rangesFor(d).length)
            .reduce((a, b) => a > b ? a : b);

  static List<HoursIssue> _issuesOf(List<HoursRange> ranges, String? day) {
    final issues = <HoursIssue>[];
    if (ranges.length > kMaxStoreRangesPerDay) {
      issues.add(HoursIssue(HoursIssueKind.tooManyRanges, day));
    }
    if (ranges.any((r) => r.open >= r.close)) {
      issues.add(HoursIssue(HoursIssueKind.openNotBeforeClose, day));
      return issues;
    }
    final sorted = _sorted(ranges);
    for (var i = 1; i < sorted.length; i++) {
      if (sorted[i].open < sorted[i - 1].close) {
        issues.add(HoursIssue(HoursIssueKind.overlap, day));
        break;
      }
    }
    return issues;
  }

  List<HoursRange> _rangesOf(String? day) =>
      (sameEveryDay || day == null) ? common : rangesFor(day);

  StoreHoursDraft _withRanges(String? day, List<HoursRange> ranges) {
    if (sameEveryDay || day == null) return _copy(common: ranges);
    return _copy(perDay: {...perDay, day: ranges});
  }

  /// Plages de départ d'un jour : celles du premier jour ouvert.
  List<HoursRange> _seed() {
    if (sameEveryDay) return common;
    for (final day in orderedOpenDays) {
      final ranges = perDay[day];
      if (ranges != null && ranges.isNotEmpty) return ranges;
    }
    return common;
  }

  StoreHoursDraft _copy({
    Set<String>? openDays,
    bool? sameEveryDay,
    List<HoursRange>? common,
    Map<String, List<HoursRange>>? perDay,
  }) => StoreHoursDraft(
    openDays: openDays ?? this.openDays,
    sameEveryDay: sameEveryDay ?? this.sameEveryDay,
    common: common ?? this.common,
    perDay: perDay ?? this.perDay,
  );

  static List<HoursRange> _sorted(List<HoursRange> ranges) =>
      [...ranges]..sort((a, b) => a.open.compareTo(b.open));

  static bool _sameRanges(List<HoursRange> a, List<HoursRange> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  @override
  List<Object?> get props => [openDays, sameEveryDay, common, perDay];
}
