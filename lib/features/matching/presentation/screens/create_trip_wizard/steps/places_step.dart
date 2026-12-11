import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/services/address_autocomplete_service.dart';
import 'package:dony/core/utils/maybe_read.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/company_stores/bloc/trip_stores_cubit.dart';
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
import 'package:uuid/uuid.dart';

/// Écran 3 « Où remettre et récupérer les colis ? » : deux blocs (remise dans
/// la ville de départ, retrait dans la ville d'arrivée) qui se remplissent en
/// un geste, puis les modalités de remise en texte libre.
///
/// Chaque bloc montre d'abord les adresses déjà utilisées dans sa ville
/// ([TripAddressSuggestionsCubit]) et, pour une société, ses magasins
/// ([TripStoresCubit]). La première est déjà choisie à l'ouverture de l'écran.
/// Sans carte, un champ de recherche tient la place directement sur l'écran.
///
/// La saisie vit dans le [TripWizardCubit] du contexte. Les deux autres
/// cubits sont facultatifs : sans eux (tests, lecture impossible) le bloc ne
/// propose que la recherche. Les contrôleurs et nœuds de focus appartiennent
/// à ce `State`, qui les libère dans `dispose`.
class PlacesStep extends StatefulWidget {
  const PlacesStep({super.key, @visibleForTesting this.autocompleteService});

  /// Service de recherche d'adresses ; `GetIt` quand il est absent.
  final AddressAutocompleteService? autocompleteService;

  @override
  State<PlacesStep> createState() => _PlacesStepState();
}

class _PlacesStepState extends State<PlacesStep> {
  late final TextEditingController _notes;
  final _pickupFocus = FocusNode();
  final _deliveryFocus = FocusNode();

  /// « Autre adresse » touché : la recherche s'ouvre sous les cartes. Écrits
  /// par un geste seulement.
  final _pickupSearchOpen = ValueNotifier<bool>(false);
  final _deliverySearchOpen = ValueNotifier<bool>(false);

  /// Côté dont « Ma position » est en cours de lecture.
  final _locating = ValueNotifier<TripAddressSide?>(null);

  TripWizardCubit get _wizard => context.read<TripWizardCubit>();

  AddressAutocompleteService get _service =>
      widget.autocompleteService ?? getIt<AddressAutocompleteService>();

  @override
  void initState() {
    super.initState();
    _notes = TextEditingController(
      text: context.read<TripWizardCubit>().state.data.description,
    );
    maybeRead<TripAddressSuggestionsCubit>(context)?.load();
    // Après l'image : choisir une adresse émet vers un parent qui se
    // reconstruit.
    WidgetsBinding.instance.addPostFrameCallback((_) => _preselect());
  }

  @override
  void dispose() {
    _notes.dispose();
    _pickupFocus.dispose();
    _deliveryFocus.dispose();
    _pickupSearchOpen.dispose();
    _deliverySearchOpen.dispose();
    _locating.dispose();
    super.dispose();
  }

  List<AddressOption> _options(
    TripAddressSide side, {
    required TripWizardState wizard,
  }) {
    final suggestions = maybeRead<TripAddressSuggestionsCubit>(context);
    if (suggestions == null) return const [];
    final stores = maybeRead<TripStoresCubit>(context)?.state.stores;
    final data = wizard.data;
    return suggestions.optionsFor(
      city:
          (side == TripAddressSide.pickup
              ? data.departureCity
              : data.arrivalCity) ??
          '',
      side: side,
      stores: wizard.isCompany ? (stores ?? const []) : const [],
    );
  }

  /// Un côté sans adresse prend sa première carte, sans jamais écraser un
  /// choix. Plusieurs magasins dans la ville : aucun n'est choisi d'office,
  /// c'est à la société de désigner le bon.
  void _preselect() {
    if (!mounted) return;
    final suggestions = maybeRead<TripAddressSuggestionsCubit>(context);
    if (suggestions == null || !suggestions.state.loaded) return;
    final stores = maybeRead<TripStoresCubit>(context);
    if (stores != null && !stores.state.loaded) return;
    final wizard = _wizard.state;
    AddressData? first(TripAddressSide side) {
      final options = _options(side, wizard: wizard);
      if (options.isEmpty) return null;
      final head = options.first;
      final severalStores =
          options.where((o) => o.source == AddressOptionSource.store).length >
          1;
      if (head.source == AddressOptionSource.store && severalStores) {
        return null;
      }
      return head.address;
    }

    _wizard.update(
      (d) => d.copyWith(
        pickup: d.pickup ?? first(TripAddressSide.pickup),
        delivery: d.delivery ?? first(TripAddressSide.delivery),
      ),
    );
  }

