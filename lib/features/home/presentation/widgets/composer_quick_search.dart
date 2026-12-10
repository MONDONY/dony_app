import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/city/data/city_model.dart';
import 'package:dony/features/home/bloc/composer_quick_search_cubit.dart';
import 'package:dony/features/home/data/people_search_repository.dart';
import 'package:dony/features/home/data/search_recents_store.dart';
import 'package:dony/features/home/domain/search_mode.dart';
import 'package:dony/features/home/presentation/widgets/search_section_label.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

/// Destinations du moment de l'écran de recherche : les arrivées les plus
/// demandées, en un toucher (noms de villes, identiques dans les deux
/// langues).
const kComposerDestinations = ['Dakar', 'Abidjan', 'Bamako', 'Douala'];

/// Champ unique en tête de l'écran de recherche du nouvel accueil. Tant
/// qu'il est vide, l'écran garde ses blocs (et « Récemment » au-dessus) ;
/// pendant la frappe, ses suggestions remplacent les blocs.
class ComposerQuickSearchField extends StatefulWidget {
  const ComposerQuickSearchField({super.key});

  @override
  State<ComposerQuickSearchField> createState() =>
      _ComposerQuickSearchFieldState();
}

class _ComposerQuickSearchFieldState extends State<ComposerQuickSearchField> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _clear() {
    _controller.clear();
    context.read<ComposerQuickSearchCubit>().queryChanged('');
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final mode = context.read<ComposerQuickSearchCubit>().mode;
    // Requête vidée ailleurs (ville choisie) : le champ suit.
    return BlocListener<ComposerQuickSearchCubit, ComposerQuickSearchState>(
      listenWhen: (a, b) => a.query.isNotEmpty && b.query.isEmpty,
      listener: (_, _) {
        if (_controller.text.isNotEmpty) _controller.clear();
      },
      // Masqué dans les enregistrements de session : on peut y taper un nom.
      child: DonyReplayMask(
        child: TextField(
          key: const Key('composer-quick-field'),
          controller: _controller,
          textInputAction: TextInputAction.search,
          onChanged: context.read<ComposerQuickSearchCubit>().queryChanged,
          decoration: InputDecoration(
            hintText: mode.isTrips
                ? l.composerQuickHintTrips
                : l.composerQuickHintParcels,
            prefixIcon: Padding(
              padding: const EdgeInsets.all(DonySpacing.md),
              child: DonyIcon('search', size: 20, color: cs.primary),
            ),
            suffixIcon:
                BlocSelector<
                  ComposerQuickSearchCubit,
                  ComposerQuickSearchState,
                  bool
                >(
                  selector: (s) => s.active,
                  builder: (context, active) => active
                      ? IconButton(
                          key: const Key('composer-quick-clear'),
                          tooltip: l.composerQuickClear,
                          onPressed: _clear,
                          icon: DonyIcon('x', size: 18, color: cs.onSurface),
                        )
                      : const SizedBox.shrink(),
                ),
          ),
        ),
      ),
    );
  }
}

/// Raccourcis « Récemment » (champ vide) : recherches de villes déjà faites
/// et personnes déjà ouvertes, du mode affiché.
class ComposerRecents extends StatelessWidget {
  const ComposerRecents({super.key, required this.onCorridor});

  /// Recherche de villes reprise : l'écran pose les deux villes.
  final ValueChanged<SearchRecent> onCorridor;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ComposerQuickSearchCubit, ComposerQuickSearchState>(
      buildWhen: (a, b) => a.recents != b.recents || a.active != b.active,
      builder: (context, state) {
        if (state.active || state.recents.isEmpty) {
          return const SizedBox.shrink();
        }
        final cubit = context.read<ComposerQuickSearchCubit>();
        return Column(
          key: const Key('composer-recents'),
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SearchSectionLabel(context.l10n.composerRecentTitle),
            Wrap(
              spacing: DonySpacing.sm,
              runSpacing: DonySpacing.sm,
              children: [
                for (final r in state.recents)
                  ActionChip(
                    avatar: DonyIcon(r.isPerson ? 'user' : 'history', size: 16),
                    label: Text(
                      r.isPerson ? r.personName! : _corridorLabel(r),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    onPressed: () {
                      cubit.recentTapped(r);
                      if (r.isPerson) {
                        _openPerson(context, cubit.mode, r.personId!);
                      } else {
                        onCorridor(r);
                      }
                    },
                  ),
              ],
            ),
          ],
        );
      },
    );
  }

  static String _corridorLabel(SearchRecent r) =>
      [?r.departureCity, ?r.arrivalCity].join(' → ');
}

/// Destinations du moment, sous les champs de villes : pose l'arrivée.
class ComposerDestinations extends StatelessWidget {
  const ComposerDestinations({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final String? selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: DonySpacing.sm),
      child: Wrap(
        key: const Key('composer-destinations'),
        spacing: DonySpacing.sm,
        runSpacing: DonySpacing.sm,
        children: [
          for (final city in kComposerDestinations)
            ChoiceChip(
              label: Text(city),
              selected: selected == city,
              onSelected: (_) {
                context.read<ComposerQuickSearchCubit>().destinationTapped();
                onSelected(city);
              },
            ),
        ],
      ),
    );
  }
}

/// Suggestions pendant la frappe : numéro de colis, personnes, villes.
class ComposerQuickResults extends StatelessWidget {
  const ComposerQuickResults({super.key, required this.onCity});

