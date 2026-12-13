import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/utils/maybe_read.dart';
import 'package:dony/features/matching/bloc/trip_create_request.dart';
import 'package:dony/features/matching/bloc/trip_legs_cubit.dart';
import 'package:dony/features/matching/bloc/trip_recurrence_cubit.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_cubit.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_data.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_state.dart';
import 'package:dony/features/matching/data/models/trip_stops.dart';
import 'package:dony/features/matching/presentation/widgets/create_announcement/stops_chips.dart';
import 'package:dony/features/matching/presentation/widgets/create_announcement/trip_recurrence_card.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

/// Écran 2 « Quand partez-vous ? » : date et heure de départ, date limite de
/// remise préremplie (« Modifier »), puis « Plus d'options » replié (heure
/// d'arrivée, escales, trajet régulier).
///
/// La saisie vit dans le [TripWizardCubit] du contexte. La récurrence vit dans
/// le [TripRecurrenceCubit] du contexte (posé par l'écran du parcours, il
/// survit au changement d'écran : la publication y lit les dates de la série).
/// Il est la source de vérité de la récurrence ; `TripWizardData.recurrence`
/// n'en est que le miroir (rythme, ou `null`), pour le brouillon et le
/// récapitulatif.
///
/// Les deux seuls états locaux sont des ouvertures de volet (« Plus d'options »,
/// escales), écrites par un geste seulement.
class WhenStep extends StatefulWidget {
  const WhenStep({super.key});

  @override
  State<WhenStep> createState() => _WhenStepState();
}

class _WhenStepState extends State<WhenStep> {
  late final ValueNotifier<bool> _moreOpen;
  late final ValueNotifier<bool> _stopsOpen;

  TripWizardCubit get _wizard => context.read<TripWizardCubit>();
  TripRecurrenceCubit get _recurrence => context.read<TripRecurrenceCubit>();

