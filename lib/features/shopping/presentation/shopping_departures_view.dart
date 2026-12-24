import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/pricing/dony_pricing.dart';
import 'package:dony/core/utils/maybe_read.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/auth/bloc/auth_bloc.dart';
import 'package:dony/features/auth/bloc/auth_state.dart';
import 'package:dony/features/corridor_alerts/data/models/alert_direction.dart';
import 'package:dony/features/corridor_alerts/data/models/corridor_alert_model.dart';
import 'package:dony/features/corridor_alerts/presentation/widgets/corridor_alert_form_sheet.dart';
import 'package:dony/features/handover_confirmation/presentation/declaration_labels.dart'
    show firstNameOf;
import 'package:dony/features/kyc/presentation/widgets/kyc_required_bottom_sheet.dart';
import 'package:dony/features/shopping/bloc/shopping_departures_cubit.dart';
import 'package:dony/features/shopping/data/models/shopping_departure.dart';
import 'package:dony/features/shopping/data/models/shopping_merchant.dart';
import 'package:dony/features/shopping/domain/shopping_merchant_search.dart';
import 'package:dony/features/shopping/presentation/shopping_destination_sheet.dart';
import 'package:dony/features/shopping/presentation/shopping_link_sheet.dart';
import 'package:dony/features/shopping/presentation/shopping_merchant_logo.dart';
import 'package:dony/features/shopping/presentation/shopping_ongoing_section.dart';
import 'package:dony/features/shopping/presentation/shopping_parcel_labels.dart';
import 'package:dony/features/shopping/presentation/shopping_return_watcher.dart';
import 'package:dony/features/shopping/presentation/shopping_site_controller.dart'
    show shoppingSiteDisplayHost;
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Prénom du voyageur de [departure], ou [fallback].
String _firstName(ShoppingDeparture departure, String fallback) {
  final name = firstNameOf(departure.trip.traveler?.displayName);
  return name.isEmpty ? fallback : name;
}

/// Accueil Shopping « voyageur d'abord » : ce qui est en cours, la ville de
/// livraison, qui y part, puis les boutiques qui livrent avant son départ avec
/// le dernier jour pour commander.
///
/// Personne ne part : « Créer une alerte », et « Préparer ma liste » qui
/// montre les boutiques sans date. Relu en silence à chaque retour sur
/// l'écran. Lit [ShoppingDeparturesCubit] au-dessus de lui.
class ShoppingDeparturesView extends StatefulWidget {
  const ShoppingDeparturesView({
    super.key,
    required this.merchants,
    required this.onOpenMerchant,
    required this.onOpenLink,
  });

  final List<ShoppingMerchant> merchants;
  final ValueChanged<ShoppingMerchant> onOpenMerchant;
  final ValueChanged<Uri> onOpenLink;

  @override
  State<ShoppingDeparturesView> createState() => _ShoppingDeparturesViewState();
}

