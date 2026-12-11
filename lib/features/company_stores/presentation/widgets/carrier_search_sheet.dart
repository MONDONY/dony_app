import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/utils/text_search.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/company_stores/data/models/carrier_candidate_model.dart';
import 'package:dony/features/company_stores/presentation/widgets/carrier_picker_sheet.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// Personnes de [candidates] dont le nom ou l'identifiant contient [query],
/// sans tenir compte de la casse ni des accents (« eleonore » trouve
/// « Éléonore »). Un `@` de tête est ignoré. Requête vide : tout le monde.
List<CarrierCandidateModel> filterCarrierCandidates(
  List<CarrierCandidateModel> candidates,
  String query,
) {
  final q = normalizeSearch(query.trim()).replaceFirst(RegExp(r'^@'), '');
  if (q.isEmpty) return candidates;
  return candidates
      .where(
        (c) =>
            normalizeSearch(c.name).contains(q) ||
            normalizeSearch(c.username).contains(q),
      )
      .toList();
}

/// Prénom abrégé pour un libellé de bouton qui tient sur une ligne.
String shortCarrierName(String name, {int max = 14}) =>
    name.length <= max ? name : '${name.substring(0, max - 1).trimRight()}…';

/// Choix fait dans [CarrierSearchSheet]. [carrierId] `null` = « La société »
/// (aucun voyageur) : le `null` du `Future` de la feuille, lui, veut dire
/// « fermée sans choix ».
class CarrierSheetResult {
  const CarrierSheetResult(this.carrierId);

  final String? carrierId;
}

/// Feuille « Qui fait ce voyage ? » des grandes équipes : recherche, récents
/// de la route, puis toute l'équipe par ordre alphabétique. Le bouton
/// « Choisir {nom} » est collé en bas (`stickyBottom`).
///
/// Rend un [CarrierSheetResult] (la personne choisie, ou « La société »), ou
/// `null` si la feuille est fermée sans choix.
abstract final class CarrierSearchSheet {
  static Future<CarrierSheetResult?> show(
    BuildContext context, {
    required List<CarrierCandidateModel> candidates,
    required List<String> recentIds,
    String? selectedId,
    String? routeLabel,
  }) {
    // Part du choix en cours (`null` = La société). Écrit par les seuls gestes
    // de l'utilisateur : libéré à la fermeture.
    final selection = ValueNotifier<String?>(selectedId);
    return DonyBottomSheet.show<CarrierSheetResult>(
      context,
      title: context.l10n.tripWizardCarrierTitle,
      analyticsName: 'trip-create/carrier',
      stickyBottom: _ChooseButton(selection: selection, candidates: candidates),
      child: _SearchBody(
        candidates: candidates,
        recentIds: recentIds,
        routeLabel: routeLabel,
        selection: selection,
      ),
    ).whenComplete(selection.dispose);
  }
}

class _ChooseButton extends StatelessWidget {
  const _ChooseButton({required this.selection, required this.candidates});

  final ValueNotifier<String?> selection;
  final List<CarrierCandidateModel> candidates;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return ValueListenableBuilder<String?>(
      valueListenable: selection,
      builder: (context, id, _) {
        final chosen = candidates.where((c) => c.id == id).firstOrNull;
        return DonyButton(
          key: const Key('carrier-sheet-choose'),
          label: l.tripWizardCarrierChoose(
            shortCarrierName(chosen?.name ?? l.tripWizardCarrierCompany),
          ),
          onPressed: () =>
              Navigator.of(context).pop(CarrierSheetResult(chosen?.id)),
        );
      },
    );
  }
}

class _SearchBody extends StatefulWidget {
  const _SearchBody({
    required this.candidates,
    required this.recentIds,
    required this.routeLabel,
    required this.selection,
  });

  final List<CarrierCandidateModel> candidates;
  final List<String> recentIds;
  final String? routeLabel;
  final ValueNotifier<String?> selection;

  @override
  State<_SearchBody> createState() => _SearchBodyState();
}

