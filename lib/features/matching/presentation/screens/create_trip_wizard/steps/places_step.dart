import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/services/address_autocomplete_service.dart';
import 'package:dony/core/utils/maybe_read.dart';
import 'package:dony/core/utils/reveal_in_scrollable.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/company_stores/bloc/trip_stores_cubit.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_address_search_cubit.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_address_suggestions_cubit.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_cubit.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_data.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_state.dart';
import 'package:dony/features/matching/data/models/address_data.dart';
import 'package:dony/features/matching/data/models/address_suggestion.dart';
import 'package:dony/features/matching/data/models/store_address_data.dart';
import 'package:dony/features/matching/presentation/widgets/current_location_flow.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Écrans 3 et 4 du parcours, un par ville. [TripAddressSide.pickup] : « Où
/// vous remet-on les colis ? », dans la ville de départ.
/// [TripAddressSide.delivery] : « Où récupère-t-on les colis ? », dans la
/// ville d'arrivée, suivi des modalités de remise en texte libre
/// (« Comment vous remettre le colis ? », facultatif).
///
/// L'écran montre d'abord, pour une société, ses magasins de la ville
/// ([TripStoresCubit]), puis les adresses déjà utilisées dans cette ville
/// ([TripAddressSuggestionsCubit]). La première est déjà choisie à
/// l'ouverture de l'écran. Sans carte, un champ de recherche tient la place
/// directement sur l'écran.
///
/// La saisie vit dans le [TripWizardCubit] du contexte. Les deux autres
/// cubits sont facultatifs : sans eux (tests, lecture impossible) l'écran ne
/// propose que la recherche. Les contrôleurs et nœuds de focus appartiennent
/// à ce `State`, qui les libère dans `dispose`.
class PlacesStep extends StatefulWidget {
  const PlacesStep({
    super.key,
    required this.side,
    @visibleForTesting this.autocompleteService,
  });

  /// Côté de l'écran : remise au départ ou retrait à l'arrivée.
  final TripAddressSide side;

  /// Service de recherche d'adresses ; `GetIt` quand il est absent.
  final AddressAutocompleteService? autocompleteService;

  @override
  State<PlacesStep> createState() => _PlacesStepState();
}

class _PlacesStepState extends State<PlacesStep> {
  /// Modalités de remise : écran de l'arrivée seulement.
  TextEditingController? _notes;
  final _focus = FocusNode();

  /// « Autre adresse » touché : la recherche s'ouvre sous les cartes. Écrit
  /// par un geste seulement.
  final _searchOpen = ValueNotifier<bool>(false);

  /// « Ma position » est en cours de lecture.
  final _locating = ValueNotifier<bool>(false);

  TripWizardCubit get _wizard => context.read<TripWizardCubit>();

  bool get _isPickup => widget.side == TripAddressSide.pickup;

  TripStoreSide get _storeSide =>
      _isPickup ? TripStoreSide.departure : TripStoreSide.arrival;

  AddressAutocompleteService get _service =>
      widget.autocompleteService ?? getIt<AddressAutocompleteService>();

  @override
  void initState() {
    super.initState();
    if (!_isPickup) {
      _notes = TextEditingController(
        text: context.read<TripWizardCubit>().state.data.description,
      );
    }
    maybeRead<TripAddressSuggestionsCubit>(context)?.load();
    // Après l'image : choisir une adresse émet vers un parent qui se
    // reconstruit.
    WidgetsBinding.instance.addPostFrameCallback((_) => _preselect());
  }

  @override
  void dispose() {
    _notes?.dispose();
    _focus.dispose();
    _searchOpen.dispose();
    _locating.dispose();
    super.dispose();
  }

  String? _cityOf(TripWizardData data) =>
      _isPickup ? data.departureCity : data.arrivalCity;

  AddressData? _addressOf(TripWizardData data) =>
      _isPickup ? data.pickup : data.delivery;

  List<AddressOption> _options(TripWizardState wizard) {
    final suggestions = maybeRead<TripAddressSuggestionsCubit>(context);
    if (suggestions == null) return const [];
    final stores = maybeRead<TripStoresCubit>(context)?.state.stores;
    return suggestions.optionsFor(
      city: _cityOf(wizard.data) ?? '',
      side: widget.side,
      stores: wizard.isCompany ? (stores ?? const []) : const [],
    );
  }

