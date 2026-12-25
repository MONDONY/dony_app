import 'dart:async';
import 'dart:math' as math;

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/error/error_presenter.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/assistant/presentation/assistant_bubble_blockers.dart';
import 'package:dony/features/auth/bloc/auth_bloc.dart';
import 'package:dony/features/auth/bloc/auth_state.dart';
import 'package:dony/features/external_parcels/bloc/external_parcel_claim_cubit.dart';
import 'package:dony/features/external_parcels/data/pending_external_claim_store.dart';
import 'package:dony/features/kyc/presentation/kyc_return_route.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/receptions/bloc/receptions_cubit.dart';
import 'package:dony/features/recipients/bloc/incoming_invitations_cubit.dart';
import 'package:dony/features/shopping/domain/shopping_cash.dart';
import 'package:dony/features/store_work/bloc/memberships_cubit.dart';
import 'package:dony/features/store_work/bloc/parcel_issue_cubit.dart';
import 'package:dony/features/store_work/bloc/store_delivery_cubit.dart';
import 'package:dony/features/store_work/bloc/store_parcels_bloc.dart';
import 'package:dony/features/store_work/bloc/store_scan_cubit.dart';
import 'package:dony/features/store_work/presentation/screens/parcel_issue_screen.dart';
import 'package:dony/features/store_work/presentation/screens/store_deliver_screen.dart';
import 'package:dony/features/store_work/presentation/screens/store_scan_screen.dart';
import 'package:dony/features/store_work/presentation/widgets/store_offline_banner.dart';
import 'package:dony/features/store_work/presentation/widgets/store_receive_panel.dart';
import 'package:dony/features/tracking/bloc/scan_hub_cubit.dart';
import 'package:dony/features/tracking/bloc/scan_hub_selectors.dart';
import 'package:dony/features/tracking/bloc/suivi_cubit.dart';
import 'package:dony/features/tracking/bloc/suivi_validation_cubit.dart';
import 'package:dony/features/tracking/data/models/scan_method.dart';
import 'package:dony/features/tracking/presentation/photo_dropped_warning.dart';
import 'package:dony/features/tracking/presentation/screens/scan_photo_screen.dart';
import 'package:dony/features/tracking/presentation/tracking_labels.dart';
import 'package:dony/features/tracking/presentation/widgets/delivery_departure_gate.dart';
import 'package:dony/features/tracking/presentation/widgets/qr_camera_view.dart';
import 'package:dony/features/tracking/presentation/widgets/suivi_header.dart';
import 'package:dony/features/tracking/presentation/widgets/suivi_parcel_sheets.dart';
import 'package:dony/features/tracking/presentation/widgets/suivi_track_panel.dart';
import 'package:dony/features/tracking/presentation/widgets/suivi_tracking_number_sheet.dart';
import 'package:dony/features/tracking/presentation/widgets/suivi_validate_content.dart';
import 'package:dony/features/tracking/presentation/widgets/suivi_validation_toast.dart';
import 'package:dony/features/tracking/presentation/widgets/tracking_timeline_bottom_sheet.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// Fabrique du flux caméra. Les tests en injectent une qui n'ouvre pas de
/// vraie caméra ; par défaut, [QrCameraView].
typedef SuiviCameraBuilder =
    Widget Function(
      BuildContext context,
      ValueChanged<String> onBidId,
      ValueListenable<bool> paused,
      QrTorch torch,
    );

Widget _defaultCamera(
  BuildContext context,
  ValueChanged<String> onBidId,
  ValueListenable<bool> paused,
  QrTorch torch,
) => QrCameraView(onBidId: onBidId, paused: paused, torch: torch);

/// Onglet Suivi : un seul écran, deux usages.
///
/// - « Valider une étape » (voyageur) : caméra en haut, feuille du trajet
///   en dessous. Le QR d'un colis du trajet ouvre l'étape suivante.
/// - « Suivre un colis » : numéro, QR ou « Mes envois », en lecture seule.
///
/// Un utilisateur non voyageur n'a que « Suivre », sans sélecteur ni caméra
/// ouverte (le lecteur QR s'ouvre à la demande).
///
/// Magasinier : « Valider » sans être voyageur, sur les colis « À recevoir »
/// de son magasin (`StoreParcelsBloc`), jamais sur des trajets
/// (`getMyAnnouncements` n'est pas appelé). Magasin imposé par la route
/// poussée `/tracking/store/:storeId` (bouton « Scanner un colis »), sinon, pour un non-voyageur,
/// le premier magasin de ses appartenances. Sans équipe ou sur un back sans
/// la fonction, l'onglet reste exactement le même.
class SuiviScreen extends StatelessWidget {
  const SuiviScreen({
    super.key,
    this.requestedMode,
    this.requestedSegment,
    this.requestedNumber,
    this.tripId,
    this.storeId,
    this.cameraBuilder,
  });

  /// Mode imposé par l'URL (`/tracking?mode=suivre`).
  final SuiviMode? requestedMode;

  /// Segment imposé par l'URL (`segment=receptions`).
  final SuiviTrackSegment? requestedSegment;

  /// Numéro de colis à suivre tout de suite (`number=DON-…`), tapé dans le
  /// champ de l'écran de recherche du nouvel accueil.
  final String? requestedNumber;

  /// Trajet à afficher en mode Valider (`/tracking/validate?trip=…`, ouvert
  /// depuis le détail d'un colis, FLUTTER-9N).
  final String? tripId;

  /// Magasin du magasinier (route poussée `/tracking/store/:storeId`).
  final String? storeId;

  final SuiviCameraBuilder? cameraBuilder;

  /// Profil voyageur de l'utilisateur connecté, `null` pendant un état
  /// d'authentification transitoire (chargement, erreur d'une mise à jour).
  static bool? _travelerOf(AuthState state) => switch (state) {
    AuthAuthenticated(:final user) => user.isTraveler,
    AuthProfileUpdated(:final user) => user.isTraveler,
    _ => null,
  };