  /// Une adresse vient d'être choisie pour [side] (carte, position ou
  /// recherche) : saisie, mesure, et la recherche se referme.
  void _choose(
    TripAddressSide side,
    AddressData address,
    TripAddressChoice choice,
  ) {
    final current = side == TripAddressSide.pickup
        ? _wizard.state.data.pickup
        : _wizard.state.data.delivery;
    _wizard.update(
      (d) => side == TripAddressSide.pickup
          ? d.copyWith(pickup: address)
          : d.copyWith(delivery: address),
    );
    (side == TripAddressSide.pickup ? _pickupSearchOpen : _deliverySearchOpen)
            .value =
        false;
    if (current == address) return;
    maybeRead<TripAddressSuggestionsCubit>(context)?.chosen(side, choice);
    if (address is StoreAddressData) {
      maybeRead<TripStoresCubit>(context)?.storeChosen(
        side == TripAddressSide.pickup
            ? TripStoreSide.departure
            : TripStoreSide.arrival,
        edit: false,
      );
    }
  }

  Future<void> _useMyPosition(TripAddressSide side) async {
    if (_locating.value != null) return;
    _locating.value = side;
    try {
      final address = await pickCurrentLocationAddress(context, _service);
      if (!mounted || address == null) return;
      _choose(side, address, TripAddressChoice.position);
    } finally {
      if (mounted) _locating.value = null;
    }
  }