  /// Sans adresse, l'écran prend sa première carte, sans jamais écraser un
  /// choix. Plusieurs magasins dans la ville : aucun n'est choisi d'office,
  /// c'est à la société de désigner le bon. Un côté dont le serveur a figé
  /// le magasin ne change plus : rien n'y est choisi d'office, sous peine
  /// d'un nouveau refus à la publication.
  void _preselect() {
    if (!mounted) return;
    final suggestions = maybeRead<TripAddressSuggestionsCubit>(context);
    if (suggestions == null || !suggestions.state.loaded) return;
    final stores = maybeRead<TripStoresCubit>(context);
    if (stores != null && !stores.state.loaded) return;
    if (stores?.state.lockedFor(_storeSide) ?? false) return;
    final wizard = _wizard.state;
    if (_addressOf(wizard.data) != null) return;
    final options = _options(wizard);
    if (options.isEmpty) return;
    final head = options.first;
    final severalStores =
        options.where((o) => o.source == AddressOptionSource.store).length > 1;
    if (head.source == AddressOptionSource.store && severalStores) return;
    // Choix d'office : un brouillon repris n'en devient pas « modifié ».
    _wizard.adjust(
      (d) => _isPickup
          ? d.copyWith(pickup: d.pickup ?? head.address)
          : d.copyWith(delivery: d.delivery ?? head.address),
    );
  }

  /// Une adresse vient d'être choisie (carte, position ou recherche) :
  /// saisie, mesure, et la recherche se referme.
  void _choose(AddressData address, TripAddressChoice choice) {
    final current = _addressOf(_wizard.state.data);
    _wizard.update(
      (d) => _isPickup
          ? d.copyWith(pickup: address)
          : d.copyWith(delivery: address),
    );
    _searchOpen.value = false;
    if (current == address) return;
    maybeRead<TripAddressSuggestionsCubit>(
      context,
    )?.chosen(widget.side, choice);
    if (address is StoreAddressData) {
      maybeRead<TripStoresCubit>(context)?.storeChosen(_storeSide, edit: false);
    }
  }

  Future<void> _useMyPosition() async {
    if (_locating.value) return;
    _locating.value = true;
    try {
      final address = await pickCurrentLocationAddress(context, _service);
      if (!mounted || address == null) return;
      _choose(address, TripAddressChoice.position);
    } finally {
      if (mounted) _locating.value = false;
    }
  }

