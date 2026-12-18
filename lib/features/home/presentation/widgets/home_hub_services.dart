import 'dart:async';

import 'package:dony/core/config/shopping_flag.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/home/bloc/home_hub_cubit.dart';
import 'package:dony/features/home/domain/search_mode.dart';
import 'package:dony/features/shopping/presentation/shopping_routes.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// Teinte d'une pastille de service : bleu (voyager, compte), terre cuite
/// (envoyer) ou neutre (pas encore ouvert).
enum HubServiceTone { blue, terra, neutral }

/// Un service du nouvel accueil : son nom technique (mesure), son icône, sa
/// teinte et l'écran qu'il ouvre. `route == null` : service à venir, marqué
/// « Bientôt », qui n'ouvre rien.
///
/// [shopping] suit la visibilité du Shopping pour ce compte
/// ([shoppingVisible] : interrupteur du back `GET /config/shopping-enabled`
/// ET drapeau PostHog `shopping-achat-en-ligne`) : visible, il ouvre la
/// vitrine `/shopping` en terre cuite ; sinon, il reste « Bientôt », en
/// gris. L'écran qui affiche les tuiles se reconstruit sur
/// `shoppingVisibilityListenable`.
enum HubService {
  sendParcel(
    'send_parcel',
    'package',
    HubServiceTone.terra,
    '/parcels/send-intro',
  ),
  publishTrip(
    'publish_trip',
    'plane-takeoff',
    HubServiceTone.blue,
    '/trips/publish-intro',
  ),
  flights('flights', 'plane', HubServiceTone.blue, '/flights'),
  track(
    'track',
    'qr-code',
    HubServiceTone.terra,
    '/tracking?mode=suivre',
    tab: true,
  ),
  scan(
    'scan',
    'scan-line',
    HubServiceTone.terra,
    '/tracking?mode=valider',
    tab: true,
  ),
  alerts('alerts', 'bell', HubServiceTone.terra, '/corridor-alerts'),
  wallet('wallet', 'wallet', HubServiceTone.blue, '/payments/wallet'),
  referral('referral', 'gift', HubServiceTone.blue, '/profile/referral'),
  templates('templates', 'route', HubServiceTone.blue, '/trip-templates'),
  myParcels('my_parcels', 'package', HubServiceTone.terra, '/envois'),
  myTrips('my_trips', 'plane', HubServiceTone.blue, '/announcements/trips'),
  recipients(
    'recipients',
    'users',
    HubServiceTone.terra,
    '/profile/recipients',
  ),
  addresses('addresses', 'map-pin', HubServiceTone.terra, '/profile/addresses'),
  priceGrid('price_grid', 'tag', HubServiceTone.blue, '/profile/price-grid'),
  favorites('favorites', 'bookmark', HubServiceTone.terra, '/favoris'),
  help('help', 'circle-help', HubServiceTone.neutral, '/support'),
  assistant(
    'assistant',
    'sparkles',
    HubServiceTone.blue,
    '/assistant?source=home_hub',
  ),
  shopping('shopping', 'tag', HubServiceTone.terra, kShoppingHomeRoute);

  const HubService(
    this.analyticsName,
    this.iconName,
    this._tone,
    this._route, {
    this.tab = false,
  });

  final String analyticsName;
  final String iconName;
  final HubServiceTone _tone;
  final String? _route;

  /// Service ouvert seulement quand il est visible pour ce compte.
  bool get _closed => this == HubService.shopping && !shoppingVisible();

  /// Teinte de la pastille : neutre tant que le service est à venir.
  HubServiceTone get tone => _closed ? HubServiceTone.neutral : _tone;

  /// Écran ouvert, ou `null` pour un service à venir.
  String? get route => _closed ? null : _route;

  /// Onglet du shell : ouvert par `go` (convention des onglets), pas `push`.
  final bool tab;

  bool get soon => route == null;

