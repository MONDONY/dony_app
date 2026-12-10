import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/get_it_safe.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/core/utils/maybe_read.dart';
import 'package:dony/features/auth/bloc/auth_bloc.dart';
import 'package:dony/features/auth/bloc/auth_event.dart';
import 'package:dony/features/auth/bloc/auth_state.dart';
import 'package:dony/features/auth/data/models/user_model.dart';
import 'package:dony/features/company_stores/bloc/stores_bloc.dart';
import 'package:dony/features/company_stores/bloc/team_bloc.dart';
import 'package:dony/features/company_stores/data/company_account.dart';
import 'package:dony/features/gp_pro/bloc/gp_pro_cubit.dart';
import 'package:dony/features/gp_pro/bloc/gp_pro_state.dart';
import 'package:dony/features/gp_pro/bloc/gp_pro_status_signal.dart';
import 'package:dony/features/gp_pro/data/models/gp_pro_status.dart';
import 'package:dony/features/profile/bloc/profile_refresh_signal.dart';
import 'package:dony/features/profile/presentation/widgets/profile_sections.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// Où en est le voyageur avec le badge GP Pro, tel que la ligne le dit.
enum ProfileGpProState {
  /// Première lecture de la demande en cours : ligne neutre, ni « Devenir GP
  /// Pro » ni pastille (on ne sait pas encore).
  loading('loading'),

  /// Pas GP Pro, aucune demande ouverte : « Devenir GP Pro ».
  none('none'),

  /// Demande ouverte (en attente de l'identité ou de l'équipe).
  open('open'),

  /// Badge accordé.
  active('active');

  const ProfileGpProState(this.wire);

  /// Valeur de la propriété `state` de l'événement de tap.
  final String wire;
}

/// Section « GP PRO » de l'écran Profil, entre « Argent » et « Ma réputation » :
/// une ligne qui ouvre `/profile/gp-pro`, dont le libellé suit l'état.
///
/// - GP Pro validé (`user.gpPro`, déjà dans le profil : aucune lecture réseau) :
///   « GP Pro », pastille « Actif » ;
/// - sinon, la demande est lue une fois (`GpProCubit.load`, comme la ligne
///   « Statut de voyageur » de « Modifier le profil ») : ouverte, la ligne dit
///   « Demande GP Pro », pastille « En validation » ; sinon « Devenir GP Pro ».
///
/// Une lecture qui échoue, ou un cubit absent du graphe, retombe sur « Devenir
/// GP Pro » : la ligne reste utilisable, jamais d'erreur affichée.
///
/// Une société (GP Pro avec raison sociale et pays, [isCompanyAccount]) voit
/// en plus « Mes magasins » et « Mon équipe » sous la ligne GP Pro, seulement
/// si le serveur propose la fonction : un back sans elle laisse la section
/// telle quelle.
class ProfileGpProSection extends StatelessWidget {
  const ProfileGpProSection({super.key, required this.user});

  final UserModel? user;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final l = context.l10n;
    final user = this.user;
    final company = isCompanyAccount(user) && getIt.isRegistered<StoresBloc>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ProfileSectionLabel(label: l.profileSectionGpPro, cs: cs),
        ProfileListSection(
          tiles: [
            if (company)
              MultiBlocProvider(
                // Un autre compte : une autre lecture.
                key: ValueKey('profile-stores-${user!.id}'),
                providers: [
                  BlocProvider<StoresBloc>(
                    create: (_) =>
                        getIt<StoresBloc>()..add(const StoresListRequested()),
                  ),
                  // L'équipe n'est lue qu'une fois les magasins reçus : un
                  // back sans la fonction ne reçoit aucune autre requête.
                  if (getIt.isRegistered<TeamBloc>())
                    BlocProvider<TeamBloc>(create: (_) => getIt<TeamBloc>()),
                ],
                child: const _CompanyRefresher(child: _CompanyRows()),
              )
            else
              _row(context),
            if (user?.gpPro ?? false) const _VitrineRow(),
          ],
        ),
      ],
    );
  }

  Widget _row(BuildContext context) {
    if (user?.gpPro ?? false) {
      return const _GpProRow(state: ProfileGpProState.active);
    }
    // Un cubit à lire seulement quand le profil ne dit pas déjà « GP Pro ».
    if (!getIt.isRegistered<GpProCubit>()) {
      return const _GpProRow(state: ProfileGpProState.none);
    }
    return BlocProvider<GpProCubit>(
      create: (_) => getIt<GpProCubit>()..load(),
      child: _StatusRefresher(
        child: BlocBuilder<GpProCubit, GpProCubitState>(
          buildWhen: (p, c) => p.status != c.status || p.load != c.load,
          builder: (context, s) => _GpProRow(
            state: switch ((s.status, s.load)) {
              (final status?, _) when status.isOpen => ProfileGpProState.open,
              // Badge accordé mais profil local pas encore rafraîchi.
              (final status?, _) when status.state == GpProState.active =>
                ProfileGpProState.active,
              (null, GpProLoadStatus.loading) => ProfileGpProState.loading,
              _ => ProfileGpProState.none,
            },
          ),
        ),
      ),
    );
  }
}