  void _openSearch() {
    _searchOpen.value = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focus.requestFocus();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final suggestions = maybeRead<TripAddressSuggestionsCubit>(context);
    final stores = maybeRead<TripStoresCubit>(context);
    final notes = _notes;
    Widget content = _Rebuild<TripStoresCubit, TripStoresState>(
      bloc: stores,
      child: (_) =>
          _Rebuild<TripAddressSuggestionsCubit, TripAddressSuggestionsState>(
            bloc: suggestions,
            child: (_) => BlocBuilder<TripWizardCubit, TripWizardState>(
              builder: (context, state) {
                final data = state.data;
                final storeState = stores?.state ?? const TripStoresState();
                final name = _cityOf(data)?.split(',').first.trim() ?? '';
                final subtitle = _isPickup
                    ? (name.isEmpty
                          ? l.tripWizardPickupSubtitleNoCity
                          : l.tripWizardPickupSubtitle(name))
                    : (name.isEmpty
                          ? l.tripWizardDeliverySubtitleNoCity
                          : l.tripWizardDeliverySubtitle(name));
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      _isPickup
                          ? l.tripWizardStepPickupTitle
                          : l.tripWizardStepDeliveryTitle,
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
                      subtitle,
                      key: Key('places-${widget.side.analytics}-subtitle'),
                      style: tt.bodyMedium?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: DonySpacing.xl),
                    _PlaceBlock(
                      key: Key('places-${widget.side.analytics}-block'),
                      side: widget.side,
                      city: name,
                      address: _addressOf(data),
                      options: _options(state),
                      locked: storeState.lockedFor(_storeSide),
                      missing: state.highlighted.contains(
                        _isPickup
                            ? TripWizardField.pickupAddress
                            : TripWizardField.deliveryAddress,
                      ),
                      attempt: state.attempt,
                      searchOpen: _searchOpen,
                      focusNode: _focus,
                      locating: _locating,
                      service: () => _service,
                      onChoose: _choose,
                      onPosition: _useMyPosition,
                      onOtherAddress: _openSearch,
                    ),
                    if (notes != null) ...[
                      const SizedBox(height: DonySpacing.xxl),
                      _NotesField(
                        controller: notes,
                        onChanged: (v) =>
                            _wizard.update((d) => d.copyWith(description: v)),
                      ),
                    ],
                  ],
                );
              },
            ),
          ),
    );
    // Les cartes arrivent après l'ouverture de l'écran : la première est
    // choisie dès que les deux lectures sont finies.
    if (stores != null) {
      content = BlocListener<TripStoresCubit, TripStoresState>(
        bloc: stores,
        listenWhen: (a, b) => !a.loaded && b.loaded,
        listener: (_, _) => _preselect(),
        child: content,
      );
    }
    if (suggestions != null) {
      content =
          BlocListener<
            TripAddressSuggestionsCubit,
            TripAddressSuggestionsState
          >(
            bloc: suggestions,
            listenWhen: (a, b) => !a.loaded && b.loaded,
            listener: (_, _) => _preselect(),
            child: content,
          );
    }
    return content;
  }
}

/// `BlocBuilder` sur un cubit facultatif : sans cubit, l'enfant est construit
/// une fois, sans écoute.
class _Rebuild<B extends StateStreamable<S>, S> extends StatelessWidget {
  const _Rebuild({required this.bloc, required this.child});

  final B? bloc;
  final WidgetBuilder child;

  @override
  Widget build(BuildContext context) {
    final b = bloc;
    if (b == null) return child(context);
    return BlocBuilder<B, S>(bloc: b, builder: (context, _) => child(context));
  }
}

/// Le bloc d'un côté : cartes à choisir (magasins de la société, puis
/// adresses déjà utilisées), boutons « Ma position » et « Autre adresse »,
/// recherche en ligne.
class _PlaceBlock extends StatelessWidget {
  const _PlaceBlock({
    super.key,
    required this.side,
    required this.city,
    required this.address,
    required this.options,
    required this.locked,
    required this.missing,
    required this.attempt,
    required this.searchOpen,
    required this.focusNode,
    required this.locating,
    required this.service,
    required this.onChoose,
    required this.onPosition,
    required this.onOtherAddress,
  });

  final TripAddressSide side;

  /// Nom de la ville, sans le pays ; vide tant qu'elle n'est pas choisie.
  final String city;
  final AddressData? address;
  final List<AddressOption> options;

  /// Le serveur a figé le magasin de ce côté : il se montre sans se changer.
  final bool locked;
  final bool missing;
  final int attempt;
  final ValueNotifier<bool> searchOpen;
  final FocusNode focusNode;
  final ValueNotifier<bool> locating;
  final AddressAutocompleteService Function() service;
  final void Function(AddressData address, TripAddressChoice choice) onChoose;
  final Future<void> Function() onPosition;
  final VoidCallback onOtherAddress;

  bool get _isPickup => side == TripAddressSide.pickup;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final current = address;