  String label(AppLocalizations l) => switch (this) {
    HubService.sendParcel => l.homeHubServiceSendParcel,
    HubService.publishTrip => l.homeHubServicePublishTrip,
    HubService.flights => l.homeHubServiceFlights,
    HubService.track => l.homeHubServiceTrack,
    HubService.scan => l.homeHubServiceScan,
    HubService.alerts => l.homeHubServiceAlerts,
    HubService.wallet => l.homeHubServiceWallet,
    HubService.referral => l.homeHubServiceReferral,
    HubService.templates => l.homeHubServiceTemplates,
    HubService.myParcels => l.homeHubServiceMyParcels,
    HubService.myTrips => l.homeHubServiceMyTrips,
    HubService.recipients => l.homeHubServiceRecipients,
    HubService.addresses => l.homeHubServiceAddresses,
    HubService.priceGrid => l.homeHubServicePriceGrid,
    HubService.favorites => l.homeHubServiceFavorites,
    HubService.help => l.homeHubServiceHelp,
    HubService.assistant => l.homeHubServiceAssistant,
    HubService.shopping => l.homeHubServiceShopping,
  };
}

/// Services de la rangée de l'accueil, dans l'ordre du mode : l'expéditeur
/// voit d'abord l'envoi, le voyageur la publication et le scan.
///
/// [shopping] : Shopping visible pour ce compte ([shoppingVisible]). En mode
/// « J'envoie », il passe alors en 3ᵉ place ; sinon, il reste en dernier,
/// « Bientôt ». En mode « Je voyage », il garde sa place (dernier) : seule son
/// ouverture suit la visibilité.
List<HubService> hubRowServices(
  SearchMode mode, {
  required bool flights,
  required bool shopping,
}) {
  final list = mode.isTrips
      ? shopping
            ? const [
                HubService.sendParcel,
                HubService.publishTrip,
                HubService.shopping,
                HubService.flights,
                HubService.track,
                HubService.alerts,
                HubService.wallet,
                HubService.referral,
              ]
            : const [
                HubService.sendParcel,
                HubService.publishTrip,
                HubService.flights,
                HubService.track,
                HubService.alerts,
                HubService.wallet,
                HubService.referral,
                HubService.shopping,
              ]
      : const [
          HubService.publishTrip,
          HubService.scan,
          HubService.flights,
          HubService.templates,
          HubService.alerts,
          HubService.wallet,
          HubService.referral,
          HubService.shopping,
        ];
  return [
    for (final s in list)
      if (flights || s != HubService.flights) s,
  ];
}

/// Familles de la feuille « Tous les services ».
///
/// [shopping] : Shopping visible pour ce compte ([shoppingVisible]). Il quitte
/// alors la famille « Bientôt » (vide, donc masquée par la feuille) pour
/// « Envoyer ».
List<(String Function(AppLocalizations), List<HubService>)> hubServiceFamilies({
  required bool flights,
  required bool shopping,
}) => [
  (
    (l) => l.homeHubFamilySend,
    [
      HubService.sendParcel,
      if (shopping) HubService.shopping,
      HubService.track,
      HubService.myParcels,
      HubService.recipients,
      HubService.addresses,
    ],
  ),
  (
    (l) => l.homeHubFamilyTravel,
    const [
      HubService.publishTrip,
      HubService.myTrips,
      HubService.templates,
      HubService.scan,
      HubService.priceGrid,
    ],
  ),
  (
    (l) => l.homeHubFamilyFlights,
    [if (flights) HubService.flights, HubService.alerts],
  ),
  (
    (l) => l.homeHubFamilyAccount,
    const [
      HubService.wallet,
      HubService.referral,
      HubService.favorites,
      HubService.help,
      HubService.assistant,
    ],
  ),
  ((l) => l.homeHubFamilySoon, [if (!shopping) HubService.shopping]),
];

/// Ouvre un service, ou annonce « Bientôt » pour un service à venir.
/// Mesuré par `home_hub_service_tapped`.
void openHubService(
  BuildContext context,
  HubService service, {
  required String source,
}) {
  context.read<HomeHubCubit>().serviceTapped(
    service.analyticsName,
    source: source,
    soon: service.soon,
  );
  final route = service.route;
  if (route == null) {
    DonySnackbar.show(context, message: context.l10n.homeHubSoonMessage);
    return;
  }
  if (service.tab) {
    context.go(route);
  } else {
    unawaited(context.push<Object?>(route));
  }
}