  @override
  Widget build(BuildContext context) {
    // Un état transitoire ne reconstruit pas l'onglet : sans ce filtre, une
    // erreur de mise à jour du profil le basculait en vue expéditeur et
    // recréait la caméra.
    return BlocBuilder<AuthBloc, AuthState>(
      buildWhen: (_, next) => _travelerOf(next) != null,
      builder: (context, authState) {
        final traveler = _travelerOf(authState) ?? false;
        final requestedStore = storeId?.trim() ?? '';
        if (requestedStore.isNotEmpty) {
          return _tab(authState, traveler: traveler, store: requestedStore);
        }
        // Voyageur : rien ne change, aucune appartenance n'est lue.
        if (traveler || !getIt.isRegistered<MembershipsCubit>()) {
          return _tab(authState, traveler: traveler);
        }
        // Non-voyageur : magasinier ? Pendant la lecture (ou sans équipe),
        // l'onglet reste celui d'aujourd'hui.
        return BlocProvider<MembershipsCubit>(
          // Lecture légère : ni comptages ni mesure du bloc d'Activités.
          create: (_) => getIt<MembershipsCubit>()..loadLight(),
          child: _MembershipsRefresher(
            child: BlocBuilder<MembershipsCubit, MembershipsState>(
              buildWhen: (a, b) => _firstStoreOf(a) != _firstStoreOf(b),
              builder: (context, memberships) => _tab(
                authState,
                traveler: false,
                store: _firstStoreOf(memberships),
              ),
            ),
          ),
        );
      },
    );
  }

  static String? _firstStoreOf(MembershipsState state) =>
      state.isVisible ? state.storekeeperMemberships.first.storeId : null;

  Widget _tab(AuthState authState, {required bool traveler, String? store}) {
    final canValidate = traveler || store != null;
    // Clé par compte, par profil et par magasin : devenir voyageur, changer
    // de compte ou de magasin en cours de session recrée les blocs.
    return KeyedSubtree(
      key: ValueKey<(String?, bool, String?)>((
        authState.currentUserId,
        canValidate,
        store,
      )),
      child: MultiBlocProvider(
        providers: [
          BlocProvider<SuiviCubit>(
            create: (_) => getIt<SuiviCubit>()
              ..start(canValidate: canValidate, requested: requestedMode)
              ..applyRequestedSegment(requestedSegment)
              ..trackRequestedNumber(requestedNumber),
          ),
          // Colis à recevoir (lot 2) : section silencieuse en cas d'échec.
          BlocProvider<ReceptionsCubit>(
            create: (_) => getIt<ReceptionsCubit>()..load(),
          ),
          // Demandes d'expéditeurs (lot 4) : bandeau muet en échec.
          BlocProvider<IncomingInvitationsCubit>(
            create: (_) => getIt<IncomingInvitationsCubit>()..load(),
          ),
          // Rattachement d'un colis hors Yadony : proposition sous le champ du
          // mode Suivre, et point d'entrée d'un lien de suivi (`claimToken`).
          BlocProvider<ExternalParcelClaimCubit>(
            create: (_) => getIt<ExternalParcelClaimCubit>(),
          ),
          if (canValidate) ...[
            BlocProvider<ScanHubCubit>(
              create: (_) => store != null
                  ? (getIt<ScanHubCubit>()..loadStore(store))
                  : (getIt<ScanHubCubit>()..load(preferredTripId: tripId)),
            ),
            if (store != null) ...[
              BlocProvider<StoreParcelsBloc>(
                create: (_) =>
                    getIt<StoreParcelsBloc>(param1: StoreParcelsArgs(store))
                      ..add(const StoreParcelsRequested()),
              ),
              // Passages au guichet : colis reçu, remise au voyageur,
              // arrivée, et les écrans d'erreur de l'envoi.
              if (getIt.isRegistered<StoreScanCubit>())
                BlocProvider<StoreScanCubit>(
                  create: (_) => getIt<StoreScanCubit>(param1: store),
                ),
            ],
            // Fermé avec l'onglet : les validations en attente partent
            // alors aussitôt (SuiviValidationCubit.close).
            BlocProvider<SuiviValidationCubit>(
              create: (_) => getIt<SuiviValidationCubit>(),
            ),
          ],
        ],
        child: _SuiviBody(
          canValidate: canValidate,
          requestedMode: requestedMode,
          requestedSegment: requestedSegment,
          requestedNumber: requestedNumber,
          cameraBuilder: cameraBuilder ?? _defaultCamera,
        ),
      ),
    );
  }
}

/// Relit les appartenances au retour au premier plan quand la lecture du
/// démarrage a échoué (hors ligne) : sans cela, un magasinier qui ouvre
/// l'app sans réseau gardait l'onglet d'un expéditeur jusqu'au prochain
/// lancement.
class _MembershipsRefresher extends StatefulWidget {
  const _MembershipsRefresher({required this.child});

  final Widget child;

  @override
  State<_MembershipsRefresher> createState() => _MembershipsRefresherState();
}

class _MembershipsRefresherState extends State<_MembershipsRefresher>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed || !mounted) return;
    final cubit = context.read<MembershipsCubit>();
    if (!cubit.isClosed) unawaited(cubit.retryIfFailed());
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _SuiviBody extends StatefulWidget {
  const _SuiviBody({
    required this.canValidate,
    required this.requestedMode,
    this.requestedSegment,
    this.requestedNumber,
    required this.cameraBuilder,
  });

  final bool canValidate;
  final SuiviMode? requestedMode;
  final SuiviTrackSegment? requestedSegment;
  final String? requestedNumber;
  final SuiviCameraBuilder cameraBuilder;

  @override
  State<_SuiviBody> createState() => _SuiviBodyState();
}

class _SuiviBodyState extends State<_SuiviBody> {
  final _sheetController = DraggableScrollableController();
  final _sheetExpanded = ValueNotifier<bool>(false);
  final _cameraPaused = ValueNotifier<bool>(false);
  final _torch = QrTorch();

  /// Jeton d'un lien de suivi de colis hors Yadony (`/c/{jeton}`), absent
  /// des tests et des builds où le store n'est pas enregistré.
  PendingExternalClaimStore? _claimStore;

