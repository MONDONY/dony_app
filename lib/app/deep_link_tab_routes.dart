import 'package:dony/app/external_parcel_deep_link.dart'
    show kExternalParcelLinkRoute;
import 'package:dony/features/notifications/notification_route_resolver.dart'
    show isShellTabRoute;

/// Routes d'un onglet du shell portant un paramètre (`/tracking?mode=…`) que
/// les liens profonds ouvrent par `go` et non par `push`. [isShellTabRoute] ne
/// reconnaît que le chemin nu (`/tracking`) : sans cette liste, un lien
/// empilerait une seconde instance de l'onglet par-dessus la première.
///
/// Liste fermée : les autres routes de la forme `/tracking?…` (notifications)
/// gardent leur navigation d'aujourd'hui.
const Set<String> kDeepLinkTabRoutesWithParams = {kExternalParcelLinkRoute};

/// `true` si [route] s'ouvre par `go` : onglet du shell ou route de
/// [kDeepLinkTabRoutesWithParams].
bool isDeepLinkTabRoute(String route) =>
    isShellTabRoute(route) || kDeepLinkTabRoutesWithParams.contains(route);
