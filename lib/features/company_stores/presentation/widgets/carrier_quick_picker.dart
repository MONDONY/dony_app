import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/utils/text_search.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/company_stores/data/models/carrier_candidate_model.dart';
import 'package:dony/features/company_stores/presentation/widgets/carrier_search_sheet.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// Au plus ce nombre de porteurs récents sont proposés en puces.
const int kCarrierRecentMax = 2;

/// Une équipe de cette taille ou moins tient en puces : pas de recherche.
const int kCarrierChipsOnlyMax = 3;

/// Clé de comparaison d'une ville : ce qui précède la virgule (« Paris, France »
/// et « paris » sont la même ville), sans casse ni accents.
String _cityKey(String city) => normalizeSearch(city.split(',').first.trim());

/// Porteurs des derniers trajets de la même route, le plus récent d'abord,
/// sans doublon, au plus [max].
///
/// « Même route » : mêmes villes de départ et d'arrivée, dans ce sens. Un
/// trajet sans porteur choisi (la société transporte elle-même) n'ajoute rien.
/// « Plus récent » se lit sur la date de départ du trajet.
List<String> recentCarrierIds(
  List<AnnouncementModel> myTrips, {
  required String departureCity,
  required String arrivalCity,
  int max = kCarrierRecentMax,
}) {
  final from = _cityKey(departureCity);
  final to = _cityKey(arrivalCity);
  if (from.isEmpty || to.isEmpty) return const [];
  final sameRoute =
      myTrips
          .where(
            (t) =>
                t.carrier != null &&
                _cityKey(t.departureCity) == from &&
                _cityKey(t.arrivalCity) == to,
          )
          .toList()
        ..sort((a, b) => b.departureDate.compareTo(a.departureDate));
  final ids = <String>[];
  for (final trip in sameRoute) {
    final id = trip.carrier!.id;
    if (!ids.contains(id)) ids.add(id);
    if (ids.length >= max) break;
  }
  return ids;
}

/// « Qui fait ce voyage ? » : puces « La société » (aucun porteur), les
/// derniers porteurs de la route, puis « Toute l'équipe (N) » qui ouvre la
/// recherche dans [CarrierSearchSheet].
///
/// Une équipe de [kCarrierChipsOnlyMax] personnes ou moins est montrée en
/// entier, sans recherche. Le choix ([selectedId], `null` = la société) vit
/// chez l'appelant ; ce widget ne garde aucun état.
class CarrierQuickPicker extends StatelessWidget {
  const CarrierQuickPicker({
    super.key,
    required this.candidates,
    required this.recentIds,
    required this.selectedId,
    required this.onChanged,
    this.routeLabel,
  });

  final List<CarrierCandidateModel> candidates;

  /// Porteurs récents de la route, du plus récent au plus ancien.
  final List<String> recentIds;

  /// Porteur choisi ; `null` = « La société ».
  final String? selectedId;
  final ValueChanged<String?> onChanged;

  /// « Paris → Dakar », pour la section « Récents » de la feuille.
  final String? routeLabel;

  /// Les personnes à montrer en puces, dans un ordre qui ne bouge pas quand
  /// on choisit : les récents, puis (petite équipe) le reste de l'équipe dans
  /// son ordre. Grande équipe : un porteur choisi hors des récents prend la
  /// dernière place des puces.
  List<CarrierCandidateModel> _chipPeople() {
    final byId = {for (final c in candidates) c.id: c};
    final people = <CarrierCandidateModel>[];
    void add(String id) {
      final c = byId[id];
      if (c != null && !people.contains(c)) people.add(c);
    }

    recentIds.forEach(add);
    if (candidates.length <= kCarrierChipsOnlyMax) {
      candidates.map((c) => c.id).forEach(add);
      return people;
    }
    final shown = people.take(kCarrierRecentMax).toList();
    final chosen = selectedId == null ? null : byId[selectedId];
    if (chosen != null && !shown.contains(chosen)) {
      if (shown.length < kCarrierRecentMax) {
        shown.add(chosen);
      } else {
        shown[kCarrierRecentMax - 1] = chosen;
      }
    }
    return shown;
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final showTeamChip = candidates.length > kCarrierChipsOnlyMax;
    return Wrap(
      spacing: DonySpacing.sm,
      runSpacing: DonySpacing.sm,
      children: [
        DonyChip(
          key: const Key('carrier-chip-company'),
          label: l.tripWizardCarrierCompany,
          selected: selectedId == null,
          singleLine: true,
          onTap: () => onChanged(null),
        ),
        for (final c in _chipPeople())
          DonyChip(
            key: Key('carrier-chip-${c.id}'),
            label: c.name,
            selected: selectedId == c.id,
            singleLine: true,
            onTap: () => onChanged(c.id),
          ),
        if (showTeamChip)
          _TeamChip(
            label: l.tripWizardCarrierTeam(candidates.length),
            onTap: () => unawaited(_openSheet(context)),
          ),
      ],
    );
  }

  Future<void> _openSheet(BuildContext context) async {
    final result = await CarrierSearchSheet.show(
      context,
      candidates: candidates,
      recentIds: recentIds,
      selectedId: selectedId,
      routeLabel: routeLabel,
    );
    if (result != null) onChanged(result.carrierId);
  }
}

/// Dernière puce, bleu clair, avec la loupe : elle ouvre la recherche.
class _TeamChip extends StatelessWidget {
  const _TeamChip({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      label: label,
      child: ExcludeSemantics(
        child: GestureDetector(
          key: const Key('carrier-chip-team'),
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: cs.primaryContainer,
                borderRadius: BorderRadius.circular(DonyRadius.full),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: DonySpacing.base,
                  vertical: 10,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DonyIcon('search', size: 16, color: cs.primary),
                    const SizedBox(width: DonySpacing.xs),
                    Text(
                      label,
                      maxLines: 1,
                      softWrap: false,
                      style: tt.labelMedium?.copyWith(
                        color: cs.primary,
                        letterSpacing: 0,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