  @override
  void initState() {
    super.initState();
    final data = context.read<TripWizardCubit>().state.data;
    // Saisie déjà faite (retour sur l'écran, brouillon) : les options
    // renseignées restent visibles.
    _moreOpen = ValueNotifier(
      data.arrivalTime != null ||
          data.stops != null ||
          data.recurrence != null ||
          context.read<TripRecurrenceCubit>().state.enabled,
    );
    _stopsOpen = ValueNotifier(data.stops != null);
    // Après l'image : réaligner les deux cubits émet vers des parents qui se
    // reconstruisent.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _alignRecurrence();
    });
  }

  @override
  void dispose() {
    _moreOpen.dispose();
    _stopsOpen.dispose();
    super.dispose();
  }

  /// Le cubit de récurrence est la référence ; il reprend la date de départ
  /// et, à défaut de choix déjà fait, le rythme gardé dans la saisie.
  void _alignRecurrence() {
    final data = _wizard.state.data;
    final rec = _recurrence;
    rec.departureDateChanged(data.departureDate);
    // Étapes ajoutées (récapitulatif) : pas de récurrence, comme l'ancien
    // formulaire ; le rythme gardé dans la saisie n'est pas repris.
    if (maybeRead<TripLegsCubit>(context)?.state.legs.isNotEmpty ?? false) {
      rec.setEnabled(false);
      if (data.recurrence != null) _mirrorRecurrence(rec.state);
      return;
    }
    final rhythm = data.recurrence;
    if (rhythm != null && !rec.state.enabled) {
      rec.restore(enabled: true, frequency: rhythm);
    } else if (rec.state.enabled && rhythm != rec.state.frequency) {
      _mirrorRecurrence(rec.state);
    }
  }

  void _mirrorRecurrence(TripRecurrenceState s) {
    final value = s.enabled ? s.frequency : null;
    _wizard.update((d) => d.copyWith(recurrence: value));
  }

  // ── Sélecteurs ────────────────────────────────────────────────────────────

  Future<void> _pickDate() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final current = _wizard.state.data.departureDate;
    final initial = current == null || current.isBefore(today)
        ? today.add(const Duration(days: 1))
        : current;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: today,
      lastDate: today.add(const Duration(days: 365)),
    );
    if (picked == null || !mounted) return;
    _wizard.update(
      (d) => d.copyWith(departureDate: DateUtils.dateOnly(picked)),
    );
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime:
          _wizard.state.data.departureTime ??
          const TimeOfDay(hour: 8, minute: 0),
    );
    if (picked == null || !mounted) return;
    _wizard.update((d) => d.copyWith(departureTime: picked));
  }

  Future<void> _pickArrivalTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime:
          _wizard.state.data.arrivalTime ??
          const TimeOfDay(hour: 12, minute: 0),
    );
    if (picked == null || !mounted) return;
    _wizard.update((d) {
      // Arrivée plus tôt que le départ le même jour : vol de nuit, on propose
      // le lendemain (modifiable).
      final dep = d.departureTime;
      final overnight =
          dep != null &&
          d.arrivalDayOffset == 0 &&
          picked.hour * 60 + picked.minute <= dep.hour * 60 + dep.minute;
      return d.copyWith(
        arrivalTime: picked,
        arrivalDayOffset: overnight ? 1 : d.arrivalDayOffset,
      );
    });
  }

  /// Date limite de remise : le jour puis l'heure, en un geste. Le calendrier
  /// est borné au départ quand il est connu. Heure annulée : le jour seul est
  /// gardé, son heure suit la règle de repli.
  Future<void> _pickDeadline() async {
    final data = _wizard.state.data;
    final departure = data.departureDate;
    final today = DateUtils.dateOnly(DateTime.now());
    final current = data.handoverDeadline;
    final picked = await pickDateThenTime(
      context,
      first: today,
      last: departure ?? today.add(const Duration(days: 365)),
      initial: current,
      initialTimeFor: (day) {
        if (current != null) return TimeOfDay.fromDateTime(current);
        final time = data.departureTime;
        if (departure != null &&
            time != null &&
            DateUtils.isSameDay(day, departure)) {
          return time;
        }
        return const TimeOfDay(hour: 20, minute: 0);
      },
    );
    if (picked == null || !mounted) return;
    _wizard.update(
      (d) => d.copyWith(
        handoverDeadline: picked.resolve(
          (day) => fallbackHandoverDeadline(
            day,
            departureDate: d.departureDate,
            departureTime: d.departureTime,
          ),
        ),
        handoverEdited: true,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    return MultiBlocListener(
      listeners: [
        BlocListener<TripWizardCubit, TripWizardState>(
          listenWhen: (a, b) => a.data.departureDate != b.data.departureDate,
          listener: (context, state) =>
              _recurrence.departureDateChanged(state.data.departureDate),
        ),
        BlocListener<TripRecurrenceCubit, TripRecurrenceState>(
          listenWhen: (a, b) =>
              a.enabled != b.enabled || a.frequency != b.frequency,
          listener: (context, state) => _mirrorRecurrence(state),
        ),
      ],
      child: BlocBuilder<TripWizardCubit, TripWizardState>(
        builder: (context, state) {
          final data = state.data;
          final h = state.highlighted;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l.tripWizardStepWhenTitle,
                style: TextStyle(
                  fontFamily: DonyTypography.fontDisplay,
                  fontSize: 32,
                  fontWeight: FontWeight.w700,
                  height: 1.15,
                  color: cs.onSurface,
                ),
              ),
              const SizedBox(height: DonySpacing.xl),
              _DepartureCard(
                data: data,
                highlighted: h,
                attempt: state.attempt,
                onPickDate: _pickDate,
                onPickTime: _pickTime,
              ),
              if (data.handoverDeadline != null) ...[
                const SizedBox(height: DonySpacing.base),
                _DeadlineCard(
                  data: data,
                  invalid: h.contains(TripWizardField.handoverDeadline),
                  // Date ou heure manquante : leur cadre mène le défilement.
                  scrollTarget:
                      !h.contains(TripWizardField.departureDate) &&
                      !h.contains(TripWizardField.departureTime),
                  attempt: state.attempt,
                  onEdit: _pickDeadline,
                ),
              ],
              const SizedBox(height: DonySpacing.xl),
              _MoreOptions(
                open: _moreOpen,
                stopsOpen: _stopsOpen,
                data: data,
                onPickArrival: _pickArrivalTime,
              ),
            ],
          );
        },
      ),
    );
  }
}