class _ShoppingDeparturesViewState extends State<ShoppingDeparturesView>
    with WidgetsBindingObserver {
  late final ShoppingReturnWatcher _returns = ShoppingReturnWatcher(
    onReturn: () =>
        unawaited(context.read<ShoppingDeparturesCubit>().refresh()),
  );

  /// L'app a quitté l'écran, pas un simple coup d'œil au centre de contrôle.
  bool _wasHidden = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  /// App reprise plus tard, parfois le lendemain : départs et dates limites se
  /// relisent.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.hidden) _wasHidden = true;
    if (state != AppLifecycleState.resumed || !_wasHidden) return;
    _wasHidden = false;
    if (_returns.onTop) {
      unawaited(context.read<ShoppingDeparturesCubit>().refresh());
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _returns.attach(context);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _returns.dispose();
    super.dispose();
  }

  Future<void> _changeCity() async {
    final cubit = context.read<ShoppingDeparturesCubit>();
    final destination = await ShoppingDestinationSheet.show(context);
    if (destination == null || cubit.isClosed) return;
    await cubit.chooseDestination(destination);
  }

  Future<void> _createAlert() async {
    final destination = context
        .read<ShoppingDeparturesCubit>()
        .state
        .destination;
    if (destination == null) return;
    await CorridorAlertFormSheet.show(
      context,
      prefill: CorridorAlertDraft(
        departureCity: '',
        arrivalCity: destination.city,
        departureCountryCode: kShoppingDefaultDeliveryCountry,
        arrivalCountryCode: destination.countryCode,
        direction: AlertDirection.senderWantsTrips,
      ),
      isSender: true,
    );
  }

  /// Feuille du lien : dit si la boutique livre à temps, choisit le voyageur
  /// proposé, puis ouvre le site.
  Future<void> _pasteLink() async {
    final cubit = context.read<ShoppingDeparturesCubit>();
    final l = context.l10n;
    final choice = await ShoppingLinkSheet.show(
      context,
      judge: (url) => _judge(l, cubit.state, url, cubit.today),
    );
    if (choice == null || !mounted) return;
    final tripId = choice.tripId;
    if (tripId != null) {
      cubit.select(tripId, source: ShoppingDepartureSource.link);
    }
    widget.onOpenLink(choice.url);
  }

  ShoppingLinkVerdict? _judge(
    AppLocalizations l,
    ShoppingDeparturesState state,
    Uri url,
    DateTime today,
  ) {
    final selected = state.selected;
    if (selected == null) return null;
    final merchant = shoppingMerchantForUrl(widget.merchants, url);
    final code = merchant?.code ?? kShoppingOtherMerchantCode;
    final other = state.firstInTimeFor([code], today: today);
    final traveler = _travelerOf(state, selected);
    return ShoppingLinkVerdict(
      merchantCode: merchant?.code,
      merchantName: merchant?.name ?? shoppingSiteDisplayHost(url.host),
      traveler: _firstName(selected, l.shoppingTravelerFallbackMid),
      orderBefore: selected.orderDayFor(code, today: today),
      late: selected.lateOn(today).contains(code),
      departure: traveler.departures.length > 1
          ? selected.trip.departureDate
          : null,
      other: other == null
          ? null
          : (
              tripId: other.trip.id,
              name: _firstName(other, l.shoppingTravelerFallbackMid),
              orderBefore: other.orderBefore[code]!,
              departure: traveler.selected(other.trip.id)?.trip.departureDate,
            ),
    );
  }

  void _onGone(BuildContext context, ShoppingDeparturesState state) {
    context.read<ShoppingDeparturesCubit>().goneAcknowledged();
    DonySnackbar.show(context, message: context.l10n.shoppingTravelerGone);
  }

  @override
  Widget build(BuildContext context) {
    final h = DonyLayout.hPadding(context);
    final state = context.watch<ShoppingDeparturesCubit>().state;
    final city = state.destination?.city;
    return BlocListener<ShoppingDeparturesCubit, ShoppingDeparturesState>(
      listenWhen: (a, b) => b.goneTraveler && !a.goneTraveler,
      listener: _onGone,
      child: ListView(
        key: const Key('shopping-departures-list'),
        padding: EdgeInsets.fromLTRB(
          h,
          DonySpacing.base,
          h,
          DonySpacing.huge + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          ShoppingOngoingSection(merchants: widget.merchants),
          if (city != null) ...[
            _DestinationLine(
              city: city,
              onChange: () => unawaited(_changeCity()),
            ),
            const SizedBox(height: DonySpacing.lg),
          ],
          ...switch (state.status) {
            ShoppingDeparturesStatus.loading => const [_LoadingBlocks()],
            ShoppingDeparturesStatus.needsCity => [
              _Message(
                key: const Key('shopping-needs-city'),
                iconAsset: 'map-pin',
                title: context.l10n.shoppingDestinationUnknown,
                body: context.l10n.shoppingDestinationUnknownBody,
                actions: [
                  DonyButton(
                    key: const Key('shopping-choose-city'),
                    label: context.l10n.shoppingDestinationChoose,
                    onPressed: () => unawaited(_changeCity()),
                  ),
                ],
              ),
            ],
            ShoppingDeparturesStatus.empty => _nobody(context, state),
            ShoppingDeparturesStatus.loaded => _loaded(context, state),
            // L'écran montre alors l'accueil d'avant.
            ShoppingDeparturesStatus.unavailable => const <Widget>[],
          },
        ],
      ),
    );
  }

  List<Widget> _nobody(BuildContext context, ShoppingDeparturesState state) {
    final l = context.l10n;
    return [
      _Message(
        key: const Key('shopping-nobody'),
        iconAsset: 'plane-off',
        title: l.shoppingNobodyTitle(state.destination!.city),
        body: l.shoppingNobodyBody,
        actions: [
          DonyButton(
            key: const Key('shopping-create-alert'),
            label: l.shoppingTripsCreateAlert,
            iconAsset: 'bell',
            onPressed: () => unawaited(_createAlert()),
          ),
          if (!state.preparing)
            DonyButton(
              key: const Key('shopping-prepare-list'),
              label: l.shoppingPrepareList,
              variant: DonyButtonVariant.secondary,
              onPressed: context.read<ShoppingDeparturesCubit>().prepareList,
            ),
        ],
      ),
      if (state.preparing) ...[
        const SizedBox(height: DonySpacing.xl),
        _SectionTitle(l.shoppingWhereToBuy, detail: l.shoppingShopsNoTraveler),
        const SizedBox(height: DonySpacing.md),
        _ShopGrid(
          shops: [for (final m in widget.merchants) (merchant: m, day: null)],
          onOpen: widget.onOpenMerchant,
          onPasteLink: () => unawaited(_pasteLink()),
        ),
        const _NotPartner(),
      ],
    ];
  }

  List<Widget> _loaded(BuildContext context, ShoppingDeparturesState state) {
    final l = context.l10n;
    final cubit = context.read<ShoppingDeparturesCubit>();
    final selected = state.selected;
    if (selected == null) return const [];
    final mid = _firstName(selected, l.shoppingTravelerFallbackMid);
    final user = maybeRead<AuthBloc>(context)?.state.currentUser;
    final needsVerification =
        user != null &&
        !user.isKycVerified &&
        !(selected.trip.traveler?.acceptsUnverified ?? false);
    final today = cubit.today;
    final late = [
      for (final code in selected.lateOn(today))
        ?shoppingMerchantByCode(widget.merchants, code),
    ];
    final later = state.firstInTimeFor(late.map((m) => m.code), today: today);
    final traveler = _travelerOf(state, selected);
    return [
      _SectionTitle(l.shoppingWhoBrings),
      const SizedBox(height: DonySpacing.md),
      DonyReplayMask(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: DonySpacing.sm,
          children: [
            for (final t in state.visible)
              _TravelerTile(
                key: ValueKey('shopping-departure-${t.preferred.trip.id}'),
                traveler: t,
                selectedId: state.selectedId,
                onSelect: (departure, source) =>
                    cubit.select(departure.trip.id, source: source),
              ),
            if (state.canShowMore)
              DonyButton(
                key: const Key('shopping-more-travelers'),
                label: l.shoppingMoreTravelers,
                variant: DonyButtonVariant.ghost,
                compact: true,
                onPressed: cubit.showMore,
              ),
            if (needsVerification)
              _VerifyNotice(
                traveler: _firstName(selected, l.shoppingTravelerFallback),
                onVerify: () => unawaited(
                  KycRequiredBottomSheet.show(
                    context,
                    kycStatus: user.kycStatus,
                  ),
                ),
              ),
          ],
        ),
      ),
      const SizedBox(height: DonySpacing.xl),
      _SectionTitle(
        l.shoppingWhereToBuy,
        detail: l.shoppingShopsInTime(mid),
        masked: true,
      ),
      const SizedBox(height: DonySpacing.md),
      _ShopGrid(
        shops: [
          for (final code in selected.orderBefore.keys)
            if ((
                  shoppingMerchantByCode(widget.merchants, code),
                  selected.orderDayFor(code, today: today),
                )
                case (final merchant?, final day?))
              (merchant: merchant, day: day),
        ],
        onOpen: widget.onOpenMerchant,
        onPasteLink: () => unawaited(_pasteLink()),
      ),
      if (late.isNotEmpty) ...[
        const SizedBox(height: DonySpacing.sm),
        _LateShops(
          text: _lateText(l, traveler, selected, late),
          other: later == null
              ? null
              : (
                  label: _laterLabel(l, traveler, later),
                  onTap: () => cubit.select(
                    later.trip.id,
                    source: ShoppingDepartureSource.lateShop,
                  ),
                ),
        ),
      ],
      const _NotPartner(),
    ];
  }
}