  /// Colis dont le QR vient d'être lu : coche verte et « QR reconnu »
  /// affichées un instant avant d'enchaîner. Sans ce retour, l'écran photo
  /// remplaçait la caméra aussitôt et le voyageur croyait que la lecture
  /// n'avait pas marché (FLUTTER-20).
  final _recognized = ValueNotifier<String?>(null);
  final _numberFocus = FocusNode();
  late final AppLifecycleListener _lifecycle;

  /// Onglet visible et non recouvert par une autre page.
  bool _visible = true;

  // Tailles de la feuille, recalculées à chaque mise en page.
  double _peekSize = 0.45;
  double _maxSize = 0.9;
  double _expandThreshold = 0.7;

  @override
  void initState() {
    super.initState();
    _sheetController.addListener(_onSheetMoved);
    // Lien de suivi arrivé avant l'ouverture de l'onglet ou pendant qu'il est
    // ouvert : le store prévient, le jeton est consommé une seule fois.
    _claimStore = getIt.isRegistered<PendingExternalClaimStore>()
        ? getIt<PendingExternalClaimStore>()
        : null;
    _claimStore?.addListener(_scheduleClaimPendingLink);
    _scheduleClaimPendingLink();
    // App en arrière-plan : une validation en attente part tout de suite
    // plutôt que d'attendre un délai que personne ne regarde.
    _lifecycle = AppLifecycleListener(
      onHide: _flushValidations,
      onPause: _flushValidations,
      onResume: () {
        if (_visible) _refresh();
      },
    );
    if (widget.canValidate) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        context.read<SuiviCubit>().resolveDefaultMode(
          context.read<ScanHubCubit>().state,
        );
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Onglet caché (IndexedStack du shell) ou page poussée par-dessus :
    // TickerMode est coupé, la caméra aussi.
    final wasVisible = _visible;
    _visible = TickerMode.valuesOf(context).enabled;
    _updatePaused();
    // Onglet quitté ou recouvert : plus personne pour « Annuler ».
    if (!_visible) _flushValidations();
    // Retour sur l'onglet : l'IndexedStack du shell l'a gardé vivant, ses
    // données datent de sa première ouverture (trajet publié, demande
    // acceptée ailleurs depuis). Recette Redmi : « Rien à valider » restait
    // affiché jusqu'au redémarrage de l'app.
    if (_visible && !wasVisible) {
      _refresh();
      // Lien reçu pendant que l'onglet était caché ou recouvert.
      _scheduleClaimPendingLink();
    }
  }

  /// Rattache le colis du lien de suivi en attente, une fois l'écran prêt
  /// (après la frame : l'appelant peut être un `build` ou un `notify`).
  void _scheduleClaimPendingLink() {
    WidgetsBinding.instance
      ..addPostFrameCallback((_) => _claimPendingLink())
      // Sans frame en cours (écran au repos), le rappel attendrait la
      // prochaine interaction.
      ..ensureVisualUpdate();
  }

  /// Le jeton ne part que onglet visible, en mode Suivre et sans rattachement
  /// en cours : il est pris dans le store (une seule fois) puis envoyé au
  /// serveur. Un jeton qui arrive alors que l'écran est en mode Valider (ou
  /// n'a pas encore de mode) FORCE le mode Suivre, comme une navigation
  /// (`applyRequestedMode`, sans `suivi_mode_changed` : cet événement ne
  /// mesure que les choix de l'utilisateur) ; le jeton part au changement de
  /// mode, une fois le résultat précédent remis à zéro. Un rattachement en
  /// cours le garde en attente jusqu'à son résultat.
  void _claimPendingLink() {
    final store = _claimStore;
    if (!mounted || store == null || !_visible || store.current == null) {
      return;
    }
    final suivi = context.read<SuiviCubit>();
    if (suivi.state.mode != SuiviMode.suivre) {
      suivi.applyRequestedMode(SuiviMode.suivre);
      return;
    }
    final claim = context.read<ExternalParcelClaimCubit>();
    if (claim.state.status == ExternalParcelClaimStatus.claiming) return;
    final token = store.take();
    if (token != null) unawaited(claim.claimToken(token));
  }

  /// Rafraîchissement silencieux au retour sur l'onglet ou dans l'app.
  void _refresh() {
    if (!mounted) return;
    _reloadTrips();
    context.read<StoreParcelsBloc?>()?.add(const StoreParcelsRequested());
    unawaited(context.read<SuiviCubit>().refreshShipments());
    unawaited(context.read<ReceptionsCubit>().load());
    unawaited(context.read<IncomingInvitationsCubit>().load());
  }

  void _flushValidations() {
    if (!widget.canValidate || !mounted) return;
    unawaited(context.read<SuiviValidationCubit>().flush());
  }

  Set<String> get _pendingBidIds => widget.canValidate
      ? context.read<SuiviValidationCubit>().state.pendingBidIds
      : const {};

