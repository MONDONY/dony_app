import 'package:dony/core/design/design_system.dart';
import 'package:dony/features/company_stores/data/models/team_member_model.dart';
import 'package:dony/features/store_work/bloc/memberships_cubit.dart';
import 'package:dony/features/store_work/data/models/store_parcel_model.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// Tuile « Mes trajets à faire » d'un voyageur d'équipe (T10), posée dans la
/// ligne de sa société. `null` : pas de tuile.
typedef WorkCarrierTileBuilder =
    Widget? Function(BuildContext context, MembershipModel membership);

/// « Mes trajets à faire » du voyageur d'équipe.
const carrierTripsRoute = '/work/carrier-trips';

/// « Mon trajet » : un trajet confié au voyageur.
String carrierTripRoute(String announcementId) =>
    '$carrierTripsRoute/$announcementId';

/// Ligne « Mes trajets à faire » (maquette 12) dans la ligne de la société
/// [membership] : seulement si la route existe côté back
/// ([MembershipsState.carrierTripCounts] non nul), avec le nombre de trajets
/// confiés par cette société. Aucun trajet : la ligne reste et mène à
/// l'état vide, qui explique d'où viendront les trajets.
Widget? carrierTripsTile(BuildContext context, MembershipModel membership) {
  final cubit = context.read<MembershipsCubit>();
  final counts = cubit.state.carrierTripCounts;
  if (counts == null) return null;
  final l = context.l10n;
  final cs = Theme.of(context).colorScheme;
  final count = counts[membership.companyId] ?? 0;
  return DonyActionTile(
    key: Key('work-tile-carrier-${membership.companyId}'),
    iconName: 'route',
    label: l.carrierTripsTileTitle,
    subtitle: l.carrierTripsTileSubtitle,
    color: cs.primary,
    badge: count > 0
        ? _CountPill(count: count, title: l.carrierTripsTileTitle)
        : null,
    onTap: () {
      cubit.trackCarrierTripsOpened(membership.companyId);
      context.push(carrierTripsRoute);
    },
  );
}

/// Route de « Colis du magasin » sur l'onglet [tab].
String storeParcelsRoute(String storeId, StoreParcelTab tab) =>
    '/work/stores/$storeId/parcels?tab=${tab.analyticsName}';

/// Mode Valider de Suivi sur le magasin [storeId], en route POUSSÉE : la
/// flèche retour ramène d'où l'on vient, et l'onglet Suivi d'un voyageur
/// qui est aussi magasinier garde ses trajets.
String storeScanRoute(String storeId) => '/tracking/store/$storeId';

/// Bloc « Je travaille pour {société} » d'Activités (maquette 11) : une ligne
/// par magasin dont l'utilisateur est magasinier, avec « Colis à recevoir »,
/// « Colis à livrer » (et leurs compteurs) et « Scanner un colis ».
///
/// Lit le [MembershipsCubit] du contexte s'il y en a un ; rien n'apparaît
/// sans équipe, sans magasin, sur un back sans la fonction ou en échec.
/// [carrierTile] : ligne voyageur « Mes trajets à faire » ([carrierTripsTile]
/// par défaut, `null` pour s'en passer).
class WorkBlock extends StatelessWidget {
  const WorkBlock({super.key, this.carrierTile = carrierTripsTile});

  final WorkCarrierTileBuilder? carrierTile;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<MembershipsCubit?>();
    if (cubit == null) return const SizedBox.shrink();
    return BlocBuilder<MembershipsCubit, MembershipsState>(
      bloc: cubit,
      builder: (context, state) {
        final keepers = state.storekeeperMemberships;
        final carrierTiles = <String, List<Widget>>{};
        final carrierOnly = <MembershipModel>[];
        final builder = carrierTile;
        if (builder != null && state.status == MembershipsStatus.loaded) {
          for (final m in state.travelerMemberships) {
            final tile = builder(context, m);
            if (tile == null) continue;
            carrierTiles.putIfAbsent(m.companyId, () => []).add(tile);
            if (!keepers.any((k) => k.companyId == m.companyId) &&
                !carrierOnly.any((c) => c.companyId == m.companyId)) {
              carrierOnly.add(m);
            }
          }
        }
        if (state.status != MembershipsStatus.loaded ||
            (keepers.isEmpty && carrierOnly.isEmpty)) {
          return const SizedBox.shrink();
        }
        // Les tuiles voyageur d'une société vont dans sa première ligne.
        final placed = <String>{};
        List<Widget> extrasFor(String companyId) =>
            placed.add(companyId) ? carrierTiles[companyId] ?? [] : const [];
        return Column(
          key: const Key('work-block'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final m in keepers)
              _WorkRow(
                key: Key('work-row-${m.storeId}'),
                membership: m,
                counts: state.counts[m.storeId],
                cubit: cubit,
                extraTiles: extrasFor(m.companyId),
              ),
            for (final m in carrierOnly)
              _WorkRow(
                key: Key('work-row-company-${m.companyId}'),
                membership: m,
                cubit: cubit,
                extraTiles: extrasFor(m.companyId),
              ),
          ],
        );
      },
    );
  }
}