/// Voyageur de [departure], avec toutes ses dates.
ShoppingTraveler _travelerOf(
  ShoppingDeparturesState state,
  ShoppingDeparture departure,
) => state.travelers.firstWhere((t) => t.selected(departure.trip.id) != null);

/// « Shein, Temu : trop tard pour Moussa. », ou « … pour le 9 janv. » quand il
/// a d'autres dates : c'est ce départ qui ne convient pas, pas lui.
String _lateText(
  AppLocalizations l,
  ShoppingTraveler traveler,
  ShoppingDeparture selected,
  List<ShoppingMerchant> late,
) {
  final names = late.map((m) => m.name).join(', ');
  return traveler.departures.length > 1
      ? l.shoppingShopsTooLateDate(names, _day(l, selected))
      : l.shoppingShopsTooLate(
          names,
          _firstName(selected, l.shoppingTravelerFallbackMid),
        );
}

/// « Voir Fanta », ou « Voir le 23 janv. » pour une autre date du même
/// voyageur.
String _laterLabel(
  AppLocalizations l,
  ShoppingTraveler traveler,
  ShoppingDeparture later,
) {
  if (traveler.selected(later.trip.id) != null) {
    return l.shoppingSeeDate(_day(l, later));
  }
  final name = _firstName(later, '');
  return name.isEmpty ? l.shoppingSeeAnother : l.shoppingSeeTraveler(name);
}