  /// Ville touchée : l'écran la pose (arrivée, ou départ s'il manque).
  final ValueChanged<CityModel> onCity;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return BlocBuilder<ComposerQuickSearchCubit, ComposerQuickSearchState>(
      builder: (context, state) {
        final cubit = context.read<ComposerQuickSearchCubit>();
        final number = state.trackingNumber;
        final children = <Widget>[
          if (number != null)
            _Row(
              key: const Key('composer-quick-track'),
              icon: 'package-search',
              title: l.composerQuickTrack(number),
              onTap: () {
                cubit.resultTapped('tracking');
                context.go(
                  Uri(
                    path: '/tracking',
                    queryParameters: {'mode': 'suivre', 'number': number},
                  ).toString(),
                );
              },
            ),
          if (state.people.isNotEmpty) ...[
            SearchSectionLabel(
              cubit.mode.isTrips
                  ? l.composerQuickTravelers
                  : l.composerQuickSenders,
            ),
            for (final p in state.people) _PersonTile(person: p),
          ],
          if (state.cities.isNotEmpty) ...[
            SearchSectionLabel(l.composerQuickCities),
            for (final c in state.cities)
              _Row(
                key: Key('composer-quick-city-${c.name}'),
                icon: 'map-pin',
                title: c.name,
                subtitle: c.countryName,
                onTap: () {
                  cubit.resultTapped('city');
                  onCity(c);
                },
              ),
          ],
        ];
        if (children.isEmpty) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: DonySpacing.xl),
            child: state.loading
                ? const Center(child: CircularProgressIndicator())
                : Text(
                    state.query.length < PeopleSearchRepository.minQueryLength
                        ? ''
                        : l.composerQuickNoResult(state.query),
                    textAlign: TextAlign.center,
                    style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                  ),
          );
        }
        return Column(
          key: const Key('composer-quick-results'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        );
      },
    );
  }
}

class _PersonTile extends StatelessWidget {
  const _PersonTile({required this.person});

  final PersonHit person;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final cubit = context.read<ComposerQuickSearchCubit>();
    final trips = cubit.mode.isTrips;
    final rating = person.rating;
    final sub = [
      if (rating != null && person.ratingCount > 0)
        '★ ${rating.toStringAsFixed(1)}',
      trips
          ? l.composerQuickTravelerListings(person.listingCount)
          : l.composerQuickSenderListings(person.listingCount),
    ].join(' · ');
    return Padding(
      padding: const EdgeInsets.only(bottom: DonySpacing.sm),
      child: DonyCard(
        padding: const EdgeInsets.all(DonySpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            InkWell(
              key: Key('composer-quick-person-${person.id}'),
              borderRadius: BorderRadius.circular(DonyRadius.md),
              onTap: () {
                cubit
                  ..resultTapped('person')
                  ..rememberPerson(person);
                if (trips) {
                  _openPerson(context, cubit.mode, person.id);
                } else if (person.listings.isNotEmpty) {
                  _openListing(context, cubit.mode, person.listings.first.id);
                }
              },
              child: Row(
                children: [
                  DonyAvatar(
                    name: person.displayName,
                    imageUrl: person.avatarUrl,
                    size: DonyAvatarSize.sm,
                    verified: person.kycVerified,
                    gpPro: person.gpPro,
                  ),
                  const SizedBox(width: DonySpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          person.displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: tt.titleMedium,
                        ),
                        Text(
                          sub,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: tt.bodySmall?.copyWith(
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  DonyIcon(
                    'chevron-right',
                    size: 18,
                    color: cs.onSurfaceVariant,
                  ),
                ],
              ),
            ),
            if (person.listings.isNotEmpty) ...[
              const SizedBox(height: DonySpacing.sm),
              Wrap(
                spacing: DonySpacing.sm,
                runSpacing: DonySpacing.sm,
                children: [
                  for (final listing in person.listings.take(3))
                    ActionChip(
                      key: Key('composer-quick-listing-${listing.id}'),
                      label: Text(_listingLabel(context, listing)),
                      onPressed: () {
                        cubit
                          ..resultTapped('listing')
                          ..rememberPerson(person);
                        _openListing(context, cubit.mode, listing.id);
                      },
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  static String _listingLabel(BuildContext context, PersonListing listing) {
    final date = listing.date;
    final when = date == null
        ? context.l10n.composerQuickFlexibleDate
        : DateFormat.MMMd(context.l10n.localeName).format(date);
    return '${listing.departureCity} → ${listing.arrivalCity} · $when';
  }
}

class _Row extends StatelessWidget {
  const _Row({
    super.key,
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle,
  });

  final String icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: DonyIcon(icon, size: 20, color: cs.primary),
      title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: subtitle == null ? null : Text(subtitle!),
      onTap: onTap,
    );
  }
}

/// Voyageur : son profil, qui montre ses départs. Auteur d'une demande : pas
/// de profil public dédié, on ouvre sa demande la plus proche.
void _openPerson(BuildContext context, SearchMode mode, String id) {
  if (mode.isTrips) unawaited(context.push<Object?>('/travelers/$id'));
}

/// Un trajet (`/traveler/:announcementId`) ou une demande d'envoi
/// (`/package-requests/:id/public`).
void _openListing(BuildContext context, SearchMode mode, String id) {
  unawaited(
    context.push<Object?>(
      mode.isTrips ? '/traveler/$id' : '/package-requests/$id/public',
    ),
  );
}