class _WorkRow extends StatelessWidget {
  const _WorkRow({
    super.key,
    required this.membership,
    required this.cubit,
    this.counts,
    this.extraTiles = const [],
  });

  final MembershipModel membership;
  final MembershipsCubit cubit;
  final StoreParcelCounts? counts;
  final List<Widget> extraTiles;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final company = membership.companyName.trim();
    final storeName = membership.storeName?.trim() ?? '';
    final storeId = membership.isStorekeeper ? membership.storeId : null;

    final tiles = <Widget>[
      if (storeId != null) ...[
        DonyActionTile(
          key: Key('work-tile-receive-$storeId'),
          iconName: 'package',
          label: l.workTileToReceiveTitle,
          subtitle: l.workTileToReceiveSubtitle,
          color: cs.primary,
          badge: _CountPill(
            count: counts?.toReceive,
            title: l.workTileToReceiveTitle,
          ),
          onTap: () {
            cubit.trackParcelsOpened(StoreParcelTab.toReceive);
            context.push(
              storeParcelsRoute(storeId, StoreParcelTab.toReceive),
              extra: membership,
            );
          },
        ),
        DonyActionTile(
          key: Key('work-tile-deliver-$storeId'),
          iconName: 'circle-check',
          label: l.workTileToDeliverTitle,
          subtitle: l.workTileToDeliverSubtitle,
          color: cs.success,
          badge: _CountPill(
            count: counts?.toDeliver,
            title: l.workTileToDeliverTitle,
          ),
          onTap: () {
            cubit.trackParcelsOpened(StoreParcelTab.toDeliver);
            context.push(
              storeParcelsRoute(storeId, StoreParcelTab.toDeliver),
              extra: membership,
            );
          },
        ),
        DonyActionTile(
          key: Key('work-tile-scan-$storeId'),
          iconName: 'scan-line',
          label: l.workTileScanTitle,
          subtitle: l.workTileScanSubtitle,
          color: cs.secondary,
          onTap: () {
            cubit.trackScanOpened();
            context.push(storeScanRoute(storeId));
          },
        ),
      ],
      ...extraTiles,
    ];

    return Padding(
      padding: const EdgeInsets.only(bottom: DonySpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              DonyIconContainer(
                iconAsset: 'store',
                size: DonyIconContainerSize.sm,
                backgroundColor: cs.primary.withValues(alpha: 0.12),
                iconColor: cs.primary,
                borderRadius: DonyRadius.iconBtn,
              ),
              const SizedBox(width: DonySpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      company.isEmpty
                          ? l.workBlockTitleFallback
                          : l.workBlockTitle(company),
                      style: tt.titleMedium,
                    ),
                    if (storeName.isNotEmpty)
                      Text(
                        storeName,
                        style: tt.bodyMedium?.copyWith(
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: DonySpacing.md),
          for (var i = 0; i < tiles.length; i += 2) ...[
            if (i > 0) const SizedBox(height: DonySpacing.md),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: tiles[i]),
                  const SizedBox(width: DonySpacing.md),
                  Expanded(
                    child: i + 1 < tiles.length
                        ? tiles[i + 1]
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Nombre de colis d'une tuile ; rien tant qu'il est inconnu.
class _CountPill extends StatelessWidget {
  const _CountPill({required this.count, required this.title});

  final int? count;
  final String title;

  @override
  Widget build(BuildContext context) {
    final value = count;
    if (value == null) return const SizedBox.shrink();
    final cs = Theme.of(context).colorScheme;
    return Semantics(
      label: context.l10n.workTileCountSemantics(title, value),
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: DonySpacing.sm,
          vertical: 2,
        ),
        decoration: BoxDecoration(
          color: cs.primaryContainer,
          borderRadius: BorderRadius.circular(DonyRadius.full),
        ),
        child: Text(
          '$value',
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
            color: cs.primary,
            fontWeight: FontWeight.w700,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ),
    );
  }
}