    if (locked && current != null) {
      final lockedMessage = _isPickup
          ? l.tripStoreLockedDeparture
          : l.tripStoreLockedArrival;
      final card = _OptionCard(
        key: Key('places-${side.analytics}-locked'),
        address: current,
        selected: true,
        tag: null,
        onTap: null,
        leadingLock: true,
      );
      // Refus du serveur à la publication (magasin figé) : ce côté revient
      // en orange, avec l'explication du verrou.
      if (missing) {
        return MissingFieldFrame(
          active: true,
          message: lockedMessage,
          attempt: attempt,
          scrollTarget: true,
          radius: BorderRadius.circular(DonyRadius.field),
          child: card,
        );
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          card,
          const SizedBox(height: DonySpacing.sm),
          Text(
            lockedMessage,
            style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
          ),
        ],
      );
    }

    final extra = current != null && !options.any((o) => o.address == current);
    final hasCards = options.isNotEmpty || extra;
    final message = options.isNotEmpty && city.isNotEmpty
        ? l.tripWizardMissingPlaceChoose(city)
        : city.isEmpty
        ? l.tripWizardMissingPlaceSearchNoCity
        : l.tripWizardMissingPlaceSearch(city);

    // Magasins d'abord (ils viennent en tête des cartes), puis adresses.
    // L'adresse choisie hors des cartes (position, recherche) se range avec
    // les siens.
    final indexed = options.indexed.toList();
    final storeCards = [
      for (final (i, o) in indexed)
        if (o.source == AddressOptionSource.store) (i, o),
    ];
    final addressCards = [
      for (final (i, o) in indexed)
        if (o.source != AddressOptionSource.store) (i, o),
    ];
    final extraIsStore = extra && current is StoreAddressData;
    final extraCard = !extra
        ? null
        : Padding(
            padding: const EdgeInsets.only(bottom: DonySpacing.sm),
            child: _OptionCard(
              key: Key('places-${side.analytics}-current'),
              address: current,
              selected: true,
              tag: null,
              onTap: null,
            ),
          );

    Widget optionCard(int i, AddressOption option) => Padding(
      padding: const EdgeInsets.only(bottom: DonySpacing.sm),
      child: _OptionCard(
        key: Key('places-${side.analytics}-option-$i'),
        address: option.address,
        selected: current == option.address,
        tag: switch (option.source) {
          AddressOptionSource.store => l.tripWizardPlacesStoreTag,
          _ when option.lastUsed => l.tripWizardPlacesLastUsed,
          _ => null,
        },
        onTap: () => onChoose(
          option.address,
          TripAddressChoice.fromOption(option.source),
        ),
      ),
    );

    return MissingFieldFrame(
      active: missing,
      message: message,
      attempt: attempt,
      scrollTarget: true,
      focusNode: hasCards ? null : focusNode,
      radius: BorderRadius.circular(DonyRadius.field),
      child: ValueListenableBuilder<bool>(
        valueListenable: searchOpen,
        builder: (context, open, _) {
          final showSearch = open || !hasCards;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (storeCards.isNotEmpty || extraIsStore) ...[
                _SectionLabel(l.tripWizardPlacesStoresLabel),
                if (extraIsStore) ?extraCard,
                for (final (i, o) in storeCards) optionCard(i, o),
              ],
              if (addressCards.isNotEmpty || (extra && !extraIsStore)) ...[
                if (storeCards.isNotEmpty || extraIsStore)
                  const SizedBox(height: DonySpacing.xs),
                _SectionLabel(l.tripWizardPlacesAddressesLabel),
                if (!extraIsStore) ?extraCard,
                for (final (i, o) in addressCards) optionCard(i, o),
              ],
              if (hasCards) ...[
                const SizedBox(height: DonySpacing.xs),
                _Actions(
                  side: side,
                  locating: locating,
                  onPosition: onPosition,
                  onOtherAddress: onOtherAddress,
                ),
              ],
              if (showSearch) ...[
                SizedBox(height: hasCards ? DonySpacing.md : 0),
                _AddressSearch(
                  key: Key('places-${side.analytics}-search'),
                  city: city,
                  focusNode: focusNode,
                  service: service,
                  onSelected: (a) => onChoose(a, TripAddressChoice.search),
                ),
                if (!hasCards) ...[
                  const SizedBox(height: DonySpacing.md),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: _PositionButton(
                      side: side,
                      locating: locating,
                      onPosition: onPosition,
                    ),
                  ),
                ],
              ],
            ],
          );
        },
      ),
    );
  }
}