/// « 9 janv. », jamais coupé entre le jour et le mois.
String _day(AppLocalizations l, ShoppingDeparture departure) =>
    shoppingEstimatedDayLabel(
      l,
      departure.trip.departureDate,
    ).replaceAll(' ', '\u00a0');

/// « Livrer à Abidjan », et « Changer ».
class _DestinationLine extends StatelessWidget {
  const _DestinationLine({required this.city, required this.onChange});

  final String city;
  final VoidCallback onChange;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return DonyCard(
      key: const Key('shopping-destination'),
      radius: DonyRadius.full,
      padding: const EdgeInsetsDirectional.only(
        start: DonySpacing.base,
        end: DonySpacing.sm,
      ),
      child: Row(
        children: [
          DonyIcon('map-pin', size: 20, color: cs.primary),
          const SizedBox(width: DonySpacing.sm),
          Expanded(
            child: Text(
              l.shoppingDestinationLine(city),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          _LinkButton(
            key: const Key('shopping-change-city'),
            label: l.shoppingDestinationChange,
            onTap: onChange,
          ),
        ],
      ),
    );
  }
}

/// Lien texte d'une ligne, avec une zone tactile entière.
class _LinkButton extends StatelessWidget {
  const _LinkButton({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: onTap,
    style: TextButton.styleFrom(
      minimumSize: const Size(kDonyMinTapTarget, kDonyMinTapTarget),
      padding: const EdgeInsets.symmetric(horizontal: DonySpacing.md),
    ),
    child: Text(label, maxLines: 1, softWrap: false),
  );
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text, {this.detail, this.masked = false});

  final String text;
  final String? detail;

  /// [detail] porte un prénom : hors du replay.
  final bool masked;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final detail = this.detail;
    final line = detail == null
        ? null
        : Text(
            detail,
            style: tt.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(header: true, child: Text(text, style: tt.titleLarge)),
        if (line != null) ...[
          const SizedBox(height: DonySpacing.xs),
          masked ? DonyReplayMask(child: line) : line,
        ],
      ],
    );
  }
}

/// Un voyageur : son départ, son prénom et sa note, son prix au kilo. Le même
/// prix que la carte de « Choisir un voyageur » (sans frais de service).
///
/// Plusieurs départs : « + 3 autres dates », et une fois choisi, ses dates à
/// toucher sous son nom. [ShoppingTraveler.preferred] est pris d'office.
class _TravelerTile extends StatelessWidget {
  const _TravelerTile({
    super.key,
    required this.traveler,
    required this.selectedId,
    required this.onSelect,
  });

