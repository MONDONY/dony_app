import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/utils/maybe_read.dart';
import 'package:dony/core/widgets/dony_emoji.dart';
import 'package:dony/features/city/bloc/city_search_bloc.dart';
import 'package:dony/features/city/data/city_model.dart';
import 'package:dony/features/city/data/recent_city_store.dart';
import 'package:dony/features/city/presentation/widgets/city_autocomplete_field.dart';
import 'package:dony/features/company_stores/bloc/carrier_picker_cubit.dart';
import 'package:dony/features/company_stores/presentation/widgets/carrier_quick_picker.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_company_trips_cubit.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_cubit.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_data.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_state.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/presentation/utils/city_flags.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Écran 1 « Où allez-vous ? » : les deux villes dans une carte, avec le
/// bouton « Inverser ». Pour une société, « Qui fait ce voyage ? » suit.
///
/// La saisie vit dans le [TripWizardCubit] du contexte ; ce widget n'a pas
/// d'état métier. [departureCityBloc] et [arrivalCityBloc] ne servent qu'aux
/// tests (en production, chaque champ crée le sien via GetIt).
class RouteStep extends StatelessWidget {
  const RouteStep({
    super.key,
    @visibleForTesting this.departureCityBloc,
    @visibleForTesting this.arrivalCityBloc,
  });

  final CitySearchBloc? departureCityBloc;
  final CitySearchBloc? arrivalCityBloc;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    return BlocBuilder<TripWizardCubit, TripWizardState>(
      builder: (context, state) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l.tripWizardStepRouteTitle,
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
              l.tripWizardRouteSubtitle,
              style: Theme.of(
                context,
              ).textTheme.bodyLarge?.copyWith(color: cs.onSurfaceVariant),
            ),
            const SizedBox(height: DonySpacing.xl),
            _RouteCard(
              data: state.data,
              highlighted: state.highlighted,
              attempt: state.attempt,
              departureCityBloc: departureCityBloc,
              arrivalCityBloc: arrivalCityBloc,
            ),
            if (state.isCompany &&
                maybeRead<CarrierPickerCubit>(context) != null) ...[
              const SizedBox(height: DonySpacing.xxl),
              _CarrierBlock(data: state.data),
            ],
          ],
        );
      },
    );
  }
}

/// La carte des deux villes. Garde le seul état d'affichage : « le bouton
/// Inverser se cache pendant qu'une liste de suggestions est ouverte » (il
/// serait posé sur les suggestions et prendrait leur tap).
class _RouteCard extends StatefulWidget {
  const _RouteCard({
    required this.data,
    required this.highlighted,
    required this.attempt,
    this.departureCityBloc,
    this.arrivalCityBloc,
  });

  final TripWizardData data;
  final Set<TripWizardField> highlighted;
  final int attempt;
  final CitySearchBloc? departureCityBloc;
  final CitySearchBloc? arrivalCityBloc;

  @override
  State<_RouteCard> createState() => _RouteCardState();
}

class _RouteCardState extends State<_RouteCard> {
  /// Rôles dont la liste de suggestions est ouverte.
  final _open = <CityFieldRole>{};
  final _showSwap = ValueNotifier<bool>(true);

  /// Espace à droite de chaque ligne : la valeur et le « x » ne passent jamais
  /// sous le bouton rond superposé.
  static const double _swapInset = 12;
  static const EdgeInsets _rowPadding = EdgeInsets.fromLTRB(
    DonySpacing.base,
    DonySpacing.sm,
    kDonyMinTapTarget + _swapInset + DonySpacing.xs,
    DonySpacing.sm,
  );

  @override
  void dispose() {
    _showSwap.dispose();
    super.dispose();
  }

  void _onSuggestions(CityFieldRole role, {required bool visible}) {
    final changed = visible ? _open.add(role) : _open.remove(role);
    if (changed) _showSwap.value = _open.isEmpty;
  }

  TripWizardCubit get _cubit => context.read<TripWizardCubit>();

  void _swap() => _cubit.update(
    (d) => d.copyWith(
      departureCity: d.arrivalCity,
      departureCountryCode: d.arrivalCountryCode,
      arrivalCity: d.departureCity,
      arrivalCountryCode: d.departureCountryCode,
    ),
  );