/// Relit la demande quand elle a pu changer, l'onglet Profil restant en mémoire
/// d'une visite à l'autre : un nouveau profil de l'`AuthBloc`, un changement de
/// statut GP Pro ([gpProStatusChanged], quel que soit l'écran d'où il vient), la
/// reprise de l'app. `GpProCubit.load` ignore un appel pendant une lecture en
/// cours : pas de requêtes en rafale. Le `State` ne porte que des abonnements,
/// jamais d'état d'écran (aucun `setState`).
class _StatusRefresher extends StatefulWidget {
  const _StatusRefresher({required this.child});

  final Widget child;

  @override
  State<_StatusRefresher> createState() => _StatusRefresherState();
}

class _StatusRefresherState extends State<_StatusRefresher>
    with WidgetsBindingObserver {
  /// Dernier utilisateur connecté vu : un état transitoire de l'`AuthBloc`
  /// (chargement, erreur, déconnexion) n'est pas un nouveau profil.
  UserModel? _lastUser;

  @override
  void initState() {
    super.initState();
    _lastUser = maybeRead<AuthBloc>(context)?.state.currentUser;
    WidgetsBinding.instance.addObserver(this);
    gpProStatusChanged.addListener(_reload);
  }

  @override
  void dispose() {
    gpProStatusChanged.removeListener(_reload);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _reload();
  }

  void _reload() {
    if (!mounted) return;
    final cubit = maybeRead<GpProCubit>(context);
    if (cubit != null && !cubit.isClosed) unawaited(cubit.load());
  }

  @override
  Widget build(BuildContext context) {
    final auth = maybeRead<AuthBloc>(context);
    if (auth == null) return widget.child;
    return BlocListener<AuthBloc, AuthState>(
      // Seulement un autre compte ou un badge qui change : pas sur
      // Updated(u), Loading, Updated(u), ni à la déconnexion.
      listenWhen: (prev, curr) {
        final user = curr.currentUser;
        if (user == null) return false;
        final last = _lastUser;
        _lastUser = user;
        return last != null && (last.id != user.id || last.gpPro != user.gpPro);
      },
      listener: (_, _) => _reload(),
      child: widget.child,
    );
  }
}

class _GpProRow extends StatelessWidget {
  const _GpProRow({required this.state, this.showDivider = false});

  final ProfileGpProState state;

  /// Une ligne suit (« Mes magasins ») : séparateur sous la ligne GP Pro.
  final bool showDivider;

