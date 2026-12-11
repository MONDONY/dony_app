import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/external_parcels/bloc/my_external_parcels_cubit.dart';
import 'package:dony/features/matching/bloc/bid_bloc.dart';
import 'package:dony/features/matching/presentation/screens/shipment_list_screen.dart';
import 'package:dony/features/matching/presentation/widgets/activity_header_widgets.dart';
import 'package:dony/features/package_request/bloc/negotiation_list_bloc.dart';
import 'package:dony/features/package_request/bloc/package_request_bloc.dart';
import 'package:dony/features/package_request/data/models/package_request.dart';
import 'package:dony/features/package_request/presentation/screens/sender/my_package_requests_screen.dart';
import 'package:dony/features/video_modal/data/models/video_modal_campaign.dart';
import 'package:dony/features/video_modal/presentation/video_modal_gate.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// Volet affiché par [MesColisScreen].
enum MesColisTab {
  /// Envois acceptés par un voyageur — le colis a trouvé son transporteur.
  enRoute,

  /// Demandes d'envoi publiées, encore en recherche d'un voyageur.
  publies,
}

/// Écran « Mes colis » — le parcours expéditeur en une seule destination.
///
/// Les deux volets partitionnent exactement les colis de l'expéditeur :
/// « Publiés » liste les demandes encore en recherche (`isSearchRequest`, qui
/// écarte ACCEPTED et COMPLETED) et « En route » les envois qui ont trouvé
/// leur voyageur. Ce volet « Publiés » vivait auparavant derrière le toggle
/// « Envoyées » de l'écran Demandes, au milieu d'un écran voyageur ; il
/// rejoint ici la liste qui parle du même objet.
class MesColisScreen extends StatelessWidget {
  const MesColisScreen({
    super.key,
    this.initialTab = MesColisTab.enRoute,
    this.initialStatuses = const {},
  });

  /// Volet ouvert à l'arrivée — permet à un appelant de viser « Publiés ».
  final MesColisTab initialTab;

  /// Statuts amorcés dans la liste d'envois (ex. `{'COMPLETED'}` depuis
  /// `/envois?status=delivered`). Vide : « Tous », comme avant.
  final Set<String> initialStatuses;

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        // ShipmentListScreen lit le BidBloc depuis son parent et déclenche
        // lui-même son chargement : pas d'event à ajouter ici.
        BlocProvider(create: (_) => getIt<BidBloc>()),
        // Colis hors Yadony rattachés au compte : lus et affichés par la liste
        // d'envois, qui se relit sur les mêmes déclencheurs que le BidBloc.
        // Fonction éteinte (404) : la liste reste telle qu'avant.
        BlocProvider(create: (_) => getIt<MyExternalParcelsCubit>()),
        // Singletons partagés avec le hub Activités : `.value` (ne pas les
        // fermer au pop, la tuile « Mes colis » en dépend).
        BlocProvider.value(value: getIt<PackageRequestBloc>()),
        BlocProvider.value(value: getIt<NegotiationListBloc>()),
      ],
      child: _MesColisView(
        initialTab: initialTab,
        initialStatuses: initialStatuses,
      ),
    );
  }
}

/// Variante de test : les blocs sont fournis par le contexte parent.
@visibleForTesting
class MesColisScreenTesting extends StatelessWidget {
  const MesColisScreenTesting({
    super.key,
    this.initialTab = MesColisTab.enRoute,
    this.initialStatuses = const {},
  });

  final MesColisTab initialTab;
  final Set<String> initialStatuses;

  @override
  Widget build(BuildContext context) =>
      _MesColisView(initialTab: initialTab, initialStatuses: initialStatuses);
}

class _MesColisView extends StatefulWidget {
  const _MesColisView({
    required this.initialTab,
    required this.initialStatuses,
  });

  final MesColisTab initialTab;
  final Set<String> initialStatuses;

  @override
  State<_MesColisView> createState() => _MesColisViewState();
}

class _MesColisViewState extends State<_MesColisView> {
  late MesColisTab _tab = widget.initialTab;

  @override
  void initState() {
    super.initState();
    context.read<PackageRequestBloc>().add(const FetchMyRequests());
    // Le badge du volet « Publiés » compte les discussions non lues : il faut
    // la liste des fils, comme le faisait le volet « Envoyées » d'où il vient.
    context.read<NegotiationListBloc>().add(
      const NegotiationListRefreshRequested(),
    );
  }

  void _selectTab(MesColisTab tab) {
    if (tab == _tab) return;
    setState(() => _tab = tab);
  }

  /// Même geste que la pill « Envoyer » de la liste d'envois : l'écran d'intro
  /// (engagements) puis le wizard. L'identité se vérifie au clic sur
  /// « Publier ».
  Future<void> _onNewRequest() async {
    unawaited(
      getIt<AnalyticsService>().logEvent(
        AnalyticsEvents.shipmentNewRequestOpened,
      ),
    );
    final proceed = await VideoModalGate.before(
      context,
      VideoModalTrigger.sendParcel,
    );
    if (!proceed || !mounted) return;
    unawaited(context.push('/parcels/send-intro'));
  }