  final ShoppingTraveler traveler;
  final String? selectedId;
  final void Function(ShoppingDeparture, ShoppingDepartureSource) onSelect;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final departures = this.traveler.departures;
    final chosen = this.traveler.selected(selectedId);
    final selected = chosen != null;
    final departure = chosen ?? this.traveler.preferred;
    final trip = departure.trip;
    final traveler = trip.traveler;
    final name = traveler?.displayName?.trim() ?? '';
    final shownName = name.isEmpty ? l.shoppingTravelerFallback : name;
    final rating = traveler?.averageRating;
    final price = trip.hasKgPrice ? trip.searchCardPricePerKg : null;
    final converted = trip.convertedSearchCardPricePerKg;
    final currency = trip.convertedCurrency;
    final showConverted =
        price != null &&
        converted != null &&
        currency != null &&
        currency != trip.currency;
    final radius = BorderRadius.circular(DonyRadius.xl);
    const figures = [FontFeature.tabularFigures()];
    return Material(
      color: cs.surface,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(
          color: selected ? cs.primary : cs.outlineVariant,
          width: selected ? 2 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            button: true,
            selected: selected,
            inMutuallyExclusiveGroup: true,
            child: InkWell(
              // Déjà choisi : sa date reste celle qui est cochée.
              onTap: () => onSelect(departure, ShoppingDepartureSource.list),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: DonySpacing.md,
                  vertical: DonySpacing.sm + 2,
                ),
                child: Row(
                  children: [
                    ExcludeSemantics(
                      child: DonyAvatar(
                        name: shownName,
                        imageUrl: traveler?.avatarUrl,
                        verified: traveler?.kycVerified ?? false,
                        pro: traveler?.isProAccount ?? false,
                        gpPro: traveler?.gpPro ?? false,
                      ),
                    ),
                    const SizedBox(width: DonySpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l.shoppingDepartsOn(
                              shoppingDayLabel(l, trip.departureDate),
                            ),
                            style: tt.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              fontFeatures: figures,
                            ),
                          ),
                          const SizedBox(height: DonySpacing.xxs),
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  shownName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: tt.bodySmall?.copyWith(
                                    color: cs.onSurfaceVariant,
                                  ),
                                ),
                              ),
                              if (rating != null && rating > 0) ...[
                                const SizedBox(width: DonySpacing.xs),
                                DonyIcon(
                                  'star-fill',
                                  size: 12,
                                  color: cs.warning,
                                ),
                                const SizedBox(width: 2),
                                Text(
                                  rating
                                      .toStringAsFixed(1)
                                      .replaceAll(
                                        '.',
                                        l.localeName.startsWith('fr')
                                            ? ','
                                            : '.',
                                      ),
                                  style: tt.bodySmall?.copyWith(
                                    color: cs.onSurfaceVariant,
                                    fontFeatures: figures,
                                  ),
                                ),
                              ],
                            ],
                          ),
                          if (!selected && departures.length > 1) ...[
                            const SizedBox(height: DonySpacing.xxs),
                            Text(
                              l.shoppingOtherDates(departures.length - 1),
                              style: tt.bodySmall?.copyWith(
                                color: cs.primary,
                                fontWeight: FontWeight.w600,
                                fontFeatures: figures,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: DonySpacing.sm),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          price != null
                              ? '${formatPriceIn(price, trip.currency)}/kg'
                              : trip.pricingMode == 'MIXED'
                              ? l.listingPriceGridLabel
                              : l.tripPosterPriceUnavailable,
                          style: tt.titleSmall?.copyWith(
                            color: price != null
                                ? cs.success
                                : cs.onSurfaceVariant,
                            fontWeight: FontWeight.w700,
                            fontFeatures: figures,
                          ),
                        ),
                        if (showConverted)
                          Text(
                            '≈ ${formatPriceIn(converted, currency)}',
                            style: tt.bodySmall?.copyWith(
                              color: cs.onSurfaceVariant,
                              fontFeatures: figures,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(width: DonySpacing.sm),
                    _RadioDot(on: selected),
                  ],
                ),
              ),
            ),
          ),
          if (selected && departures.length > 1)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                DonySpacing.md,
                0,
                DonySpacing.md,
                DonySpacing.sm,
              ),
              child: Wrap(
                spacing: DonySpacing.sm,
                // La zone tactile dépasse déjà la pastille de 4 dp.
                runSpacing: DonySpacing.xs,
                children: [
                  for (final d in departures)
                    DonyChip(
                      key: ValueKey('shopping-date-${d.trip.id}'),
                      label: this.traveler.sameDayElsewhere(d)
                          ? l.shoppingDateFrom(_day(l, d), d.trip.departureCity)
                          : _day(l, d),
                      selected: d.trip.id == selectedId,
                      onTap: () => onSelect(d, ShoppingDepartureSource.date),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _RadioDot extends StatelessWidget {
  const _RadioDot({required this.on});

  final bool on;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return AnimatedContainer(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : DonyDuration.micro,
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: on ? cs.primary : cs.outline,
          width: on ? 7 : 2,
        ),
      ),
    );
  }
}