/// Hauteur de ligne des libellés de service.
const double _kLabelLineHeight = 1.25;

/// Pastille ronde + libellé d'un service. Largeur fixe : la rangée défile.
/// Toutes les tuiles ont la même hauteur : le libellé a toujours la place de
/// deux lignes.
class HubServiceTile extends StatelessWidget {
  const HubServiceTile({
    super.key,
    required this.service,
    required this.onTap,
    this.width = 80,
  });

  final HubService service;
  final VoidCallback onTap;
  final double width;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final (bg, fg) = switch (service.tone) {
      HubServiceTone.blue => (cs.primaryContainer, cs.primary),
      HubServiceTone.terra => (cs.secondaryContainer, cs.secondary),
      HubServiceTone.neutral => (
        cs.surfaceContainerHighest,
        cs.onSurfaceVariant,
      ),
    };
    final label = service.label(context.l10n);
    final labelStyle = tt.bodySmall?.copyWith(
      fontWeight: FontWeight.w600,
      color: cs.onSurface,
      height: _kLabelLineHeight,
    );
    // Toujours la place de deux lignes, centrée en haut : les libellés d'une
    // ligne et de deux lignes gardent leurs icônes et leur bas alignés.
    final labelHeight =
        MediaQuery.textScalerOf(context).scale(labelStyle?.fontSize ?? 12) *
        _kLabelLineHeight *
        2;
    return Semantics(
      button: true,
      label: service.soon ? '$label, ${context.l10n.homeHubSoon}' : label,
      excludeSemantics: true,
      child: InkWell(
        key: Key('hub-service-${service.analyticsName}'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(DonyRadius.md),
        child: SizedBox(
          width: width,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: DonySpacing.xs),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        color: bg,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: DonyIcon(service.iconName, size: 26, color: fg),
                    ),
                    if (service.soon)
                      Positioned(
                        top: -6,
                        right: -14,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: DonySpacing.sm - 2,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: cs.onSurface,
                            borderRadius: BorderRadius.circular(
                              DonyRadius.full,
                            ),
                          ),
                          child: Text(
                            context.l10n.homeHubSoon,
                            style: tt.labelSmall?.copyWith(color: cs.surface),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: DonySpacing.sm),
                SizedBox(
                  height: labelHeight,
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: labelStyle,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Feuille « Tous les services », rangée par familles. Le service choisi
/// s'ouvre après la fermeture de la feuille, depuis l'écran appelant.
Future<void> showHubAllServices(
  BuildContext context, {
  required bool flights,
  required bool shopping,
}) async {
  final cubit = context.read<HomeHubCubit>()..allServicesOpened();
  final picked = await DonyBottomSheet.show<HubService>(
    context,
    title: context.l10n.homeHubAllServicesTitle,
    analyticsName: 'home/all-services',
    wrapper: (child) => BlocProvider.value(value: cubit, child: child),
    child: _AllServicesBody(flights: flights, shopping: shopping),
  );
  if (picked != null && context.mounted) {
    openHubService(context, picked, source: 'sheet');
  }
}

class _AllServicesBody extends StatelessWidget {
  const _AllServicesBody({required this.flights, required this.shopping});

  final bool flights;
  final bool shopping;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (title, services) in hubServiceFamilies(
          flights: flights,
          shopping: shopping,
        ))
          if (services.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.only(
                top: DonySpacing.base,
                bottom: DonySpacing.sm,
              ),
              child: Text(
                title(l),
                style: tt.titleMedium?.copyWith(color: cs.onSurfaceVariant),
              ),
            ),
            LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth / 4;
                return Wrap(
                  runSpacing: DonySpacing.base,
                  children: [
                    for (final s in services)
                      HubServiceTile(
                        service: s,
                        width: width,
                        onTap: () => s.soon
                            ? openHubService(context, s, source: 'sheet')
                            : context.pop(s),
                      ),
                  ],
                );
              },
            ),
          ],
        const SizedBox(height: DonySpacing.xl),
      ],
    );
  }
}
