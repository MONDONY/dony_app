import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/utils/maybe_read.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/content_categories/data/content_category_model.dart';
import 'package:dony/features/content_categories/presentation/content_category_labels.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_content_catalog_cubit.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_cubit.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_data.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_state.dart';
import 'package:dony/features/matching/presentation/widgets/create_announcement/prix_conditions_step.dart'
    show acceptedContentWithPrecision, kOtherContentLabel;
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Contenus acceptés à envoyer au serveur pour [data] (publication, tâche 11).
///
/// « Autre » est remplacé par la précision du voyageur (virgules retirées, le
/// serveur découpe sur « , »). Cet écran étant facultatif, « Autre » sans
/// précision n'est **pas** une erreur : il est simplement écarté.
List<String> acceptedContentForPublish(TripWizardData data) {
  final merged = acceptedContentWithPrecision(
    selected: data.accepted.toSet(),
    custom: const {},
    otherPrecision: data.otherPrecision,
  );
  return merged ?? data.accepted.where((c) => c != kOtherContentLabel).toList();
}

/// Écran 5 « Que prenez-vous dans votre valise ? » : contenus acceptés et
/// refusés, entièrement facultatifs (« Passer » est dans l'en-tête, « Suivant »
/// n'est jamais bloqué).
///
/// La saisie vit dans le [TripWizardCubit] du contexte. Le catalogue vient du
/// [TripWizardContentCatalogCubit] fourni par l'écran du parcours (lu une
/// fois) ; sans lui (tests), le catalogue embarqué est affiché. Seul état
/// local : le contrôleur du champ de précision de « Autre ».
class ContentStep extends StatefulWidget {
  const ContentStep({super.key});

  @override
  State<ContentStep> createState() => _ContentStepState();
}

class _ContentStepState extends State<ContentStep> {
  late final TextEditingController _precision;

  @override
  void initState() {
    super.initState();
    _precision = TextEditingController(
      text: context.read<TripWizardCubit>().state.data.otherPrecision,
    );
  }

  @override
  void dispose() {
    _precision.dispose();
    super.dispose();
  }

  List<String> _merge(List<String> catalog, List<String> extra) => [
    ...catalog,
    ...extra.where((e) => !catalog.contains(e)),
  ];

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final wizard = context.read<TripWizardCubit>();
    final catalogCubit = maybeRead<TripWizardContentCatalogCubit>(context);

    Widget body(List<String> catalog) =>
        BlocBuilder<TripWizardCubit, TripWizardState>(
          buildWhen: (a, b) => a.data != b.data,
          builder: (context, state) {
            final data = state.data;
            final acceptedChips = _merge(catalog, data.accepted);
            // « Autre » ne se refuse pas, et ce qui est accepté n'est pas
            // proposé au refus.
            final refusedChips = _merge(catalog, data.refused)
                .where((c) => c != kOtherContentLabel)
                .where((c) => !data.accepted.contains(c));
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l.tripWizardStepContentTitle,
                  style: TextStyle(
                    fontFamily: DonyTypography.fontDisplay,
                    fontSize: 32,
                    fontWeight: FontWeight.w700,
                    height: 1.15,
                    color: cs.onSurface,
                  ),
                ),
                const SizedBox(height: DonySpacing.sm),
                Text(
                  l.tripWizardContentSubtitle,
                  style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                ),
                const SizedBox(height: DonySpacing.xl),
                _SectionTitle(l.tripWizardContentAcceptedTitle),
                const SizedBox(height: DonySpacing.md),
                Wrap(
                  spacing: DonySpacing.sm,
                  runSpacing: DonySpacing.sm,
                  children: [
                    for (final label in acceptedChips)
                      _ContentChip(
                        key: Key('content-accepted-$label'),
                        label: contentCategoryDisplayName(l, label),
                        selected: data.accepted.contains(label),
                        refusal: false,
                        onTap: () => wizard.toggleAccepted(label),
                      ),
                  ],
                ),
                if (data.accepted.contains(kOtherContentLabel)) ...[
                  const SizedBox(height: DonySpacing.base),
                  DonyTextField(
                    key: const Key('content-other-precision'),
                    label: l.tripPublishOtherContentPrecisionLabel,
                    hint: l.tripPublishOtherContentPrecisionHint,
                    controller: _precision,
                    onChanged: wizard.setOtherPrecision,
                  ),
                ],
                const SizedBox(height: DonySpacing.xl),
                _SectionTitle(l.tripWizardContentRefusedTitle),
                const SizedBox(height: DonySpacing.md),
                Wrap(
                  spacing: DonySpacing.sm,
                  runSpacing: DonySpacing.sm,
                  children: [
                    for (final label in refusedChips)
                      _ContentChip(
                        key: Key('content-refused-$label'),
                        label: contentCategoryDisplayName(l, label),
                        selected: data.refused.contains(label),
                        refusal: true,
                        onTap: () => wizard.toggleRefused(label),
                      ),
                  ],
                ),
                const SizedBox(height: DonySpacing.md),
                Text(
                  l.tripWizardContentAlwaysForbidden,
                  key: const Key('content-always-forbidden'),
                  style: tt.bodySmall?.copyWith(
                    fontSize: 12,
                    color: cs.onSurfaceVariant,
                  ),
                ),
              ],
            );
          },
        );

    if (catalogCubit == null) {
      return body(fallbackCatalog.map((c) => c.label).toList());
    }
    return BlocBuilder<TripWizardContentCatalogCubit, List<String>>(
      builder: (context, catalog) => body(catalog),
    );
  }
}

/// « J'accepte » / « Je refuse », avec la mention grise « facultatif ».
class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Flexible(
          child: Text(
            text,
            style: tt.titleMedium?.copyWith(
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(width: DonySpacing.sm),
        Text(
          context.l10n.tripWizardContentOptional,
          style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
        ),
      ],
    );
  }
}

/// Pastille d'un contenu (40 de haut). Acceptée et choisie : `inverseSurface`
/// avec une coche ; refusée et choisie : `secondaryContainer` (terra50) et
/// `onSecondaryContainer` (terra700) avec l'icône d'interdiction.
class _ContentChip extends StatelessWidget {
  const _ContentChip({
    super.key,
    required this.label,
    required this.selected,
    required this.refusal,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool refusal;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final Color fill;
    final Color ink;
    if (!selected) {
      fill = cs.surfaceContainerHighest;
      ink = cs.onSurface;
    } else if (refusal) {
      fill = cs.secondaryContainer;
      ink = cs.onSecondaryContainer;
    } else {
      fill = cs.inverseSurface;
      ink = cs.onInverseSurface;
    }
    final radius = BorderRadius.circular(DonyRadius.full);
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: fill,
        borderRadius: radius,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: SizedBox(
            height: 40,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: DonySpacing.base),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (selected) ...[
                    DonyIcon(refusal ? 'ban' : 'check', size: 16, color: ink),
                    const SizedBox(width: DonySpacing.xs),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(
                        context,
                      ).textTheme.labelLarge?.copyWith(color: ink),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