String _hhmm(TimeOfDay t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

/// La carte des deux lignes « Date de départ » / « Heure de départ ».
class _DepartureCard extends StatelessWidget {
  const _DepartureCard({
    required this.data,
    required this.highlighted,
    required this.attempt,
    required this.onPickDate,
    required this.onPickTime,
  });

  final TripWizardData data;
  final Set<TripWizardField> highlighted;
  final int attempt;
  final VoidCallback onPickDate;
  final VoidCallback onPickTime;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final dateMissing = highlighted.contains(TripWizardField.departureDate);
    final timeMissing = highlighted.contains(TripWizardField.departureTime);
    final message = dateMissing && timeMissing
        ? l.tripWizardMissingDateAndTime
        : dateMissing
        ? l.tripWizardMissingDate
        : l.tripWizardMissingTime;
    final date = data.departureDate;
    final time = data.departureTime;
    return MissingFieldFrame(
      active: dateMissing || timeMissing,
      message: message,
      attempt: attempt,
      scrollTarget: true,
      child: DonyCard(
        padding: EdgeInsets.zero,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _PickerRow(
              rowKey: const Key('departureDateField'),
              icon: DonyIcons.date,
              label: l.tripPublishDepartureDateLabel,
              value: date == null
                  ? null
                  : DateFormat('EEEE d MMMM', l.localeName).format(date),
              onTap: onPickDate,
            ),
            Divider(height: 1, thickness: 1, color: cs.outlineVariant),
            _PickerRow(
              rowKey: const Key('departureTimeField'),
              icon: DonyIcons.time,
              label: l.tripPublishDepartureTimeLabel,
              value: time == null ? null : _hhmm(time),
              onTap: onPickTime,
            ),
          ],
        ),
      ),
    );
  }
}

/// Une ligne de carte : pastille ronde bleu clair, libellé 12 px, valeur
/// 17 px en gras (ou « Choisir » tant qu'elle manque).
class _PickerRow extends StatelessWidget {
  const _PickerRow({
    required this.rowKey,
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
    this.optionalMark,
    this.trailing,
  });

  final Key rowKey;
  final IconData icon;
  final String label;
  final String? value;
  final VoidCallback onTap;

  /// « facultatif », à côté du libellé.
  final String? optionalMark;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final choose = context.l10n.tripPublishHandoverDeadlineChoose;
    return Semantics(
      button: true,
      child: InkWell(
        key: rowKey,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 68),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: DonySpacing.base,
              vertical: DonySpacing.md,
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: cs.primaryContainer,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, size: 20, color: cs.primary),
                ),
                const SizedBox(width: DonySpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text.rich(
                        TextSpan(
                          text: label,
                          children: [
                            if (optionalMark != null)
                              TextSpan(text: ' · $optionalMark'),
                          ],
                        ),
                        style: TextStyle(
                          fontSize: 12,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        value ?? choose,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: value == null
                              ? cs.onSurfaceVariant
                              : cs.onSurface,
                        ),
                      ),
                    ],
                  ),
                ),
                ?trailing,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// « Colis remis au plus tard le jeudi 18 déc. à 20:00 » et son « Modifier ».
class _DeadlineCard extends StatelessWidget {
  const _DeadlineCard({
    required this.data,
    required this.invalid,
    required this.scrollTarget,
    required this.attempt,
    required this.onEdit,
  });