  @override
  Widget build(BuildContext context) {
    final hp = DonyLayout.hPadding(context);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _MesColisHeader(onNewRequest: _onNewRequest),
            Padding(
              padding: EdgeInsets.fromLTRB(
                hp,
                DonySpacing.md,
                hp,
                DonySpacing.sm,
              ),
              // Le badge du volet « Publiés » compte les discussions de prix
              // non lues sur mes demandes : le signal exact que portait le
              // volet « Envoyées » avant son déménagement.
              child: BlocBuilder<PackageRequestBloc, PackageRequestState>(
                builder: (context, prState) =>
                    BlocBuilder<NegotiationListBloc, NegotiationListState>(
                      // En route / Publiés : bascule partagée du DS.
                      builder: (context, negoState) =>
                          DonySegmentedControl<MesColisTab>(
                            selected: _tab,
                            onSelect: _selectTab,
                            segments: [
                              DonySegment(
                                key: const Key('mes-colis-tab-en-route'),
                                value: MesColisTab.enRoute,
                                label: context.l10n.shipmentTabEnRouteLabel,
                              ),
                              DonySegment(
                                key: const Key('mes-colis-tab-publies'),
                                value: MesColisTab.publies,
                                label: context.l10n.shipmentTabPubliesLabel,
                                count: negosNonLuesSurMesColis(
                                  prState,
                                  negoState,
                                ),
                              ),
                            ],
                          ),
                    ),
              ),
            ),
            // IndexedStack, pas un switch : basculer de volet ne doit pas
            // redéclencher le refetch forcé de la liste d'envois (le hub
            // throttle déjà ses rechargements pour ne pas épuiser le
            // rate-limit nginx), ni perdre la recherche en cours de l'autre
            // volet.
            Expanded(
              child: IndexedStack(
                key: const Key('mes-colis-body'),
                index: _tab.index,
                children: [
                  ShipmentListScreen(initialStatuses: widget.initialStatuses),
                  const MyPackageRequestsBody(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Discussions de prix non lues portant sur mes demandes publiées.
///
/// Partagé avec la tuile « Mes colis » du hub, pour que la pastille du hub et
/// le badge du volet désignent la même chose. On compte des non-lus, pas des
/// demandes en négociation : un badge qui ne retombe jamais n'est plus un
/// signal d'attention.
int negosNonLuesSurMesColis(
  PackageRequestState requestState,
  NegotiationListState negotiationState,
) => negotiationState.unreadCountForRequests(
  requestState.requests.map((r) => r.id).toSet(),
);

/// Nombre de colis publiés encore en recherche d'un voyageur.
///
/// Volontairement restreint à OPEN et NEGOTIATING : un brouillon n'est pas
/// publié, et une demande expirée ou annulée n'a plus rien en cours.
int colisPublies(PackageRequestState state) => state.requests
    .where(
      (r) =>
          r.status == PackageRequestStatus.open ||
          r.status == PackageRequestStatus.negotiating,
    )
    .length;

// ── Header ───────────────────────────────────────────────────────────────────

/// Reprend l'anatomie du header de la liste d'envois (surface claire, titre
/// encre, liseré bas, pill « Envoyer ») : seul le titre change, l'écran couvre
/// désormais les deux volets.
class _MesColisHeader extends StatelessWidget {
  const _MesColisHeader({required this.onNewRequest});

  final VoidCallback onNewRequest;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final canGoBack = context.canPop();

    return Container(
      color: cs.surface,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: kToolbarHeight,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                DonySpacing.xs,
                0,
                DonySpacing.base,
                0,
              ),
              child: Row(
                children: [
                  if (canGoBack)
                    const DonyAppBarBackButton()
                  else
                    const SizedBox(width: DonySpacing.base),
                  const SizedBox(width: DonySpacing.xs),
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        context.l10n.shipmentMesColisHeaderTitle,
                        maxLines: 1,
                        style: DonyTypography.tabTitle.copyWith(
                          color: cs.onSurface,
                        ),
                      ),
                    ),
                  ),
                  // Header maison (pas de DonyAppBar) : le scarabée de
                  // signalement se pose à la main, à gauche de l'action
                  // principale pour la laisser au bord.
                  const DonyFeedbackButton(),
                  const SizedBox(width: DonySpacing.xs),
                  HeaderPill(
                    key: const Key('mes-colis-new-request'),
                    label: context.l10n.commonSend,
                    iconAsset: 'package',
                    style: HeaderPillStyle.warm,
                    onTap: onNewRequest,
                  ),
                ],
              ),
            ),
          ),
          Container(height: 1, color: cs.outline),
        ],
      ),
    );
  }
}