  Widget? _flag(String? city) {
    if (city == null || city.isEmpty) return null;
    final flag = cityFlag(city);
    if (flag == null) return null;
    return Padding(
      padding: const EdgeInsets.only(left: 6),
      child: DonyEmoji(flag, size: 18, semanticLabel: city),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final h = widget.highlighted;
    final depMissing = h.contains(TripWizardField.departureCity);
    final arrMissing = h.contains(TripWizardField.arrivalCity);
    final message = depMissing && arrMissing
        ? l.tripWizardMissingBothCities
        : depMissing
        ? l.tripWizardMissingDepartureCity
        : l.tripWizardMissingArrivalCity;
    final data = widget.data;

    return MissingFieldFrame(
      active: depMissing || arrMissing,
      message: message,
      attempt: widget.attempt,
      scrollTarget: true,
      child: DonyCard(
        padding: EdgeInsets.zero,
        child: Stack(
          children: [
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: _rowPadding,
                  child: BlocProvider<CitySearchBloc>(
                    create: (_) =>
                        widget.departureCityBloc ?? getIt<CitySearchBloc>(),
                    child: CityAutocompleteField(
                      fieldKey: const Key('departureCityField'),
                      label: l.cityDepartureLabel,
                      initialValue: data.departureCity,
                      variant: CityFieldVariant.connected,
                      recentRole: CityFieldRole.departure,
                      // Propositions visibles au-dessus du clavier.
                      revealSuggestions: true,
                      valueSuffix: _flag(data.departureCity),
                      requireSelection: true,
                      onSuggestionsVisibilityChanged: (v) =>
                          _onSuggestions(CityFieldRole.departure, visible: v),
                      onSelected: (CityModel city) => _cubit.update(
                        (d) => d.copyWith(
                          departureCity: city.name,
                          departureCountryCode: city.countryCode,
                        ),
                      ),
                      onCleared: () => _cubit.update(
                        (d) => d.copyWith(
                          departureCity: null,
                          departureCountryCode: null,
                        ),
                      ),
                    ),
                  ),
                ),
                Divider(height: 1, thickness: 1, color: cs.outlineVariant),
                Padding(
                  padding: _rowPadding,
                  child: BlocProvider<CitySearchBloc>(
                    create: (_) =>
                        widget.arrivalCityBloc ?? getIt<CitySearchBloc>(),
                    child: CityAutocompleteField(
                      fieldKey: const Key('arrivalCityField'),
                      label: l.cityArrivalLabel,
                      initialValue: data.arrivalCity,
                      variant: CityFieldVariant.connected,
                      recentRole: CityFieldRole.arrival,
                      // Propositions visibles au-dessus du clavier.
                      revealSuggestions: true,
                      valueSuffix: _flag(data.arrivalCity),
                      requireSelection: true,
                      onSuggestionsVisibilityChanged: (v) =>
                          _onSuggestions(CityFieldRole.arrival, visible: v),
                      onSelected: (CityModel city) => _cubit.update(
                        (d) => d.copyWith(
                          arrivalCity: city.name,
                          arrivalCountryCode: city.countryCode,
                        ),
                      ),
                      onCleared: () => _cubit.update(
                        (d) => d.copyWith(
                          arrivalCity: null,
                          arrivalCountryCode: null,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            Positioned(
              top: 0,
              bottom: 0,
              right: _swapInset,
              child: Center(
                child: ValueListenableBuilder<bool>(
                  valueListenable: _showSwap,
                  builder: (context, visible, child) =>
                      visible ? child! : const SizedBox.shrink(),
                  child: _SwapButton(onTap: _swap),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Bouton rond bleu clair « Inverser », posé à droite de la carte.
class _SwapButton extends StatelessWidget {
  const _SwapButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final label = context.l10n.citySwapLabel;
    return Semantics(
      button: true,
      label: label,
      child: Tooltip(
        message: label,
        child: Material(
          color: cs.primaryContainer,
          shape: const CircleBorder(),
          child: InkWell(
            key: const Key('swap-route-cities'),
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(
              width: kDonyMinTapTarget,
              height: kDonyMinTapTarget,
              child: Icon(DonyIcons.swapVertical, size: 22, color: cs.primary),
            ),
          ),
        ),
      ),
    );
  }
}

/// « Qui fait ce voyage ? » (société) : montre l'équipe et les porteurs déjà
/// partis sur la route, et ne montre rien si l'équipe n'a personne à proposer
/// ou ne se lit pas.
///
/// L'équipe ([CarrierPickerCubit]) et les derniers trajets
/// ([TripWizardCompanyTripsCubit]) sont fournis par l'écran du parcours,
/// lus une fois : revenir sur l'écran 1 ne les relit pas. Sans équipe
/// fournie, rien n'est montré. Le porteur choisi est gardé dans
/// `TripWizardData.carrierId`.
class _CarrierBlock extends StatefulWidget {
  const _CarrierBlock({required this.data});

  final TripWizardData data;

  @override
  State<_CarrierBlock> createState() => _CarrierBlockState();
}

class _CarrierBlockState extends State<_CarrierBlock> {
  @override
  void initState() {
    super.initState();
    // Équipe déjà lue lors d'une visite précédente : le porteur périmé est
    // retiré dès l'affichage (l'écouteur ne voit que les changements).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final carrier = mounted ? maybeRead<CarrierPickerCubit>(context) : null;
      if (carrier != null) _dropStaleCarrier(context, carrier.state);
    });
  }

  /// Un porteur gardé dans la saisie (reprise d'un brouillon) qui n'est plus
  /// dans l'équipe est remis à « La société », dès que l'équipe est lue.
  /// Une lecture en échec ne dit rien de l'équipe : on ne touche à rien.
  static void _dropStaleCarrier(
    BuildContext context,
    CarrierPickerState state,
  ) {
    final id = context.read<TripWizardCubit>().state.data.carrierId;
    if (id == null) return;
    final stale = switch (state.status) {
      CarrierPickerStatus.ready => state.candidates.every((c) => c.id != id),
      CarrierPickerStatus.hidden => true,
      _ => false,
    };
    if (stale) {
      // Sans geste du voyageur : un brouillon repris n'en devient pas
      // « modifié ».
      context.read<TripWizardCubit>().adjust(
        (d) => d.copyWith(carrierId: null),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final carrier = maybeRead<CarrierPickerCubit>(context);
    if (carrier == null) return const SizedBox.shrink();
    final trips = maybeRead<TripWizardCompanyTripsCubit>(context);
    final data = widget.data;
    return BlocConsumer<CarrierPickerCubit, CarrierPickerState>(
      bloc: carrier,
      listenWhen: (a, b) => a.status != b.status,
      listener: _dropStaleCarrier,
      builder: (context, state) {
        if (!state.visible) return const SizedBox.shrink();
        final from = data.departureCity?.trim() ?? '';
        final to = data.arrivalCity?.trim() ?? '';
        Widget picker(BuildContext context, List<AnnouncementModel> recent) =>
            CarrierQuickPicker(
              candidates: state.candidates,
              recentIds: from.isEmpty || to.isEmpty
                  ? const []
                  : recentCarrierIds(
                      recent,
                      departureCity: from,
                      arrivalCity: to,
                    ),
              selectedId: data.carrierId,
              routeLabel: from.isEmpty || to.isEmpty ? null : '$from → $to',
              onChanged: (id) => context.read<TripWizardCubit>().update(
                (d) => d.copyWith(carrierId: id),
              ),
            );
        return Column(
          key: const Key('route-carrier-block'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l.tripWizardCarrierTitle,
              style: TextStyle(
                fontFamily: DonyTypography.fontDisplay,
                fontSize: 22,
                fontWeight: FontWeight.w700,
                height: 1.2,
                color: cs.onSurface,
              ),
            ),
            const SizedBox(height: DonySpacing.md),
            if (trips == null)
              picker(context, const [])
            else
              BlocBuilder<TripWizardCompanyTripsCubit, List<AnnouncementModel>>(
                bloc: trips,
                builder: picker,
              ),
            const SizedBox(height: DonySpacing.md),
            Text(
              l.tripWizardCarrierHelp,
              style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
            ),
          ],
        );
      },
    );
  }
}