/// « Moussa ne prend que les profils vérifiés », et « Vérifier ».
class _VerifyNotice extends StatelessWidget {
  const _VerifyNotice({required this.traveler, required this.onVerify});

  final String traveler;
  final VoidCallback onVerify;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    return _NoticeRow(
      key: const Key('shopping-verify-notice'),
      color: cs.infoLight,
      leading: DonyIcon('id-card', size: 20, color: cs.primary),
      text: l.shoppingVerifiedOnly(traveler),
      link: (label: l.shoppingVerify, onTap: onVerify),
    );
  }
}

/// « Shein, Temu : trop tard pour Moussa », et « Voir Fanta ».
class _LateShops extends StatelessWidget {
  const _LateShops({required this.text, required this.other});

  final String text;
  final ({String label, VoidCallback onTap})? other;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return DonyReplayMask(
      child: _NoticeRow(
        key: const Key('shopping-late-shops'),
        color: cs.surfaceWarm,
        leading: DonyIcon('clock', size: 20, color: cs.onSurfaceVariant),
        text: text,
        link: other,
      ),
    );
  }
}

/// Encart d'une phrase, avec un lien au bout.
class _NoticeRow extends StatelessWidget {
  const _NoticeRow({
    super.key,
    required this.color,
    required this.leading,
    required this.text,
    required this.link,
  });

  final Color color;
  final Widget leading;
  final String text;
  final ({String label, VoidCallback onTap})? link;

  @override
  Widget build(BuildContext context) {
    final link = this.link;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(DonyRadius.xl),
      ),
      child: Padding(
        padding: EdgeInsetsDirectional.only(
          start: DonySpacing.base,
          end: link == null ? DonySpacing.base : DonySpacing.xs,
          top: DonySpacing.xs,
          bottom: DonySpacing.xs,
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: kDonyMinTapTarget),
          child: Row(
            children: [
              ExcludeSemantics(child: leading),
              const SizedBox(width: DonySpacing.sm),
              Expanded(
                child: Text(
                  text,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurface,
                    height: 1.35,
                  ),
                ),
              ),
              if (link != null)
                _LinkButton(label: link.label, onTap: link.onTap),
            ],
          ),
        ),
      ),
    );
  }
}

/// Côté du logo d'une boutique : deux tuiles par ligne à 360 dp, avec « Jusqu'au
/// 28 sept. », la plus longue des dates, sur une ligne.
const double _kShopMark = 34;

typedef _Shop = ({ShoppingMerchant merchant, DateTime? day});

/// Boutiques deux par deux, terminées par « Un article ».
class _ShopGrid extends StatelessWidget {
  const _ShopGrid({
    required this.shops,
    required this.onOpen,
    required this.onPasteLink,
  });