  void _openSearch(TripAddressSide side) {
    final open = side == TripAddressSide.pickup
        ? _pickupSearchOpen
        : _deliverySearchOpen;
    open.value = true;
    final focus = side == TripAddressSide.pickup
        ? _pickupFocus
        : _deliveryFocus;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) focus.requestFocus();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final suggestions = maybeRead<TripAddressSuggestionsCubit>(context);
    final stores = maybeRead<TripStoresCubit>(context);
    Widget content = _Rebuild<TripStoresCubit, TripStoresState>(
      bloc: stores,
      child: (_) =>
          _Rebuild<TripAddressSuggestionsCubit, TripAddressSuggestionsState>(
            bloc: suggestions,
            child: (_) => BlocBuilder<TripWizardCubit, TripWizardState>(
              builder: (context, state) {
                final data = state.data;
                final h = state.highlighted;
                final storeState = stores?.state ?? const TripStoresState();
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      l.tripWizardStepPlacesTitle,
                      style: TextStyle(
                        fontFamily: DonyTypography.fontDisplay,
                        fontSize: 32,
                        fontWeight: FontWeight.w700,
                        height: 1.15,
                        color: cs.onSurface,
                      ),
                    ),
                    const SizedBox(height: DonySpacing.xl),
                    _PlaceBlock(
                      key: const Key('places-pickup-block'),
                      side: TripAddressSide.pickup,
                      city: data.departureCity,
                      address: data.pickup,
                      options: _options(TripAddressSide.pickup, wizard: state),
                      locked: storeState.lockedFor(TripStoreSide.departure),
                      missing: h.contains(TripWizardField.pickupAddress),
                      scrollTarget: true,
                      attempt: state.attempt,
                      searchOpen: _pickupSearchOpen,
                      focusNode: _pickupFocus,
                      locating: _locating,
                      service: () => _service,
                      onChoose: _choose,
                      onPosition: _useMyPosition,
                      onOtherAddress: _openSearch,
                    ),
                    const SizedBox(height: DonySpacing.xxl),
                    _PlaceBlock(
                      key: const Key('places-delivery-block'),
                      side: TripAddressSide.delivery,
                      city: data.arrivalCity,
                      address: data.delivery,
                      options: _options(
                        TripAddressSide.delivery,
                        wizard: state,
                      ),
                      locked: storeState.lockedFor(TripStoreSide.arrival),
                      missing: h.contains(TripWizardField.deliveryAddress),
                      // Les deux manquent : le départ mène le défilement.
                      scrollTarget: !h.contains(TripWizardField.pickupAddress),
                      attempt: state.attempt,
                      searchOpen: _deliverySearchOpen,
                      focusNode: _deliveryFocus,
                      locating: _locating,
                      service: () => _service,
                      onChoose: _choose,
                      onPosition: _useMyPosition,
                      onOtherAddress: _openSearch,
                    ),
                    const SizedBox(height: DonySpacing.xxl),
                    _NotesField(
                      controller: _notes,
                      onChanged: (v) =>
                          _wizard.update((d) => d.copyWith(description: v)),
                    ),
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

/// Un bloc : titre, cartes à choisir, boutons « Ma position » et « Autre
/// adresse », recherche en ligne.
class _PlaceBlock extends StatelessWidget {
  const _PlaceBlock({
    super.key,
    required this.side,
    required this.city,
    required this.address,
    required this.options,
    required this.locked,
    required this.missing,
    required this.scrollTarget,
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
  final String? city;
  final AddressData? address;
  final List<AddressOption> options;

  /// Le serveur a figé le magasin de ce côté : il se montre sans se changer.
  final bool locked;
  final bool missing;
  final bool scrollTarget;
  final int attempt;
  final ValueNotifier<bool> searchOpen;
  final FocusNode focusNode;
  final ValueNotifier<TripAddressSide?> locating;
  final AddressAutocompleteService Function() service;
  final void Function(
    TripAddressSide side,
    AddressData address,
    TripAddressChoice choice,
  )
  onChoose;
  final Future<void> Function(TripAddressSide side) onPosition;
  final void Function(TripAddressSide side) onOtherAddress;

  bool get _isPickup => side == TripAddressSide.pickup;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final name = city?.split(',').first.trim() ?? '';
    final title = name.isEmpty
        ? (_isPickup
              ? l.tripWizardPlacesPickupTitleNoCity
              : l.tripWizardPlacesDeliveryTitleNoCity)
        : (_isPickup
              ? l.tripWizardPlacesPickupTitle(name)
              : l.tripWizardPlacesDeliveryTitle(name));
    final current = address;
    final titleText = Text(
      title,
      style: tt.titleLarge?.copyWith(color: cs.onSurface),
    );

    if (locked && current != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          titleText,
          const SizedBox(height: DonySpacing.md),
          _OptionCard(
            key: Key('places-${side.analytics}-locked'),
            address: current,
            selected: true,
            tag: null,
            onTap: null,
            leadingLock: true,
          ),
          const SizedBox(height: DonySpacing.sm),
          Text(
            _isPickup ? l.tripStoreLockedDeparture : l.tripStoreLockedArrival,
            style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
          ),
        ],
      );
    }

    final extra = current != null && !options.any((o) => o.address == current);
    final hasCards = options.isNotEmpty || extra;
    final hasStore = options.any((o) => o.source == AddressOptionSource.store);
    final message = options.isNotEmpty && name.isNotEmpty
        ? l.tripWizardMissingPlaceChoose(name)
        : name.isEmpty
        ? l.tripWizardMissingPlaceSearchNoCity
        : l.tripWizardMissingPlaceSearch(name);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        titleText,
        const SizedBox(height: DonySpacing.md),
        MissingFieldFrame(
          active: missing,
          message: message,
          attempt: attempt,
          scrollTarget: scrollTarget,
          focusNode: hasCards ? null : focusNode,
          radius: BorderRadius.circular(DonyRadius.field),
          child: ValueListenableBuilder<bool>(
            valueListenable: searchOpen,
            builder: (context, open, _) {
              final showSearch = open || !hasCards;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (hasStore) ...[
                    Padding(
                      padding: const EdgeInsets.only(bottom: DonySpacing.sm),
                      child: Text(
                        l.tripWizardPlacesStoresLabel,
                        style: tt.bodySmall?.copyWith(
                          color: cs.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                  if (extra)
                    Padding(
                      padding: const EdgeInsets.only(bottom: DonySpacing.sm),
                      child: _OptionCard(
                        key: Key('places-${side.analytics}-current'),
                        address: current,
                        selected: true,
                        tag: null,
                        onTap: null,
                      ),
                    ),
                  for (final (i, option) in options.indexed)
                    Padding(
                      padding: const EdgeInsets.only(bottom: DonySpacing.sm),
                      child: _OptionCard(
                        key: Key('places-${side.analytics}-option-$i'),
                        address: option.address,
                        selected: current == option.address,
                        tag: switch (option.source) {
                          AddressOptionSource.store =>
                            l.tripWizardPlacesStoreTag,
                          _ when option.lastUsed => l.tripWizardPlacesLastUsed,
                          _ => null,
                        },
                        onTap: () => onChoose(
                          side,
                          option.address,
                          TripAddressChoice.fromOption(option.source),
                        ),
                      ),
                    ),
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
                      city: name,
                      focusNode: focusNode,
                      service: service,
                      onSelected: (a) =>
                          onChoose(side, a, TripAddressChoice.search),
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
        ),
      ],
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
  final ValueNotifier<TripAddressSide?> locating;
  final Future<void> Function(TripAddressSide side) onPosition;
  final void Function(TripAddressSide side) onOtherAddress;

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
            onTap: () => onOtherAddress(side),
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
  final ValueNotifier<TripAddressSide?> locating;
  final Future<void> Function(TripAddressSide side) onPosition;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ValueListenableBuilder<TripAddressSide?>(
      valueListenable: locating,
      builder: (context, active, _) => _Pill(
        key: Key('places-${side.analytics}-position'),
        label: context.l10n.tripWizardPlacesMyPosition,
        background: cs.primaryContainer,
        foreground: cs.primary,
        icon: DonyIcons.locate,
        busy: active == side,
        expand: expand,
        onTap: () => unawaited(onPosition(side)),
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
/// (pas de liste flottante). La ville du bloc est jointe à la requête pour
/// que « Almadies » mène à Dakar.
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
  Timer? _debounce;
  List<AddressSuggestion> _suggestions = const [];
  bool _loading = false;
  bool _offline = false;
  bool _noResult = false;
  String? _token;
  DateTime? _tokenAt;

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  /// Un jeton de session par saisie, renouvelé après 3 minutes.
  String _sessionToken() {
    final now = DateTime.now();
    if (_token == null ||
        _tokenAt == null ||
        now.difference(_tokenAt!) > const Duration(minutes: 3)) {
      _token = const Uuid().v4();
      _tokenAt = now;
    }
    return _token!;
  }

  void _onChanged(String text) {
    _debounce?.cancel();
    final query = text.trim();
    if (query.isEmpty) {
      setState(() {
        _suggestions = const [];
        _loading = false;
        _offline = false;
        _noResult = false;
      });
      return;
    }
    _debounce = Timer(
      const Duration(milliseconds: 300),
      () => unawaited(_search(query)),
    );
  }

  Future<void> _search(String query) async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _offline = false;
      _noResult = false;
    });
    try {
      final city = widget.city;
      final results = await widget.service().search(
        city.isEmpty ? query : '$query, $city',
        _sessionToken(),
      );
      if (!mounted || _controller.text.trim() != query) return;
      setState(() {
        _suggestions = results;
        _noResult = results.isEmpty;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _suggestions = const [];
        _loading = false;
        _offline = true;
      });
    }
  }

  Future<void> _select(AddressSuggestion suggestion) async {
    _debounce?.cancel();
    setState(() => _loading = true);
    try {
      final address = await widget.service().resolvePlace(
        suggestion.placeId,
        _sessionToken(),
        placeName: suggestion.mainText,
      );
      _token = null;
      _tokenAt = null;
      if (!mounted) return;
      setState(() {
        _loading = false;
        _suggestions = const [];
      });
      _controller.clear();
      widget.onSelected(address);
    } catch (_) {
      _token = null;
      _tokenAt = null;
      if (!mounted) return;
      setState(() {
        _loading = false;
        _offline = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final city = widget.city;
    return Column(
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
          onChanged: _onChanged,
          suffixIcon: _loading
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
        if (_suggestions.isNotEmpty) ...[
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
                for (var i = 0; i < _suggestions.length; i++) ...[
                  if (i > 0)
                    Divider(
                      height: 1,
                      thickness: 1,
                      indent: 56,
                      color: cs.outlineVariant,
                    ),
                  _SuggestionRow(
                    suggestion: _suggestions[i],
                    onTap: () => unawaited(_select(_suggestions[i])),
                  ),
                ],
              ],
            ),
          ),
        ],
        if (_offline)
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
        if (_noResult && !_offline)
          Padding(
            padding: const EdgeInsets.only(top: DonySpacing.sm),
            child: Text(
              l.addressFieldNoResultsHint,
              style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
            ),
          ),
      ],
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