class _SearchBodyState extends State<_SearchBody> {
  // Le contrôleur vit ici : la feuille reste affichée pendant son animation
  // de sortie, un contrôleur disposé plus tôt ferait planter la frame.
  final _search = TextEditingController();

  late final List<CarrierCandidateModel> _sorted = [
    ...widget.candidates,
  ]..sort((a, b) => normalizeSearch(a.name).compareTo(normalizeSearch(b.name)));

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DonySearchField(
          key: const Key('carrier-sheet-search'),
          controller: _search,
          autofocus: true,
          hint: l.tripWizardCarrierSearchHint,
        ),
        const SizedBox(height: DonySpacing.base),
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: _search,
          builder: (context, value, _) => _results(context, value.text),
        ),
      ],
    );
  }

  Widget _results(BuildContext context, String query) {
    final l = context.l10n;
    final searching = query.trim().isNotEmpty;
    final team = filterCarrierCandidates(_sorted, query);
    final byId = {for (final c in widget.candidates) c.id: c};
    final recents = searching
        ? const <CarrierCandidateModel>[]
        : [
            for (final id in widget.recentIds)
              if (byId[id] != null) byId[id]!,
          ];
    final route = widget.routeLabel;
    return ValueListenableBuilder<String?>(
      valueListenable: widget.selection,
      builder: (context, selectedId, _) {
        Widget row(CarrierCandidateModel c, String keyPrefix) => _CarrierRow(
          key: Key('$keyPrefix-${c.id}'),
          name: c.name,
          subtitle: c.username.isNotEmpty && c.name != '@${c.username}'
              ? '@${c.username}'
              : null,
          leading: CarrierAvatar(initials: c.initials),
          selected: c.id == selectedId,
          onTap: () => widget.selection.value = c.id,
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // « La société » ouvre les récents : elle reste un choix valable
            // tant qu'on ne cherche personne.
            if (!searching) ...[
              _SectionTitle(
                route == null || route.isEmpty
                    ? l.tripWizardCarrierRecentPlain
                    : l.tripWizardCarrierRecent(route),
              ),
              _CarrierRow(
                key: const Key('carrier-recent-company'),
                name: l.tripWizardCarrierCompany,
                leading: const _CompanyAvatar(),
                selected: selectedId == null,
                onTap: () => widget.selection.value = null,
              ),
              for (final c in recents) row(c, 'carrier-recent'),
              const SizedBox(height: DonySpacing.base),
            ],
            if (team.isEmpty)
              Padding(
                key: const Key('carrier-sheet-empty'),
                padding: const EdgeInsets.symmetric(vertical: DonySpacing.base),
                child: Text(
                  l.tripWizardCarrierNoResult(query.trim()),
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              )
            else ...[
              _SectionTitle(l.tripWizardCarrierTeamSection(team.length)),
              for (final c in team) row(c, 'carrier-row'),
            ],
          ],
        );
      },
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: DonySpacing.xs),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: cs.onSurfaceVariant,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// Pastille de « La société » : ni initiales ni photo, une icône d'équipe.
class _CompanyAvatar extends StatelessWidget {
  const _CompanyAvatar();

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ExcludeSemantics(
      child: Container(
        width: 40,
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: cs.surfaceContainerHighest,
          shape: BoxShape.circle,
        ),
        child: DonyIcon('users', size: 20, color: cs.onSurfaceVariant),
      ),
    );
  }
}

class _CarrierRow extends StatelessWidget {
  const _CarrierRow({
    super.key,
    required this.name,
    required this.leading,
    required this.selected,
    required this.onTap,
    this.subtitle,
  });

  final String name;
  final String? subtitle;
  final Widget leading;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final subtitle = this.subtitle;
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(DonyRadius.md),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: kDonyMinTapTarget),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: DonySpacing.xs),
            child: Row(
              children: [
                leading,
                const SizedBox(width: DonySpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: tt.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (subtitle != null)
                        Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: tt.bodySmall?.copyWith(
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
                if (selected) DonyIcon('check', size: 20, color: cs.primary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