  Future<void> _open(BuildContext context) async {
    final analytics = getItSafe<AnalyticsService>();
    if (analytics != null) {
      unawaited(
        analytics.logEvent(
          AnalyticsEvents.profileGpProRowTapped,
          properties: {'state': state.wire},
        ),
      );
    }
    final auth = maybeRead<AuthBloc>(context);
    final cubit = maybeRead<GpProCubit>(context);
    await context.push<void>('/profile/gp-pro');
    // Au retour : une demande a pu partir ou être décidée, le badge a pu
    // changer. Le profil et la ligne se relisent.
    if (auth != null && !auth.isClosed) {
      auth.add(const AuthProfileRefreshRequested());
    }
    if (cubit != null && !cubit.isClosed) await cubit.load();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final l = context.l10n;
    final active = state == ProfileGpProState.active;
    final open = state == ProfileGpProState.open;
    final label = switch (state) {
      ProfileGpProState.loading => l.gpProBadgeLabel,
      ProfileGpProState.none => l.profileGpProBecome,
      ProfileGpProState.open => l.profileGpProApplication,
      // La section s'appelle déjà « GP Pro » (nouveau style, lot 2c).
      ProfileGpProState.active => l.profileGpProActiveLabel,
    };
    final pill = switch (state) {
      ProfileGpProState.loading || ProfileGpProState.none => null,
      ProfileGpProState.open => l.profileTravelerStatusPending,
      ProfileGpProState.active => l.profileGpProActivePill,
    };
    return DonyListTile(
      key: const Key('profile-gp-pro-row'),
      iconAsset: 'badge-check',
      iconColor: active ? cs.success : cs.primary,
      iconBgColor: active ? cs.successLight : cs.primaryContainer,
      label: label,
      subtitle: state == ProfileGpProState.none
          ? l.profileGpProBecomeSubtitle
          : null,
      trailing: pill == null
          ? null
          : _StatePill(
              label: pill,
              background: open ? cs.warningLight : cs.successLight,
              foreground: open ? cs.warning : cs.success,
            ),
      showDivider: showDivider,
      onTap: () => unawaited(_open(context)),
    );
  }
}

/// Relit les magasins et l'équipe d'une société quand leur première lecture
/// a échoué (hors ligne à l'ouverture de Moi) : au retour de l'app au premier
/// plan et au rafraîchissement de Moi ([profileRefreshRequested]). Une liste
/// déjà lue, en cours de lecture ou absente du serveur n'est pas relue. Le
/// `State` ne porte que des abonnements, jamais d'état d'écran.
class _CompanyRefresher extends StatefulWidget {
  const _CompanyRefresher({required this.child});

  final Widget child;

  @override
  State<_CompanyRefresher> createState() => _CompanyRefresherState();
}