  final TripWizardData data;
  final bool invalid;
  final bool scrollTarget;
  final int attempt;
  final VoidCallback onEdit;

  String _hint(AppLocalizations l) {
    if (data.handoverEdited) return l.tripWizardHandoverHintEdited;
    final deadline = data.handoverDeadline!;
    final dep = data.departureDate;
    final eve = dep == null ? null : DateTime(dep.year, dep.month, dep.day - 1);
    return eve != null && DateUtils.isSameDay(deadline, eve)
        ? l.tripWizardHandoverHintEve
        : l.tripWizardHandoverHintBefore;
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final deadline = data.handoverDeadline!;
    final when = l.commonDateAtTime(
      DateFormat('EEEE d MMM', l.localeName).format(deadline),
      DateFormat.Hm(l.localeName).format(deadline),
    );
    return MissingFieldFrame(
      active: invalid,
      message: l.tripPublishHandoverDeadlineInvalid,
      attempt: attempt,
      scrollTarget: scrollTarget,
      child: Container(
        key: const Key('handover-deadline-card'),
        padding: const EdgeInsets.all(DonySpacing.base),
        decoration: BoxDecoration(
          color: cs.surfaceWarm,
          borderRadius: BorderRadius.circular(DonyRadius.card),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text.rich(
                    TextSpan(
                      text: l.tripWizardHandoverPrefix,
                      children: [
                        TextSpan(
                          text: when,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                    style: TextStyle(
                      fontSize: 15,
                      height: 1.3,
                      color: cs.onSurface,
                    ),
                  ),
                  const SizedBox(height: DonySpacing.xs),
                  Text(
                    _hint(l),
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.3,
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: DonySpacing.md),
            Material(
              color: cs.surface,
              shape: const StadiumBorder(),
              child: InkWell(
                key: const Key('handover-deadline-edit'),
                customBorder: const StadiumBorder(),
                onTap: onEdit,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: kDonyMinTapTarget,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: DonySpacing.base,
                    ),
                    child: Center(
                      widthFactor: 1,
                      child: Text(
                        l.tripWizardHandoverEdit,
                        maxLines: 1,
                        softWrap: false,
                        style: Theme.of(context).textTheme.labelLarge,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// « Plus d'options » : la ligne qui ouvre, puis arrivée, escales et
/// récurrence.
class _MoreOptions extends StatelessWidget {
  const _MoreOptions({
    required this.open,
    required this.stopsOpen,
    required this.data,
    required this.onPickArrival,
  });

  final ValueNotifier<bool> open;
  final ValueNotifier<bool> stopsOpen;
  final TripWizardData data;
  final VoidCallback onPickArrival;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    return ValueListenableBuilder<bool>(
      valueListenable: open,
      builder: (context, isOpen, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            button: true,
            expanded: isOpen,
            child: InkWell(
              key: const Key('more-options-toggle'),
              borderRadius: BorderRadius.circular(DonyRadius.card),
              onTap: () => open.value = !isOpen,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: kDonyMinTapTarget),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: DonySpacing.xs,
                    vertical: DonySpacing.sm,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l.tripWizardMoreOptionsTitle,
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                                color: cs.onSurface,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              l.tripWizardMoreOptionsSubtitle,
                              style: TextStyle(
                                fontSize: 13,
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      AnimatedRotation(
                        turns: isOpen ? 0.25 : 0,
                        duration: const Duration(milliseconds: 200),
                        child: Icon(
                          DonyIcons.chevron,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (isOpen) ...[
            const SizedBox(height: DonySpacing.md),
            _OptionsBody(
              key: const Key('more-options-body'),
              stopsOpen: stopsOpen,
              data: data,
              onPickArrival: onPickArrival,
            ),
          ],
        ],
      ),
    );
  }
}

class _OptionsBody extends StatelessWidget {
  const _OptionsBody({
    super.key,
    required this.stopsOpen,
    required this.data,
    required this.onPickArrival,
  });

  final ValueNotifier<bool> stopsOpen;
  final TripWizardData data;
  final VoidCallback onPickArrival;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final wizard = context.read<TripWizardCubit>();
    final arrival = data.arrivalTime;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DonyCard(
          padding: EdgeInsets.zero,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _PickerRow(
                rowKey: const Key('arrivalTimeField'),
                icon: DonyIcons.time,
                label: l.tripPublishArrivalTimeLabel,
                optionalMark: l.tripWizardOptionalShort,
                value: arrival == null ? null : _hhmm(arrival),
                onTap: onPickArrival,
                trailing: arrival == null
                    ? null
                    : IconButton(
                        key: const Key('arrival-time-clear'),
                        tooltip: l.tripPublishClearArrivalTimeTooltip,
                        icon: Icon(
                          DonyIcons.close,
                          size: 18,
                          color: cs.onSurfaceVariant,
                        ),
                        onPressed: () => wizard.update(
                          (d) => d.copyWith(
                            arrivalTime: null,
                            arrivalDayOffset: 0,
                          ),
                        ),
                        constraints: const BoxConstraints(
                          minWidth: kDonyMinTapTarget,
                          minHeight: kDonyMinTapTarget,
                        ),
                      ),
              ),
              if (arrival != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    DonySpacing.base,
                    0,
                    DonySpacing.base,
                    DonySpacing.md,
                  ),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Wrap(
                      key: const Key('arrival-day-chips'),
                      spacing: DonySpacing.sm,
                      runSpacing: DonySpacing.sm,
                      children: [
                        for (final offset in const [0, 1, 2])
                          _ChoicePill(
                            key: Key('arrival-day-$offset'),
                            label: l.tripPublishArrivalDayOption(offset),
                            selected: data.arrivalDayOffset == offset,
                            onTap: () => wizard.update(
                              (d) => d.copyWith(arrivalDayOffset: offset),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              Divider(height: 1, thickness: 1, color: cs.outlineVariant),
              _StopsRow(open: stopsOpen, stops: data.stops),
            ],
          ),
        ),
        const SizedBox(height: DonySpacing.xl),
        const _RecurrenceBlock(),
      ],
    );
  }
}

/// « Escales » avec son « + Ajouter » ; ouvert, les trois choix en puces
/// (retoucher la puce choisie la retire : le champ reste facultatif).
class _StopsRow extends StatelessWidget {
  const _StopsRow({required this.open, required this.stops});

  final ValueNotifier<bool> open;
  final TripStops? stops;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final wizard = context.read<TripWizardCubit>();
    return ValueListenableBuilder<bool>(
      valueListenable: open,
      builder: (context, isOpen, _) => Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: DonySpacing.base,
          vertical: DonySpacing.md,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      text: l.tripPublishStopsBlockLabel,
                      children: [
                        TextSpan(
                          text: ' · ${l.tripWizardOptionalShort}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w400,
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: cs.onSurface,
                    ),
                  ),
                ),
                if (!isOpen)
                  TextButton(
                    key: const Key('stops-add'),
                    onPressed: () => open.value = true,
                    child: Text(
                      l.tripWizardAddStops,
                      maxLines: 1,
                      softWrap: false,
                    ),
                  ),
              ],
            ),
            if (isOpen) ...[
              const SizedBox(height: DonySpacing.sm),
              Wrap(
                key: const Key('stops-chips'),
                spacing: DonySpacing.sm,
                runSpacing: DonySpacing.sm,
                children: [
                  for (final s in TripStops.values)
                    _ChoicePill(
                      key: Key('stops-${s.name}'),
                      label: StopsChips.optionLabel(l, s),
                      selected: stops == s,
                      onTap: () => wizard.update(
                        (d) => d.copyWith(stops: stops == s ? null : s),
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// « Vous faites ce trajet souvent ? » : Non / chaque semaine / toutes les
/// deux semaines / chaque mois, sur le [TripRecurrenceCubit]. Avec des étapes
/// ajoutées (récapitulatif), l'explication de l'ancien formulaire remplace les
/// puces : un voyage en plusieurs étapes n'a pas de récurrence.
class _RecurrenceBlock extends StatelessWidget {
  const _RecurrenceBlock();

  @override
  Widget build(BuildContext context) {
    if (maybeRead<TripLegsCubit>(context) == null) return _choices(context);
    return BlocBuilder<TripLegsCubit, TripLegsState>(
      buildWhen: (a, b) => a.legs.isEmpty != b.legs.isEmpty,
      builder: (context, legs) =>
          legs.legs.isEmpty ? _choices(context) : _multiLegHint(context),
    );
  }

  Widget _multiLegHint(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    return Column(
      key: const Key('recurrence-block'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l.tripSeriesCardTitle,
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: cs.onSurface,
          ),
        ),
        const SizedBox(height: DonySpacing.sm),
        Text(
          l.tripRecurrenceMultiLegHint,
          key: const Key('trip-recurrence-multileg-hint'),
          style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant),
        ),
      ],
    );
  }

  Widget _choices(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    return BlocBuilder<TripRecurrenceCubit, TripRecurrenceState>(
      builder: (context, state) {
        final cubit = context.read<TripRecurrenceCubit>();
        return Column(
          key: const Key('recurrence-block'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l.tripSeriesCardTitle,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: cs.onSurface,
              ),
            ),
            const SizedBox(height: DonySpacing.md),
            Wrap(
              spacing: DonySpacing.sm,
              runSpacing: DonySpacing.sm,
              children: [
                _ChoicePill(
                  key: const Key('trip-recurrence-none'),
                  label: l.tripWizardRecurrenceNo,
                  selected: !state.enabled,
                  onTap: () => cubit.setEnabled(false),
                ),
                for (final f in TripRecurrenceFrequency.values)
                  _ChoicePill(
                    key: Key('trip-recurrence-${f.wire}'),
                    label: TripRecurrenceCard.frequencyLabel(l, f),
                    selected:
                        state.enabled &&
                        !state.customized &&
                        state.frequency == f,
                    onTap: () {
                      cubit
                        ..setEnabled(true)
                        ..chooseFrequency(f);
                    },
                  ),
              ],
            ),
            if (state.enabled) ...[
              const SizedBox(height: DonySpacing.md),
              if (state.departureDate == null)
                Text(
                  l.tripRecurrencePickDateFirst,
                  key: const Key('trip-recurrence-pick-date-first'),
                  style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant),
                )
              else
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        l.tripRecurrenceCount(state.totalTrips),
                        key: const Key('trip-recurrence-count'),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    TextButton(
                      key: const Key('trip-recurrence-choose-dates'),
                      onPressed: () =>
                          TripRecurrenceDatesSheet.show(context, cubit),
                      child: Text(
                        l.tripRecurrenceChooseDates,
                        maxLines: 1,
                        softWrap: false,
                      ),
                    ),
                  ],
                ),
            ],
          ],
        );
      },
    );
  }
}

/// Puce de choix : choisie = `inverseSurface`, sinon surface claire. Une
/// ligne, taille du thème.
class _ChoicePill extends StatelessWidget {
  const _ChoicePill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? cs.inverseSurface : cs.surface,
        shape: StadiumBorder(
          side: BorderSide(
            color: selected ? cs.inverseSurface : cs.outlineVariant,
          ),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: kDonyMinTapTarget),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: DonySpacing.base),
              child: Center(
                widthFactor: 1,
                child: Text(
                  label,
                  maxLines: 1,
                  softWrap: false,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: selected ? cs.onInverseSurface : cs.onSurface,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