/// Petit libellé au-dessus d'un groupe de cartes (« Vos magasins »,
/// « Vos adresses »).
class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: DonySpacing.sm),
      child: Text(
        text,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          color: cs.onSurfaceVariant,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// Une carte à choisir : pastille ronde, titre, sous-titre et étiquette.
class _OptionCard extends StatelessWidget {
  const _OptionCard({
    super.key,
    required this.address,
    required this.selected,
    required this.tag,
    required this.onTap,
    this.leadingLock = false,
  });

  final AddressData address;
  final bool selected;
  final String? tag;
  final VoidCallback? onTap;
  final bool leadingLock;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final (title, subtitle) = _titles(address);
    final radius = BorderRadius.circular(DonyRadius.field);
    return Semantics(
      button: onTap != null,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: selected ? cs.primaryContainer : cs.surface,
          borderRadius: radius,
          border: Border.all(
            color: selected ? cs.primary : Colors.transparent,
            width: 2,
          ),
          boxShadow: selected ? null : DonyShadow.sm,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            borderRadius: radius,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 64),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: DonySpacing.base,
                  vertical: DonySpacing.md,
                ),
                child: Row(
                  children: [
                    leadingLock
                        ? Icon(DonyIcons.escrow, size: 22, color: cs.primary)
                        : _RadioDot(selected: selected),
                    const SizedBox(width: DonySpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: tt.titleLarge?.copyWith(color: cs.onSurface),
                          ),
                          if (subtitle != null) ...[
                            const SizedBox(height: 2),
                            Text(
                              subtitle,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: tt.bodyMedium?.copyWith(
                                fontSize: 13,
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (tag != null) ...[
                      const SizedBox(width: DonySpacing.sm),
                      _Tag(label: tag!, onSelected: selected),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Titre et sous-titre : un magasin porte son nom, une adresse sa première
  /// partie avant la virgule.
  static (String, String?) _titles(AddressData a) {
    if (a is StoreAddressData) return (a.store.name, a.label);
    final comma = a.label.indexOf(',');
    if (comma <= 0) return (a.label, null);
    final rest = a.label.substring(comma + 1).trim();
    return (a.label.substring(0, comma).trim(), rest.isEmpty ? null : rest);
  }
}

class _RadioDot extends StatelessWidget {
  const _RadioDot({required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: selected ? cs.primary : Colors.transparent,
        border: Border.all(color: selected ? cs.primary : cs.outline, width: 2),
      ),
      child: selected
          ? Icon(DonyIcons.check, size: 14, color: cs.onPrimary)
          : null,
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.label, required this.onSelected});

  final String label;
  final bool onSelected;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: onSelected ? cs.surface : cs.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(DonyRadius.full),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Text(
          label,
          maxLines: 1,
          softWrap: false,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: cs.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}

/// « Ma position » et « Autre adresse », côte à côte sous les cartes.
class _Actions extends StatelessWidget {
  const _Actions({
    required this.side,
    required this.locating,
    required this.onPosition,
    required this.onOtherAddress,
  });

  final TripAddressSide side;
  final ValueNotifier<bool> locating;
  final Future<void> Function() onPosition;
  final VoidCallback onOtherAddress;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    return Row(
      children: [
        Expanded(
          child: _PositionButton(
            side: side,
            locating: locating,
            onPosition: onPosition,
            expand: true,
          ),
        ),
        const SizedBox(width: DonySpacing.sm),
        Expanded(
          child: _Pill(
            key: Key('places-${side.analytics}-other'),
            label: l.tripWizardPlacesOtherAddress,
            background: cs.surfaceContainerHighest,
            foreground: cs.onSurface,
            onTap: onOtherAddress,
          ),
        ),
      ],
    );
  }
}

class _PositionButton extends StatelessWidget {
  const _PositionButton({
    required this.side,
    required this.locating,
    required this.onPosition,
    this.expand = false,
  });

  final TripAddressSide side;
  final ValueNotifier<bool> locating;
  final Future<void> Function() onPosition;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ValueListenableBuilder<bool>(
      valueListenable: locating,
      builder: (context, busy, _) => _Pill(
        key: Key('places-${side.analytics}-position'),
        label: context.l10n.tripWizardPlacesMyPosition,
        background: cs.primaryContainer,
        foreground: cs.primary,
        icon: DonyIcons.locate,
        busy: busy,
        expand: expand,
        onTap: () => unawaited(onPosition()),
      ),
    );
  }
}

/// Bouton pilule de 44 de haut, libellé sur une ligne à sa taille normale.
class _Pill extends StatelessWidget {
  const _Pill({
    super.key,
    required this.label,
    required this.background,
    required this.foreground,
    required this.onTap,
    this.icon,
    this.busy = false,
    this.expand = true,
  });

  final String label;
  final Color background;
  final Color foreground;
  final VoidCallback onTap;
  final IconData? icon;
  final bool busy;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final radius = BorderRadius.circular(DonyRadius.full);
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: background,
        borderRadius: radius,
        child: InkWell(
          onTap: busy ? null : onTap,
          borderRadius: radius,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: kDonyMinTapTarget),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: DonySpacing.base),
              child: Row(
                mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (busy)
                    SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: foreground,
                      ),
                    )
                  else if (icon != null)
                    Icon(icon, size: 18, color: foreground),
                  if (busy || icon != null) const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.ellipsis,
                      style: tt.labelLarge?.copyWith(color: foreground),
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

/// Recherche d'adresse sur l'écran : champ, puis suggestions juste dessous
/// (pas de liste flottante). L'état (suggestions, chargement, messages) vit
/// dans un [TripAddressSearchCubit] propre au champ ; ce `State` ne garde que
/// le contrôleur de texte et le cubit, qu'il libère dans `dispose`.
class _AddressSearch extends StatefulWidget {
  const _AddressSearch({
    super.key,
    required this.city,
    required this.focusNode,
    required this.service,
    required this.onSelected,
  });

  final String city;
  final FocusNode focusNode;
  final AddressAutocompleteService Function() service;
  final ValueChanged<AddressData> onSelected;

  @override
  State<_AddressSearch> createState() => _AddressSearchState();
}

class _AddressSearchState extends State<_AddressSearch> {
  final _controller = TextEditingController();
  late final TripAddressSearchCubit _search = TripAddressSearchCubit(
    widget.service(),
  );

  /// Attend que le clavier et les propositions se posent avant de défiler.
  Timer? _revealTimer;

  /// Hauteur du clavier au dernier rendu.
  double? _lastInset;

  @override
  void initState() {
    super.initState();
    widget.focusNode.addListener(_onFocusChanged);
  }

  @override
  void dispose() {
    widget.focusNode.removeListener(_onFocusChanged);
    _revealTimer?.cancel();
    _controller.dispose();
    unawaited(_search.close());
    super.dispose();
  }

  bool _hasSomethingBelow(TripAddressSearchState state) =>
      state.suggestions.isNotEmpty || state.offline || state.noResult;

  /// Le champ et ce qui s'affiche dessous (propositions, messages) restent
  /// visibles au-dessus du clavier, sans être cachés par la barre du bas.
  void _scheduleReveal({Duration delay = const Duration(milliseconds: 100)}) {
    _revealTimer?.cancel();
    _revealTimer = Timer(delay, () {
      if (mounted) unawaited(revealInScrollable(context));
    });
  }

  void _onFocusChanged() {
    // Le clavier s'ouvre en ~300 ms : le champ est montré une fois posé.
    if (widget.focusNode.hasFocus) {
      _scheduleReveal(delay: const Duration(milliseconds: 300));
    }
  }

  Future<void> _select(AddressSuggestion suggestion) async {
    final address = await _search.select(suggestion);
    if (address == null || !mounted) return;
    _controller.clear();
    widget.onSelected(address);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final city = widget.city;
    // Le clavier change de hauteur pendant que des propositions sont
    // affichées : la place a changé, on redéfile.
    final inset = MediaQuery.viewInsetsOf(context).bottom;
    if (inset != _lastInset) {
      _lastInset = inset;
      if (_hasSomethingBelow(_search.state)) _scheduleReveal();
    }
    return BlocConsumer<TripAddressSearchCubit, TripAddressSearchState>(
      bloc: _search,
      listenWhen: (a, b) =>
          a.suggestions != b.suggestions ||
          a.offline != b.offline ||
          a.noResult != b.noResult,
      listener: (context, state) {
        if (_hasSomethingBelow(state)) _scheduleReveal();
      },
      builder: (context, state) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DonyTextField(
            controller: _controller,
            focusNode: widget.focusNode,
            hint: city.isEmpty
                ? l.tripWizardPlacesSearchHintNoCity
                : l.tripWizardPlacesSearchHint(city),
            prefixIcon: Icons.search_rounded,
            textInputAction: TextInputAction.search,
            onChanged: (text) => _search.queryChanged(text, city: city),
            suffixIcon: state.loading
                ? Padding(
                    padding: const EdgeInsets.all(DonySpacing.md),
                    child: SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: cs.primary,
                      ),
                    ),
                  )
                : null,
          ),
          if (state.suggestions.isNotEmpty) ...[
            const SizedBox(height: DonySpacing.sm),
            DecoratedBox(
              decoration: BoxDecoration(
                color: cs.surface,
                borderRadius: BorderRadius.circular(DonyRadius.field),
                border: donyCardBorder(context),
                boxShadow: DonyShadow.sm,
              ),
              child: Column(
                children: [
                  for (var i = 0; i < state.suggestions.length; i++) ...[
                    if (i > 0)
                      Divider(
                        height: 1,
                        thickness: 1,
                        indent: 56,
                        color: cs.outlineVariant,
                      ),
                    _SuggestionRow(
                      suggestion: state.suggestions[i],
                      onTap: () => unawaited(_select(state.suggestions[i])),
                    ),
                  ],
                ],
              ),
            ),
          ],
          if (state.offline)
            Padding(
              padding: const EdgeInsets.only(top: DonySpacing.sm),
              child: Row(
                children: [
                  DonyIcon('wifi-off', size: 14, color: cs.warning),
                  const SizedBox(width: DonySpacing.xs),
                  Expanded(
                    child: Text(
                      l.addressOfflineInlineMessage,
                      style: tt.bodySmall?.copyWith(color: cs.warning),
                    ),
                  ),
                ],
              ),
            ),
          if (state.noResult && !state.offline)
            Padding(
              padding: const EdgeInsets.only(top: DonySpacing.sm),
              child: Text(
                l.addressFieldNoResultsHint,
                style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
              ),
            ),
        ],
      ),
    );
  }
}