  @override
  void didUpdateWidget(covariant _SuiviBody oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.requestedMode != oldWidget.requestedMode) {
      context.read<SuiviCubit>().applyRequestedMode(widget.requestedMode);
    }
    if (widget.requestedSegment != oldWidget.requestedSegment) {
      context.read<SuiviCubit>().applyRequestedSegment(widget.requestedSegment);
    }
    if (widget.requestedNumber != oldWidget.requestedNumber) {
      context.read<SuiviCubit>().trackRequestedNumber(widget.requestedNumber);
    }
  }

  @override
  void dispose() {
    _claimStore?.removeListener(_scheduleClaimPendingLink);
    _lifecycle.dispose();
    _numberFocus.dispose();
    _sheetController.removeListener(_onSheetMoved);
    _sheetController.dispose();
    _sheetExpanded.dispose();
    _cameraPaused.dispose();
    _torch.dispose();
    _recognized.dispose();
    super.dispose();
  }

  void _onSheetMoved() {
    if (!_sheetController.isAttached) return;
    _sheetExpanded.value = _sheetController.size > _expandThreshold;
    _updatePaused();
  }

  void _snapToMax() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_sheetController.isAttached) return;
      _sheetController.jumpTo(_maxSize);
    });
  }

  void _updatePaused() {
    final busy = context.read<SuiviCubit>().state.busy;
    _cameraPaused.value = !_visible || busy || _sheetExpanded.value;
  }

  void _collapseSheet() {
    if (!_sheetController.isAttached) return;
    unawaited(
      _sheetController.animateTo(
        _peekSize,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      ),
    );
  }

  void _onBidId(String bidId) {
    context.read<SuiviCubit>().onQrScanned(
      bidId,
      widget.canValidate ? context.read<ScanHubCubit>().state : null,
      pendingBidIds: _pendingBidIds,
    );
  }

  /// Rafraîchit les colis sans démonter la caméra (retour d'une validation).
  void _reloadTrips() {
    if (!widget.canValidate) return;
    unawaited(context.read<ScanHubCubit>().load(silent: true));
  }

  /// Durée pendant laquelle « QR reconnu » reste affiché avant l'étape.
  static const recognizedHold = Duration(milliseconds: 600);

  Future<void> _showRecognized(String label) async {
    unawaited(HapticFeedback.mediumImpact());
    _recognized.value = label;
    await Future<void>.delayed(recognizedHold);
    if (mounted) _recognized.value = null;
  }

  /// QR lu mais refusé (déjà fait, en attente, départ manquant) : vibration
  /// plus marquée et message d'avertissement, pour qu'il ne passe pas pour
  /// une lecture ratée.
  void _refuse(String message) {
    unawaited(HapticFeedback.heavyImpact());
    DonySnackbar.show(
      context,
      message: message,
      type: DonySnackbarType.warning,
    );
  }

  Future<void> _handleEffect(SuiviEffect effect) async {
    final cubit = context.read<SuiviCubit>();
    switch (effect) {
      case SuiviValidateStep():
        if (effect.method == ScanMethod.qr) {
          await _showRecognized(suiviParcelLabel(effect.bid));
          if (!mounted) return;
        }
        await _validateStep(effect);
        if (!mounted) return;
        cubit.releaseScan();
      case SuiviStepNeedsDepart(:final bid):
        _refuse(context.l10n.suiviStepNeedsDepart(suiviParcelLabel(bid)));
        cubit.releaseScan();
      case SuiviStepTripArrived(:final bid):
        _refuse(context.l10n.suiviTransitTripArrived(suiviParcelLabel(bid)));
        cubit.releaseScan();
      case SuiviStepAlreadyDone(:final bid, :final step):
        _refuse(context.l10n.suiviStepAlreadyDone(step, suiviParcelLabel(bid)));
        cubit.releaseScan();
      case SuiviStepPending(:final bid):
        _refuse(context.l10n.suiviStepAlreadyPending(suiviParcelLabel(bid)));
        cubit.releaseScan();
      case SuiviStepsAllDone(:final bid):
        _refuse(context.l10n.suiviAllStepsDone(suiviParcelLabel(bid)));
        cubit.releaseScan();
      case SuiviShoppingReceptionOnly(:final bid):
        _refuse(context.l10n.suiviShoppingReceptionOnly(suiviParcelLabel(bid)));
        cubit.releaseScan();
      case SuiviParcelOnOtherTrip(:final bid, :final trip):
        final hub = context.read<ScanHubCubit>();
        final switchTrip = await showSuiviOtherTripSheet(
          context,
          bid: bid,
          trip: trip,
        );
        if (!mounted) return;
        if (switchTrip ?? false) {
          unawaited(hub.selectTrip(trip.id, source: 'other_trip'));
        }
        cubit.releaseScan();
      case SuiviStoreParcelScanned(:final bidId):
        unawaited(HapticFeedback.mediumImpact());
        await _storeLookUp(bidId: bidId, method: ScanMethod.qr);
        if (!mounted) return;
        cubit.releaseScan();
      case SuiviParcelUnknown(:final bidId):
        final follow = await showSuiviUnknownParcelSheet(context);
        if (!mounted) return;
        if (follow ?? false) {
          cubit.followParcel(bidId);
        } else {
          cubit.releaseScan();
        }
      case SuiviOfferExternalClaim(:final number):
        // Numéro `DON-…` inconnu de la recherche : peut-être un colis confié
        // hors Yadony. Le rattachement est tenté tout de suite, sans rien
        // proposer : fonction éteinte, l'écran garde son message d'avant.
        unawaited(context.read<ExternalParcelClaimCubit>().claimNumber(number));
      case SuiviShowTimeline(
        :final bidId,
        :final bid,
        :final fromMyShipments,
        :final departureCity,
        :final arrivalCity,
        :final transportMode,
        :final arrivalInstructions,
        :final trackingNumber,
        :final bidStatus,
      ):
        BidModel? parcelToOpen;
        await showTrackingTimelineSheet(
          context,
          bidId: bidId,
          bidStatus: bidStatus,
          departureCity: departureCity,
          arrivalCity: arrivalCity,
          transportMode: transportMode,
          arrivalInstructions: arrivalInstructions,
          trackingNumber: trackingNumber,
          // Colis de l'utilisateur seulement : rien à ouvrir pour un colis
          // d'un tiers retrouvé par numéro ou par QR (FLUTTER-7Z).
          onOpenParcel: fromMyShipments && bid != null
              ? () {
                  parcelToOpen = bid;
                }
              : null,
        );
        if (!mounted) return;
        cubit.releaseScan();
        final parcel = parcelToOpen;
        if (parcel != null) {
          await context.push<void>('/bids/${parcel.id}', extra: parcel);
        }
    }
  }

  /// Étape d'un colis du trajet : récapitulatif si le colis vient d'un
  /// numéro saisi, puis photo si elle est exigée, puis bandeau « Annuler »
  /// avant l'envoi. L'arrivée garde son parcours photo puis code, sans
  /// passer par l'identification du colis.
  Future<void> _validateStep(SuiviValidateStep effect) async {
    final SuiviValidateStep(:bid, :step, :method) = effect;
    final hub = context.read<ScanHubCubit>();
    final validations = context.read<SuiviValidationCubit>();
    final suivi = context.read<SuiviCubit>();
    final label = suiviParcelLabel(bid);
    if (effect.confirmNumber) {
      final hubState = hub.state;
      if (hubState is! ScanHubLoaded) return;
      final go = await showSuiviNumberRecapSheet(
        context,
        bid: bid,
        trip: hubState.selectedTrip,
        step: step,
      );
      if (!mounted || go != true) return;
    }
    if (step == 'ARRIVEE') {
      await context.push<void>(
        '/tracking/scan/photo',
        extra: <String, dynamic>{
          'bidId': bid.id,
          'etape': step,
          'packageLabel': label,
          'scanMethod': method,
          'deliveryWindow': DeliveryWindow.fromBid(bid),
          // Lien « Appeler {expéditeur} » de la saisie du code.
          'senderName': bid.senderName,
          'senderPhoneAvailable': bid.senderPhoneAvailable,
          // Espèces à la livraison : montant à encaisser avant la remise.
          'cashToCollect': shoppingCashToCollectLabel(bid),
        },
      );
      if (!mounted) return;
      suivi.numberUsed();
      _reloadTrips();
      return;
    }
    // Remise du colis : le voyageur scanne le QR OU saisit le numéro de suivi
    // (que seul l'expéditeur possède), avant la photo. Le QR et le numéro déjà
    // saisi suffisent ; le bouton d'une ligne colis n'identifie rien, le
    // numéro lui est demandé ici. Les étapes suivantes ne le redemandent pas.
    String? trackingNumber = step == 'DEPART' ? effect.trackingNumber : null;
    if (effect.needsTrackingNumber) {
      trackingNumber = await showSuiviTrackingNumberSheet(
        context,
        parcelLabel: label,
        check: (number) => suivi.checkTrackingNumber(bid.id, number),
      );
      if (!mounted || trackingNumber == null) return;
    }
    ScanPhotoResult? photo;
    if (effect.photoRequired) {
      photo = await context.push<ScanPhotoResult>(
        '/tracking/scan/photo',
        extra: <String, dynamic>{
          'bidId': bid.id,
          'etape': step,
          'packageLabel': label,
          'returnResult': true,
        },
      );
      if (!mounted || photo == null) return;
    }
    validations.schedule(
      bidId: bid.id,
      step: step,
      parcelLabel: label,
      method: method,
      photoPath: photo?.photoPath,
      position: photo?.position,
      trackingNumber: trackingNumber,
    );
    suivi.numberUsed();
  }

  /// Magasinier : cherche le colis [bidId] (QR) ou [number] (saisi) et
  /// ouvre l'écran du passage à faire.
  Future<void> _storeLookUp({
    String? bidId,
    String? number,
    required ScanMethod method,
  }) async {
    final store = context.read<StoreScanCubit?>();
    if (store == null) return;
    final known = context.read<StoreParcelsBloc?>()?.state.items ?? const [];
    await store.lookUp(
      bidId: bidId,
      number: number,
      method: method,
      known: known,
    );
    if (!mounted) return;
    await _openStoreSheet(store.state);
  }

  /// Écran d'un colis au guichet, puis le geste choisi : passage programmé
  /// (10 s pour « Annuler »), étapes du colis ou vérification d'identité.
  Future<void> _openStoreSheet(StoreScanState state) async {
    final store = context.read<StoreScanCubit>();
    final validations = context.read<SuiviValidationCubit>();
    final batchLabel = context.l10n.storeBatchLabel;
    store.sheetOpened();
    final StoreSheetAction? action;
    try {
      action = await showStoreScanResult(context, state);
    } finally {
      store.sheetClosed();
    }
    if (!mounted || action == null) return;
    switch (action) {
      case StoreSheetAction.confirm || StoreSheetAction.confirmBatch:
        store
            .confirm(batch: action == StoreSheetAction.confirmBatch)
            ?.scheduleOn(validations, batchLabel: batchLabel);
      case StoreSheetAction.viewParcel:
        final bidId = state.bidId;
        if (bidId == null) return;
        await showTrackingTimelineSheet(
          context,
          bidId: bidId,
          trackingNumber: state.label.isEmpty ? null : state.label,
        );
      case StoreSheetAction.verifyIdentity:
        await context.push<void>('$kKycVerifyRoute?$kycBackParam=1');
      case StoreSheetAction.deliver:
        await _openDelivery(store, state);
      case StoreSheetAction.notifyRecipient:
        final bidId = state.bidId;
        if (bidId == null) return;
        final outcome = await store.notifyRecipient(bidId);
        if (!mounted) return;
        showStoreNotifyOutcome(context, outcome);
      case StoreSheetAction.reportIssue:
        final bidId = state.bidId;
        if (bidId == null) return;
        final side = state.passage == StorePassage.arrivalReceive
            ? ParcelIssueSide.arrival
            : ParcelIssueSide.departure;
        await openParcelIssue(
          context,
          number: state.label,
          create: () => getIt<ParcelIssueCubit>(
            param1: ParcelIssueArgs(bidId: bidId, side: side),
          ),
        );
    }
  }

  /// Passage 4 : « Livrer le colis » (code du destinataire, confirmation),
  /// en ligne seulement ; au retour, les colis du magasin sont relus.
  Future<void> _openDelivery(StoreScanCubit store, StoreScanState state) async {
    final bidId = state.bidId;
    if (bidId == null) return;
    final parcel = state.parcel;
    final parcels = context.read<StoreParcelsBloc?>();
    await context.push<bool>(
      storeDeliverRoute(store.storeId, bidId),
      extra: StoreDeliveryArgs(
        storeId: store.storeId,
        bidId: bidId,
        number: state.label,
        recipientShortName: parcel?.visibleRecipientName,
        canNotifyRecipient: parcel?.canNotifyRecipient ?? false,
      ),
    );
    parcels?.add(const StoreParcelsRequested());
  }

  /// « Chercher par nom » : « Colis du magasin », dont la recherche lit le
  /// prénom de l'expéditeur et, côté arrivée, du destinataire.
  void _searchStoreByName() {
    final store = context.read<StoreScanCubit?>();
    if (store == null) return;
    store.nameSearchOpened();
    unawaited(context.push<void>('/work/stores/${store.storeId}/parcels'));
  }

  /// Refus d'un passage montré par son propre écran (« Mauvais magasin »,
  /// identité) : pas de message en double.
  static bool _storeRefusal(SuiviValidationOutcome outcome) =>
      outcome is SuiviValidationFailed &&
      outcome.error is ForbiddenException &&
      const {
        'wrong-store',
        'storekeeper-kyc-required',
      }.contains(outcome.error.code);

  /// Envoi d'une validation terminé : message si elle n'est pas partie
  /// directement, puis colis et derniers scans rechargés.
  void _onValidationOutcome(SuiviValidationOutcome outcome) {
    final l = context.l10n;
    final step = trackingStepLabel(l, outcome.step);
    final store = context.read<StoreScanCubit?>();
    if (store != null) {
      // « Colis déjà reçu » (rejeu 200), « Mauvais magasin », identité :
      // l'écran s'ouvre à l'écoute de StoreScanCubit.noticeId.
      unawaited(store.onOutcome(outcome));
      context.read<StoreParcelsBloc?>()?.add(const StoreParcelsRequested());
      if (_storeRefusal(outcome)) return;
    }
    switch (outcome) {
      case SuiviValidationSent(:final photoDropped):
        if (photoDropped) warnTrackingPhotoDropped(context);
      case SuiviValidationQueued(:final parcelLabel):
        DonySnackbar.show(
          context,
          message: l.suiviValidationQueued(step, parcelLabel),
          type: DonySnackbarType.warning,
        );
      case SuiviValidationAlreadyQueued():
        DonySnackbar.show(context, message: l.suiviBatchAlreadyQueued);
      case SuiviValidationFailed(:final parcelLabel, :final error):
        DonySnackbar.show(
          context,
          title: l.suiviValidationFailed(step, parcelLabel),
          message: ErrorPresenter.resolve(error, l10n: l).message,
          type: DonySnackbarType.error,
        );
    }
    _reloadTrips();
  }

  /// « QR illisible ? Saisir le numéro » : feuille dépliée sur le champ.
  Future<void> _enterNumber() async {
    if (_sheetController.isAttached) {
      await _sheetController.animateTo(
        _maxSize,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    }
    if (!mounted) return;
    // Le champ n'existe qu'une fois la feuille dépliée : focus à la frame
    // suivante.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _numberFocus.requestFocus();
    });
  }

  void _submitNumber(String raw) {
    unawaited(
      context.read<SuiviCubit>().validateNumber(
        raw,
        context.read<ScanHubCubit>().state,
        pendingBidIds: _pendingBidIds,
      ),
    );
  }

  /// « Forcer une étape » : l'étape choisie s'applique au prochain colis
  /// scanné ou saisi, la feuille se replie sur la caméra.
  Future<void> _forceStep() async {
    final cubit = context.read<SuiviCubit>();
    final hub = context.read<ScanHubCubit>().state;
    final step = await showSuiviForceStepSheet(
      context,
      transitClosed:
          hub is ScanHubLoaded && transitClosedByArrival(hub.selectedTripBids),
    );
    if (!mounted || step == null) return;
    cubit.forceStep(step);
    _collapseSheet();
  }

  /// Bouton d'une ligne colis : son étape, sans identification.
  void _validateParcel(BidModel bid, String step) {
    context.read<SuiviCubit>().validateParcel(
      bid,
      step,
      pendingBidIds: _pendingBidIds,
    );
  }

  Future<void> _openQrPicker() async {
    final bidId = await context.push<String?>('/tracking/scan/qr-picker');
    if (!mounted || bidId == null) return;
    _onBidId(bidId);
  }

  void _openTripPicker(ScanHubLoaded hub) {
    // La feuille vit sur le navigateur racine, hors des providers : on
    // capture le cubit ici.
    final cubit = context.read<ScanHubCubit>();
    unawaited(
      DonyBottomSheet.show<void>(
        context,
        title: context.l10n.scanChooseTripTitle,
        child: SuiviTripPicker(hub: hub, onSelect: cubit.selectTrip),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        BlocListener<SuiviCubit, SuiviState>(
          listenWhen: (a, b) => a.effectId != b.effectId && b.effect != null,
          listener: (_, state) => unawaited(_handleEffect(state.effect!)),
        ),
        // Changement de mode : le résultat d'un rattachement (refus, colis
        // ajouté) ne doit pas réapparaître au retour, champ vidé.
        BlocListener<SuiviCubit, SuiviState>(
          listenWhen: (a, b) => a.mode != b.mode,
          listener: (context, _) {
            context.read<ExternalParcelClaimCubit>().reset();
            // Après la remise à zéro : un lien en attente passe en Suivre.
            _scheduleClaimPendingLink();
          },
        ),
        // Un rattachement qui se termine libère le lien arrivé entre-temps.
        BlocListener<ExternalParcelClaimCubit, ExternalParcelClaimState>(
          listenWhen: (a, b) =>
              a.status != b.status &&
              a.status == ExternalParcelClaimStatus.claiming,
          listener: (_, _) => _scheduleClaimPendingLink(),
        ),
        BlocListener<SuiviCubit, SuiviState>(
          listenWhen: (a, b) => a.busy != b.busy,
          listener: (_, _) => _updatePaused(),
        ),
        if (widget.canValidate) ...[
          BlocListener<ScanHubCubit, ScanHubState>(
            listener: (context, hub) =>
                context.read<SuiviCubit>().resolveDefaultMode(hub),
          ),
          BlocListener<SuiviValidationCubit, SuiviValidationState>(
            listenWhen: (a, b) =>
                a.outcomeId != b.outcomeId && b.outcome != null,
            listener: (_, state) => _onValidationOutcome(state.outcome!),
          ),
          if (context.read<StoreScanCubit?>() != null)
            BlocListener<StoreScanCubit, StoreScanState>(
              listenWhen: (a, b) => a.noticeId != b.noticeId,
              listener: (_, state) => unawaited(_openStoreSheet(state)),
            ),
        ],
      ],
      child: BlocBuilder<SuiviCubit, SuiviState>(
        buildWhen: (a, b) => a.mode != b.mode || a.canValidate != b.canValidate,
        builder: (context, state) {
          if (!state.canValidate) return _senderLayout();
          final mode = state.mode;
          if (mode == null) return _lightLayout(null, const _Loading());
          // Un seul BlocBuilder pour les deux modes : la mise en page caméra
          // garde sa place dans l'arbre d'un mode à l'autre, et avec elle la
          // feuille et son contrôleur.
          return BlocBuilder<ScanHubCubit, ScanHubState>(
            builder: (context, hub) => switch (hub) {
              _ when mode == SuiviMode.suivre => _cameraLayout(mode, null),
              ScanHubLoading() => _lightLayout(mode, const _Loading()),
              ScanHubError(:final error) => _lightLayout(
                mode,
                DonyEmptyState(
                  mascotte: DonyMascotteType.erreurLegere,
                  type: DonyEmptyStateType.error,
                  title: context.l10n.scanLoadTripsErrorTitle,
                  description: ErrorPresenter.resolve(
                    error,
                    l10n: context.l10n,
                  ).message,
                  actionLabel: context.l10n.commonRetry,
                  onAction: () => context.read<ScanHubCubit>().load(),
                ),
              ),
              ScanHubEmpty() => _lightLayout(
                mode,
                DonyEmptyState(
                  iconAsset: 'scan-line',
                  title: context.l10n.suiviNothingToValidateTitle,
                  description: context.l10n.suiviNothingToValidateBody,
                  actionLabel: context.l10n.scanViewMyTripsAction,
                  onAction: () => context.push('/announcements/trips'),
                ),
              ),
              ScanHubLoaded() => _cameraLayout(mode, hub),
              ScanHubStore() => _cameraLayout(mode, null, store: true),
            },
          );
        },
      ),
    );
  }

  /// Feuille d'un magasinier : la saisie du numéro n'apparaît qu'avec un
  /// [StoreScanCubit] (fonction des passages présente).
  Widget _storePanel() {
    final store = context.read<StoreScanCubit?>();
    if (store == null) return const StoreReceivePanel();
    return BlocBuilder<StoreScanCubit, StoreScanState>(
      bloc: store,
      buildWhen: (a, b) =>
          (a.status == StoreScanStatus.searching) !=
          (b.status == StoreScanStatus.searching),
      builder: (context, state) => StoreReceivePanel(
        searching: state.status == StoreScanStatus.searching,
        numberFocus: _numberFocus,
        onSubmitNumber: (raw) =>
            unawaited(_storeLookUp(number: raw, method: ScanMethod.manual)),
        onSearchByName: _searchStoreByName,
      ),
    );
  }

  void _selectMode(SuiviMode mode) =>
      context.read<SuiviCubit>().selectMode(mode);

  /// Expéditeur (non voyageur) : pas de caméra ouverte, pas de sélecteur.
  Widget _senderLayout() {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SuiviHeader(onDark: false),
            Expanded(
              child: ListView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: EdgeInsets.fromLTRB(
                  DonySpacing.lg,
                  DonySpacing.sm,
                  DonySpacing.lg,
                  100 + MediaQuery.paddingOf(context).bottom,
                ),
                children: [SuiviTrackPanel(onScanQr: _openQrPicker)],
              ),
            ),
          ],
        ),
      ).animate().fadeIn(duration: 250.ms, curve: Curves.easeOutCubic),
    );
  }

  /// Voyageur hors caméra : chargement, erreur, rien à valider.
  Widget _lightLayout(SuiviMode? mode, Widget body) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SuiviHeader(onDark: false, mode: mode, onModeSelected: _selectMode),
            Expanded(
              child: Center(child: SingleChildScrollView(child: body)),
            ),
          ],
        ),
      ),
    );
  }

  /// Caméra en haut, feuille persistante en dessous. Même enveloppe dans les
  /// deux modes : la mise en page garde sa place dans l'arbre. La bulle de
  /// l'assistant se retire tant que la caméra est affichée.
  Widget _cameraLayout(
    SuiviMode mode,
    ScanHubLoaded? hub, {
    bool store = false,
  }) => HideAssistantBubble(child: _cameraScaffold(mode, hub, store: store));

  /// [store] : magasinier, la feuille montre les colis « À recevoir » de son
  /// magasin.
  Widget _cameraScaffold(
    SuiviMode mode,
    ScanHubLoaded? hub, {
    bool store = false,
  }) {
    final tt = Theme.of(context).textTheme;
    final l = context.l10n;
    final textScale = MediaQuery.textScalerOf(context).scale(1);

    return Scaffold(
      backgroundColor: DonyColors.neutral900,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SafeArea(
            bottom: false,
            child: SuiviHeader(
              onDark: true,
              mode: mode,
              onModeSelected: _selectMode,
              torch: _torch,
            ),
          ),
          // Magasinier : « Pas de réseau » sous l'en-tête, hors de la zone de
          // la caméra (maquette 14) : visible feuille repliée, et le calcul
          // de la zone du cadre se fait sur la place qui reste.
          if (store)
            const StoreOfflineBanner(
              margin: EdgeInsets.fromLTRB(
                DonySpacing.lg,
                DonySpacing.sm,
                DonySpacing.lg,
                0,
              ),
            ),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final height = constraints.maxHeight;
                const frame = 180.0;
                // Zone caméra = cadre + consigne sur deux lignes, qui grandit
                // avec le texte : la feuille se replie d'autant plus bas.
                final cameraZone =
                    frame +
                    DonySpacing.xl * 2 +
                    44 * textScale.clamp(1.0, 2.0).toDouble();
                final peek = ((height - cameraZone) / height)
                    .clamp(0.3, 0.7)
                    .toDouble();
                final strip = 56 * textScale.clamp(1.0, 1.6).toDouble();
                final max = math.max(peek + 0.05, (height - strip) / height);
                // Le clavier réduit la zone, donc la fraction maximale. Une
                // fois refermé, la feuille dépliée restait à l'ancienne
                // fraction et laissait une bande vide sous « Scanner » :
                // elle se recale sur la nouvelle.
                if ((max - _maxSize).abs() > 0.001 && _sheetExpanded.value) {
                  _snapToMax();
                }
                _peekSize = peek;
                _maxSize = max;
                _expandThreshold = peek + (max - peek) / 2;

                return Stack(
                  children: [
                    Positioned.fill(
                      child: widget.cameraBuilder(
                        context,
                        _onBidId,
                        _cameraPaused,
                        _torch,
                      ),
                    ),
                    Positioned(
                      top: DonySpacing.base,
                      left: DonySpacing.lg,
                      right: DonySpacing.lg,
                      child: Column(
                        children: [
                          ValueListenableBuilder<String?>(
                            valueListenable: _recognized,
                            builder: (context, recognized, _) => QrScanFrame(
                              size: frame,
                              color: recognized != null
                                  ? Theme.of(context).colorScheme.success
                                  : DonyColors.blue300,
                              detected: recognized != null,
                            ),
                          ),
                          const SizedBox(height: DonySpacing.base),
                          BlocBuilder<SuiviCubit, SuiviState>(
                            buildWhen: (a, b) => a.forcedStep != b.forcedStep,
                            builder: (context, state) =>
                                ValueListenableBuilder<String?>(
                                  valueListenable: _recognized,
                                  builder: (context, recognized, _) => Text(
                                    recognized != null
                                        ? l.suiviQrRecognized(recognized)
                                        : mode == SuiviMode.suivre
                                        ? l.suiviTrackCameraHint
                                        : state.forcedStep != null
                                        ? l.suiviForcedCameraHint(
                                            state.forcedStep!,
                                          )
                                        : l.suiviValidateCameraHint,
                                    key: const Key('suivi-camera-hint'),
                                    textAlign: TextAlign.center,
                                    style: tt.bodyMedium?.copyWith(
                                      color: DonyColors.neutral0.withValues(
                                        alpha: 0.85,
                                      ),
                                      height: 1.45,
                                      fontWeight: recognized != null
                                          ? FontWeight.w700
                                          : null,
                                    ),
                                  ),
                                ),
                          ),
                        ],
                      ),
                    ),
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      height: strip,
                      child: _PausedStrip(
                        expanded: _sheetExpanded,
                        onScan: _collapseSheet,
                      ),
                    ),
                    DraggableScrollableSheet(
                      controller: _sheetController,
                      initialChildSize: peek,
                      minChildSize: peek,
                      maxChildSize: max,
                      snap: true,
                      builder: (context, scroll) => _SheetSurface(
                        scrollController: scroll,
                        child: hub != null
                            ? SuiviValidateContent(
                                hub: hub,
                                expanded: _sheetExpanded,
                                numberFocus: _numberFocus,
                                onChangeTrip: () => _openTripPicker(hub),
                                onValidateParcel: _validateParcel,
                                onEnterNumber: _enterNumber,
                                onSubmitNumber: _submitNumber,
                                onForceStep: _forceStep,
                              )
                            : store && mode == SuiviMode.valider
                            ? _storePanel()
                            : const SuiviTrackPanel(),
                      ),
                    ),
                    // Validations rapides en attente, au-dessus de la
                    // feuille : sous le cadre, comme la maquette. Feuille
                    // dépliée : en bas, pour ne pas masquer le champ numéro.
                    if (hub != null || store)
                      ValueListenableBuilder<bool>(
                        valueListenable: _sheetExpanded,
                        builder: (context, expanded, child) => Positioned(
                          top: expanded
                              ? null
                              : DonySpacing.base + frame + DonySpacing.base,
                          bottom: expanded
                              ? DonySpacing.base +
                                    MediaQuery.paddingOf(context).bottom
                              : null,
                          left: DonySpacing.base,
                          right: DonySpacing.base,
                          child: child!,
                        ),
                        child: const SuiviPendingValidations(),
                      ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(DonySpacing.xxl),
    child: CircularProgressIndicator(
      color: Theme.of(context).colorScheme.primary,
    ),
  );
}

/// Bandeau visible quand la feuille est tirée en haut : la caméra est en
/// pause, « Scanner » la replie.
class _PausedStrip extends StatelessWidget {
  const _PausedStrip({required this.expanded, required this.onScan});

  final ValueListenable<bool> expanded;
  final VoidCallback onScan;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final l = context.l10n;
    return ValueListenableBuilder<bool>(
      valueListenable: expanded,
      builder: (context, isExpanded, _) {
        if (!isExpanded) return const SizedBox.shrink();
        return ColoredBox(
          color: DonyColors.neutral900,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: DonySpacing.lg),
            child: Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: DonyColors.blue300,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: DonySpacing.sm),
                Expanded(
                  child: Text(
                    l.suiviCameraPaused,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: tt.labelLarge?.copyWith(color: DonyColors.neutral0),
                  ),
                ),
                FilledButton.icon(
                  key: const Key('suivi-resume-scan'),
                  onPressed: onScan,
                  icon: const DonyIcon(
                    'scan-line',
                    size: 16,
                    color: DonyColors.ink800,
                  ),
                  label: Text(l.suiviResumeScan),
                  style: FilledButton.styleFrom(
                    backgroundColor: DonyColors.neutral0,
                    foregroundColor: DonyColors.ink800,
                    minimumSize: const Size(0, 40),
                    shape: const StadiumBorder(),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Fond, poignée et défilement de la feuille persistante.
class _SheetSurface extends StatelessWidget {
  const _SheetSurface({required this.scrollController, required this.child});

  final ScrollController scrollController;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    // Material plutôt qu'un DecoratedBox : les tuiles (ExpansionTile) et
    // les InkWell de la feuille y peignent leur fond et leurs effets.
    return Material(
      color: Theme.of(context).scaffoldBackgroundColor,
      borderRadius: const BorderRadius.vertical(
        top: Radius.circular(DonyRadius.sheet),
      ),
      child: ListView(
        key: const Key('suivi-sheet'),
        controller: scrollController,
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: EdgeInsets.fromLTRB(
          DonySpacing.lg,
          DonySpacing.sm,
          DonySpacing.lg,
          100 + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: DonySpacing.base),
              decoration: BoxDecoration(
                color: cs.outline,
                borderRadius: BorderRadius.circular(DonyRadius.full),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}
