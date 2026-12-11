import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/company_stores/bloc/store_form_cubit.dart';
import 'package:dony/features/company_stores/bloc/store_hours_draft.dart';
import 'package:dony/features/company_stores/data/models/store_hours_model.dart';
import 'package:dony/features/company_stores/presentation/store_labels.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Horaires d'un magasin (maquette 3) : les jours d'ouverture en grosses
/// puces, puis les heures. Par défaut les mêmes heures pour tous les jours
/// ouverts ; l'interrupteur « Mêmes horaires tous les jours » coupé, chaque
/// jour ouvert a sa carte. Jusqu'à trois plages par jour (pause de midi).
///
/// Les erreurs s'affichent en clair après un premier « Enregistrer ».
class OpeningHoursEditor extends StatelessWidget {
  const OpeningHoursEditor({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return BlocBuilder<StoreFormCubit, StoreFormState>(
      buildWhen: (p, c) => p.hours != c.hours || p.showErrors != c.showErrors,
      builder: (context, state) {
        final cubit = context.read<StoreFormCubit>();
        final hours = state.hours;
        final issues = state.showErrors
            ? state.hoursIssues
            : const <HoursIssue>[];
        final title = tt.bodyLarge?.copyWith(fontWeight: FontWeight.w700);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l.storeHoursDaysTitle, style: title),
            const SizedBox(height: DonySpacing.sm),
            Wrap(
              spacing: DonySpacing.sm,
              runSpacing: DonySpacing.sm,
              children: [
                for (final day in StoreHoursModel.dayKeys)
                  _DayChip(
                    key: ValueKey('store-day-$day'),
                    label: storeDayShort(l, day),
                    semanticsLabel: storeDayTitle(l, day),
                    selected: hours.isOpen(day),
                    onTap: () => cubit.dayToggled(day),
                  ),
              ],
            ),
            _IssueText(issues: issues, kind: HoursIssueKind.noOpenDay),
            const SizedBox(height: DonySpacing.base),
            SwitchListTile(
              value: hours.sameEveryDay,
              onChanged: cubit.sameHoursChanged,
              tileColor: cs.primary.withValues(alpha: 0.06),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(DonyRadius.card),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: DonySpacing.base,
              ),
              title: Text(l.storeHoursSameEveryDay, style: tt.bodyLarge),
            ),
            const SizedBox(height: DonySpacing.base),
            if (hours.sameEveryDay) ...[
              Text(l.storeHoursTimesTitle, style: title),
              const SizedBox(height: DonySpacing.sm),
              _RangesBlock(
                day: null,
                ranges: hours.common,
                canAdd: hours.canAddRange(),
                issues: issues.where((i) => i.day == null).toList(),
              ),
            ] else
              for (final day in hours.orderedOpenDays) ...[
                _DayCard(
                  title: storeDayTitle(l, day),
                  child: _RangesBlock(
                    day: day,
                    ranges: hours.rangesFor(day),
                    canAdd: hours.canAddRange(day: day),
                    issues: issues.where((i) => i.day == day).toList(),
                  ),
                ),
                const SizedBox(height: DonySpacing.md),
              ],
          ],
        );
      },
    );
  }
}