class _SuggestionRow extends StatelessWidget {
  const _SuggestionRow({required this.suggestion, required this.onTap});

  final AddressSuggestion suggestion;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: DonySpacing.base,
            vertical: DonySpacing.md,
          ),
          child: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: cs.primaryContainer,
                  shape: BoxShape.circle,
                ),
                child: Icon(DonyIcons.mapPin, size: 16, color: cs.primary),
              ),
              const SizedBox(width: DonySpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      suggestion.mainText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: tt.titleMedium?.copyWith(color: cs.onSurface),
                    ),
                    if (suggestion.secondaryText.isNotEmpty)
                      Text(
                        suggestion.secondaryText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: tt.bodySmall?.copyWith(
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// « Comment vous remettre le colis ? » (facultatif) : modalités de dépôt en
/// texte libre, envoyées dans la description du trajet.
class _NotesField extends StatelessWidget {
  const _NotesField({required this.controller, required this.onChanged});

  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text.rich(
          TextSpan(
            text: l.tripWizardPlacesNotesLabel,
            style: tt.titleLarge?.copyWith(color: cs.onSurface),
            children: [
              TextSpan(
                text: '  ${l.tripWizardOptionalShort}',
                style: tt.bodySmall?.copyWith(
                  color: cs.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: DonySpacing.md),
        DonyTextField(
          key: const Key('places-notes'),
          controller: controller,
          hint: l.tripWizardPlacesNotesHint,
          minLines: 3,
          maxLines: 6,
          maxLength: 500,
          keyboardType: TextInputType.multiline,
          textCapitalization: TextCapitalization.sentences,
          onChanged: onChanged,
        ),
        const SizedBox(height: DonySpacing.sm),
        Text(
          l.tripWizardPlacesNotesHelp,
          style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
        ),
      ],
    );
  }
}