class _CompanyRefresherState extends State<_CompanyRefresher>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    profileRefreshRequested.addListener(_retryFailed);
  }

  @override
  void dispose() {
    profileRefreshRequested.removeListener(_retryFailed);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _retryFailed();
  }

  void _retryFailed() {
    if (!mounted) return;
    final stores = maybeRead<StoresBloc>(context);
    if (stores == null || stores.isClosed) return;
    if (stores.state.status == StoresStatus.failure) {
      // L'équipe suit les magasins (voir [_CompanyRows]).
      stores.add(const StoresListRequested());
      return;
    }
    final team = maybeRead<TeamBloc>(context);
    if (stores.state.status == StoresStatus.loaded &&
        team != null &&
        !team.isClosed &&
        team.state.status == TeamStatus.failure) {
      team.add(const TeamListRequested(membersOnly: true));
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Lignes d'une société : « GP Pro » (badge accordé), puis « Mes magasins »
/// et « Mon équipe », chacune seulement quand sa liste a répondu. Pendant la
/// lecture, en cas d'échec (hors ligne, délai, 5xx) ou si le serveur n'a pas
/// la fonction, la ligne n'apparaît pas : jamais une ligne qui mène à un
/// écran en erreur. Une relecture garde la dernière liste connue (rien ne
/// clignote). L'équipe est lue dès que les magasins ont répondu.
class _CompanyRows extends StatelessWidget {
  const _CompanyRows();

  @override
  Widget build(BuildContext context) {
    final team = maybeRead<TeamBloc>(context);
    return BlocConsumer<StoresBloc, StoresState>(
      listenWhen: (p, c) =>
          p.status != StoresStatus.loaded && c.status == StoresStatus.loaded,
      listener: (context, _) {
        if (team != null && !team.isClosed) {
          team.add(const TeamListRequested(membersOnly: true));
        }
      },
      buildWhen: (p, c) => p.status != c.status || p.stores != c.stores,
      builder: (context, state) {
        final storesVisible = state.status == StoresStatus.loaded;
        Widget rows({TeamState? team}) {
          final teamVisible =
              storesVisible && team?.status == TeamStatus.loaded;
          return Column(
            children: [
              _GpProRow(
                state: ProfileGpProState.active,
                showDivider: storesVisible,
              ),
              if (storesVisible)
                _StoresRow(
                  count: state.stores.length,
                  showDivider: teamVisible,
                ),
              if (teamVisible) _TeamRow(team: team!),
            ],
          );
        }

        if (team == null) return rows();
        return BlocBuilder<TeamBloc, TeamState>(
          buildWhen: (p, c) => p.status != c.status || p.members != c.members,
          builder: (context, teamState) => rows(team: teamState),
        );
      },
    );
  }
}

/// « Mes magasins » : ouvre `/profile/stores`, relit le nombre au retour.
class _StoresRow extends StatelessWidget {
  const _StoresRow({required this.count, this.showDivider = false});

  /// Magasins actifs.
  final int count;

  /// « Mon équipe » suit.
  final bool showDivider;

  Future<void> _open(BuildContext context) async {
    final bloc = context.read<StoresBloc>();
    await context.push<void>('/profile/stores');
    if (!bloc.isClosed) bloc.add(const StoresListRequested());
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final l = context.l10n;
    return DonyListTile(
      key: const Key('profile-stores-row'),
      iconAsset: 'store',
      iconColor: cs.primary,
      iconBgColor: cs.primaryContainer,
      label: l.companyStoresTitle,
      subtitle: l.companyStoresRowSubtitle(count),
      showDivider: showDivider,
      onTap: () => unawaited(_open(context)),
    );
  }
}

/// « Mon équipe » : « 3 voyageurs et 2 magasiniers » et, s'il y en a, la
/// pastille « 1 à confirmer ». Ouvre `/profile/team`, relit l'équipe au
/// retour.
class _TeamRow extends StatelessWidget {
  const _TeamRow({required this.team});

  final TeamState team;

  Future<void> _open(BuildContext context) async {
    final bloc = context.read<TeamBloc>();
    await context.push<void>('/profile/team');
    if (!bloc.isClosed) bloc.add(const TeamListRequested(membersOnly: true));
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final l = context.l10n;
    final travelers = team.travelers.length;
    final storekeepers = team.storekeepers.length;
    final pending = team.pendingConfirmation.length;
    final subtitle = switch ((travelers, storekeepers)) {
      (0, 0) => l.companyTeamRowEmpty,
      (_, 0) => l.companyTeamRowTravelers(travelers),
      (0, _) => l.companyTeamRowStorekeepers(storekeepers),
      _ => l.companyTeamRowBoth(
        l.companyTeamRowTravelers(travelers),
        l.companyTeamRowStorekeepers(storekeepers),
      ),
    };
    return DonyListTile(
      key: const Key('profile-team-row'),
      iconAsset: 'users',
      iconColor: cs.secondary,
      iconBgColor: cs.secondary.withValues(alpha: 0.12),
      label: l.companyTeamTitle,
      subtitle: subtitle,
      trailing: pending == 0
          ? null
          : _StatePill(
              label: l.companyTeamRowPending(pending),
              background: cs.warningLight,
              foreground: cs.warning,
              large: true,
            ),
      showDivider: false,
      onTap: () => unawaited(_open(context)),
    );
  }
}

class _StatePill extends StatelessWidget {
  const _StatePill({
    required this.label,
    required this.background,
    required this.foreground,
    this.large = false,
  });

  final String label;
  final Color background;
  final Color foreground;

  /// Texte à 14 px : une information à lire (« 1 à confirmer »), pas un
  /// simple état.
  final bool large;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: DonySpacing.sm,
        vertical: DonySpacing.xxs + 1,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(DonyRadius.full),
      ),
      child: Text(
        label,
        maxLines: 1,
        softWrap: false,
        style: (large ? tt.labelLarge : tt.labelSmall)?.copyWith(
          color: foreground,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// « Ma vitrine » : affiche, phrase et prix que voient les clients d'un GP Pro.
class _VitrineRow extends StatelessWidget {
  const _VitrineRow();

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final l = context.l10n;
    return DonyListTile(
      key: const Key('profile-vitrine-row'),
      iconAsset: 'image',
      iconColor: cs.primary,
      iconBgColor: cs.primaryContainer,
      label: l.vitrineTitle,
      subtitle: l.vitrineRowSubtitle,
      showDivider: false,
      onTap: () => unawaited(context.push<void>('/profile/vitrine')),
    );
  }
}