/// Jour d'ouverture à toucher (maquette 3) : pastille de 44 px de haut,
/// texte à 14 px. Sélection portée par la couleur ET annoncée au lecteur
/// d'écran (`selected`), avec le nom complet du jour.
class _DayChip extends StatelessWidget {
  const _DayChip({
    super.key,
    required this.label,
    required this.semanticsLabel,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String semanticsLabel;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      selected: selected,
      label: semanticsLabel,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: DonyDuration.micro,
          curve: DonyCurve.easeOut,
          constraints: const BoxConstraints(
            minHeight: kDonyMinTapTarget,
            minWidth: kDonyMinTapTarget,
          ),
          padding: const EdgeInsets.symmetric(horizontal: DonySpacing.md),
          // Forme du filtre commun (nouveau style lot 3b) : choisi en bleu
          // nuit, sinon gris clair, sans contour.
          decoration: BoxDecoration(
            color: selected ? cs.inverseSurface : cs.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(DonyRadius.full),
            border: context.a11y.highContrast && !selected
                ? Border.all(color: cs.outline, width: 1.5)
                : null,
          ),
          // Center à facteur 1 : centre le libellé dans les 44 de haut sans
          // étirer la puce dans sa rangée (ce que ferait `alignment`).
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: Text(
              label,
              maxLines: 1,
              softWrap: false,
              style: tt.labelLarge?.copyWith(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: selected ? cs.onInverseSurface : cs.onSurface,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DayCard extends StatelessWidget {
  const _DayCard({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DonyCard(
      padding: const EdgeInsets.all(DonySpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: Theme.of(
              context,
            ).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: DonySpacing.sm),
          child,
        ],
      ),
    );
  }
}

/// Plages d'un jour (ou des jours communs quand [day] est nul).
class _RangesBlock extends StatelessWidget {
  const _RangesBlock({
    required this.day,
    required this.ranges,
    required this.canAdd,
    required this.issues,
  });

  final String? day;
  final List<HoursRange> ranges;
  final bool canAdd;
  final List<HoursIssue> issues;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cubit = context.read<StoreFormCubit>();
    final removable = ranges.length > 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < ranges.length; i++) ...[
          if (i > 0) const SizedBox(height: DonySpacing.sm),
          Row(
            children: [
              Expanded(
                child: _TimeTile(
                  label: l.storeHoursOpensAt,
                  minutes: ranges[i].open,
                  isClose: false,
                  onPicked: (m) =>
                      cubit.rangeChanged(day: day, index: i, open: m),
                ),
              ),
              const SizedBox(width: DonySpacing.sm),
              Expanded(
                child: _TimeTile(
                  label: l.storeHoursClosesAt,
                  minutes: ranges[i].close,
                  isClose: true,
                  onPicked: (m) =>
                      cubit.rangeChanged(day: day, index: i, close: m),
                ),
              ),
              if (removable)
                IconButton(
                  tooltip: l.storeHoursRemoveRange,
                  onPressed: () => cubit.rangeRemoved(day: day, index: i),
                  icon: DonyIcon(
                    'x',
                    size: 20,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
            ],
          ),
        ],
        for (final kind in const [
          HoursIssueKind.openNotBeforeClose,
          HoursIssueKind.overlap,
          HoursIssueKind.tooManyRanges,
        ])
          _IssueText(issues: issues, kind: kind),
        if (canAdd)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => cubit.rangeAdded(day: day),
              style: TextButton.styleFrom(
                minimumSize: const Size(0, kDonyMinTapTarget),
              ),
              icon: const DonyIcon('plus', size: 18),
              label: Text(
                l.storeHoursAddRange,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
      ],
    );
  }
}

/// Une heure à toucher : ouvre le sélecteur d'heure. Une fermeture à 00:00
/// est minuit, fin de la journée.
class _TimeTile extends StatelessWidget {
  const _TimeTile({
    required this.label,
    required this.minutes,
    required this.isClose,
    required this.onPicked,
  });

  final String label;
  final int minutes;
  final bool isClose;
  final ValueChanged<int> onPicked;

  Future<void> _pick(BuildContext context) async {
    final m = minutes % kEndOfDay;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: m ~/ 60, minute: m % 60),
      helpText: label,
    );
    if (picked == null) return;
    final value = picked.hour * 60 + picked.minute;
    onPicked(isClose && value == 0 ? kEndOfDay : value);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return DonyTextField.tappable(
      label: label,
      value: storeTimeLabel(context.l10n, minutes),
      trailing: DonyIcon('chevron-right', size: 18, color: cs.onSurfaceVariant),
      onTap: () => unawaited(_pick(context)),
    );
  }
}

/// Message d'erreur des horaires, en clair, à 14 px.
class _IssueText extends StatelessWidget {
  const _IssueText({required this.issues, required this.kind});

  final List<HoursIssue> issues;
  final HoursIssueKind kind;

  @override
  Widget build(BuildContext context) {
    if (!issues.any((i) => i.kind == kind)) return const SizedBox.shrink();
    final l = context.l10n;
    final message = switch (kind) {
      HoursIssueKind.noOpenDay => l.storeHoursNoOpenDay,
      HoursIssueKind.openNotBeforeClose => l.storeHoursOpenBeforeClose,
      HoursIssueKind.overlap => l.storeHoursOverlap,
      HoursIssueKind.tooManyRanges => l.storeHoursTooMany,
    };
    return StoreFormErrorText(message);
  }
}

/// Erreur sous un contrôle qui n'est pas un champ texte (adresse, horaires),
/// à 14 px, annoncée par le lecteur d'écran.
class StoreFormErrorText extends StatelessWidget {
  const StoreFormErrorText(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Semantics(
      liveRegion: true,
      child: Padding(
        padding: const EdgeInsets.only(
          top: DonySpacing.xs,
          left: DonySpacing.xs,
          bottom: DonySpacing.xs,
        ),
        child: Text(
          message,
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(color: cs.error),
        ),
      ),
    );
  }
}