  final List<_Shop> shops;
  final ValueChanged<ShoppingMerchant> onOpen;
  final VoidCallback onPasteLink;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tiles = <Widget>[
      for (final shop in shops)
        _ShopTile(
          key: Key('shopping-shop-${shop.merchant.code}'),
          leading: ShoppingMerchantLogo(
            code: shop.merchant.code,
            size: _kShopMark,
          ),
          title: shop.merchant.name,
          detail: switch (shop.day) {
            // Le jour et le mois restent ensemble si la ligne se coupe.
            final DateTime day => l.shoppingOrderBefore(
              shoppingEstimatedDayLabel(l, day).replaceAll(' ', '\u00a0'),
            ),
            null => null,
          },
          onTap: () => onOpen(shop.merchant),
        ),
      _ShopTile(
        key: const Key('shopping-one-item'),
        leading: Container(
          width: _kShopMark,
          height: _kShopMark,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: cs.primary.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(_kShopMark * 0.28),
          ),
          child: DonyIcon('link', size: 18, color: cs.primary),
        ),
        title: l.shoppingOneItem,
        detail: l.shoppingOneItemHint,
        onTap: onPasteLink,
      ),
    ];
    return Column(
      spacing: DonySpacing.sm,
      children: [
        for (var i = 0; i < tiles.length; i += 2)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: DonySpacing.sm,
              children: [
                Expanded(child: tiles[i]),
                Expanded(
                  child: i + 1 < tiles.length
                      ? tiles[i + 1]
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _ShopTile extends StatelessWidget {
  const _ShopTile({
    super.key,
    required this.leading,
    required this.title,
    required this.detail,
    required this.onTap,
  });

  final Widget leading;
  final String title;
  final String? detail;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final detail = this.detail;
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: DonyCard(
          onTap: onTap,
          radius: DonyRadius.xl,
          padding: const EdgeInsets.symmetric(
            horizontal: DonySpacing.sm,
            vertical: DonySpacing.sm + 2,
          ),
          child: Row(
            children: [
              leading,
              const SizedBox(width: DonySpacing.sm),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: tt.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (detail != null)
                      Text(
                        detail,
                        maxLines: 2,
                        style: tt.bodySmall?.copyWith(
                          color: cs.onSurfaceVariant,
                          // Sans lui, la date passe à la ligne à 360 dp.
                          letterSpacing: 0,
                          fontFeatures: const [FontFeature.tabularFigures()],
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

class _NotPartner extends StatelessWidget {
  const _NotPartner();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: DonySpacing.base),
    child: Text(
      context.l10n.shoppingNotPartner,
      key: const Key('shopping-not-partner'),
      textAlign: TextAlign.center,
      style: Theme.of(context).textTheme.bodySmall?.copyWith(
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    ),
  );
}

/// État sans voyageur : une icône, deux phrases, des boutons empilés.
class _Message extends StatelessWidget {
  const _Message({
    super.key,
    required this.iconAsset,
    required this.title,
    required this.body,
    required this.actions,
  });

  final String iconAsset;
  final String title;
  final String body;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: DonySpacing.sm,
    children: [
      DonyEmptyState(
        iconAsset: iconAsset,
        title: title,
        description: body,
        padding: const EdgeInsets.symmetric(vertical: DonySpacing.xl),
      ),
      ...actions,
    ],
  );
}

/// Forme de l'écran pendant la première lecture : rien ne saute à l'arrivée.
class _LoadingBlocks extends StatelessWidget {
  const _LoadingBlocks();

  @override
  Widget build(BuildContext context) => const DonyShimmer(
    key: Key('shopping-departures-loading'),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: DonySpacing.md,
      children: [
        DonySkeletonBox(width: 200, height: 24),
        DonySkeletonBox(
          width: double.infinity,
          height: 64,
          radius: DonyRadius.xl,
        ),
        DonySkeletonBox(
          width: double.infinity,
          height: 64,
          radius: DonyRadius.xl,
        ),
        DonySkeletonBox(width: 220, height: 24),
        DonySkeletonBox(
          width: double.infinity,
          height: 60,
          radius: DonyRadius.xl,
        ),
        DonySkeletonBox(
          width: double.infinity,
          height: 60,
          radius: DonyRadius.xl,
        ),
      ],
    ),
  );
}
