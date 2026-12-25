import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/get_it_safe.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/error_presenter.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/core/utils/maybe_read.dart';
import 'package:dony/features/auth/bloc/auth_bloc.dart';
import 'package:dony/features/auth/bloc/auth_state.dart';
import 'package:dony/features/auth/data/models/user_model.dart';
import 'package:dony/features/config/data/config_repository.dart';
import 'package:dony/features/kyc/presentation/widgets/kyc_required_bottom_sheet.dart';
import 'package:dony/features/matching/bloc/trip_mobile_money_networks_cubit.dart';
import 'package:dony/features/matching/presentation/activity_refresh.dart';
import 'package:dony/features/messaging/data/chat_message_validator.dart';
import 'package:dony/features/messaging/presentation/chat_labels.dart';
import 'package:dony/features/recipients/bloc/recipient_bloc.dart';
import 'package:dony/features/shopping/bloc/shopping_proposal_cubit.dart';
import 'package:dony/features/shopping/bloc/shopping_reserve_cubit.dart';
import 'package:dony/features/shopping/domain/shopping_journey_step.dart';
import 'package:dony/features/shopping/domain/shopping_proposal_refusal.dart';
import 'package:dony/features/shopping/presentation/reserve/reserve_labels.dart';
import 'package:dony/features/shopping/presentation/reserve/reserve_steps.dart';
import 'package:dony/features/shopping/presentation/shopping_parcel_labels.dart';
import 'package:dony/features/shopping/presentation/shopping_routes.dart';
import 'package:dony/features/shopping/presentation/shopping_steps_header.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// Ouvre la demande créée (tests).
typedef ShoppingRequestOpener =
    void Function(BuildContext context, String bidId);

/// « Réserver Moussa » (`/shopping/proposer`), ouvert depuis un voyageur
/// choisi ([ShoppingProposalArgs]) : une question par étape, déjà remplie
/// ([ShoppingReserveCubit]). Le colis (la liste et son poids), la personne qui
/// le récupère, le paiement du transport, puis la relecture, qui envoie.
///
/// « Continuer » n'avance que si l'étape est complète ; ce qui manque est dit
/// au-dessus. Le retour (flèche, geste, bouton du téléphone) ramène à l'étape
/// d'avant, et quitte à la première. À la relecture, toucher une ligne rouvre
/// son étape, puis « Continuer » y revient. Une demande déjà partie pendant la
/// session et rien qui manque : l'écran s'ouvre sur la relecture.
///
/// AUCUN paiement ici. Sous 500 € d'articles, une phrase au-dessus du bouton
/// vaut engagement sur la douane ; au-delà, la case est obligatoire. Un
/// article sans prix : pas de total, et la valeur de la commande se saisit à
/// l'étape du colis, car le back l'exige.
///
/// Envoi par [ShoppingProposalCubit]. Succès : la demande remplace toute la
/// pile, posée sur la vitrine Shopping. Espèces refusées par le back (422
/// `shopping-cash-not-allowed`) : elles quittent le choix, et l'étape du
/// paiement se rouvre ; trajet en espèces seules, ou date refusée : retour à la
/// vue des voyageurs, qui se relit ([ShoppingProposalResult.reloadTrips]).
class ShoppingReserveScreen extends StatelessWidget {
  const ShoppingReserveScreen({
    super.key,
    required this.args,
    this.openRequest,
    @visibleForTesting this.createRecipientBloc,
  });

  final ShoppingProposalArgs args;
  final ShoppingRequestOpener? openRequest;

  @visibleForTesting
  final RecipientBloc Function()? createRecipientBloc;

  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider<ShoppingProposalCubit>(
        create: (_) => getIt<ShoppingProposalCubit>(),
      ),
      BlocProvider<ShoppingReserveCubit>(
        create: (context) => ShoppingReserveCubit(
          draft: args.draft,
          trip: args.trip,
          maxKg: args.maxKg,
          user: maybeRead<AuthBloc>(context)?.state.currentUser,
          analytics: getIt<AnalyticsService>(),
        ),
      ),
      // Lus dès l'ouverture : connus quand l'étape du paiement s'affiche.
      BlocProvider<TripMobileMoneyNetworksCubit>(
        lazy: false,
        create: (_) => getIt<TripMobileMoneyNetworksCubit>()..load(args.trip),
      ),
    ],
    child: _ReserveView(
      args: args,
      openRequest: openRequest,
      createRecipientBloc: createRecipientBloc,
    ),
  );
}

class _ReserveView extends StatefulWidget {
  const _ReserveView({
    required this.args,
    required this.openRequest,
    required this.createRecipientBloc,
  });

  final ShoppingProposalArgs args;
  final ShoppingRequestOpener? openRequest;
  final RecipientBloc Function()? createRecipientBloc;

  @override
  State<_ReserveView> createState() => _ReserveViewState();
}

class _ReserveViewState extends State<_ReserveView> {
  /// « Continuer » et « Envoyer » occupent la même place : le deuxième appui
  /// d'un double appui sauterait une étape, ou enverrait sans relecture.
  static const _doubleTap = Duration(milliseconds: 300);

  late final ReserveFields _fields;
  Timer? _stepShown;

  /// Numéros de téléphone permis dans la discussion (réglage de l'équipe), donc
  /// aussi dans le mot qui l'ouvre. Faux tant que rien n'est lu.
  bool _allowPhone = false;

  ShoppingReserveCubit get _form => context.read<ShoppingReserveCubit>();
  UserModel? get _user => maybeRead<AuthBloc>(context)?.state.currentUser;

  @override
  void initState() {
    super.initState();
    _fields = ReserveFields(_form);
    _form.opened();
    unawaited(_loadPhoneSharing());
  }

  Future<void> _loadPhoneSharing() async {
    try {
      _allowPhone =
          await getItSafe<IConfigRepository>()?.getChatPhoneSharing() ?? false;
    } on Object catch (_) {
      // Règle habituelle : numéros bloqués.
    }
  }

  /// Mot du client, sous les mêmes règles qu'un message de la discussion ; nul
  /// s'il n'a rien écrit. Faux : il porte une coordonnée ou un contenu
  /// interdit, dit sur place.
  (bool, String?) _checkedWord() {
    final raw = _fields.word.text;
    if (raw.trim().isEmpty) return (true, null);
    switch (ChatMessageValidator().validate(raw, allowPhone: _allowPhone)) {
      case ChatValidationOk(:final text):
        return (true, text);
      case ChatValidationBlocked(:final reason, :final term):
        _message(context, chatBlockedMessage(context.l10n, reason, term: term));
        return (false, null);
    }
  }

  @override
  void dispose() {
    _stepShown?.cancel();
    _fields.dispose();
    super.dispose();
  }

  void _onStep(BuildContext context, ShoppingReserveState state) {
    FocusManager.instance.primaryFocus?.unfocus();
    _stepShown?.cancel();
    _stepShown = Timer(_doubleTap, () {});
  }

  bool get _stepJustShown => _stepShown?.isActive ?? false;

  void _next() {
    if (_stepJustShown || _form.state.stepMissing != null) return;
    if (_form.state.step == ShoppingReserveStep.recipient) {
      _fields.saveRecipient();
    }
    _form.next();
  }

  void _submit() {
    final state = _form.state;
    if (_stepJustShown || state.missing != null) return;
    final user = _user;
    // Le voyageur n'accepte que les profils vérifiés : la vérification
    // d'abord, rien ne part (le back refuserait en 403).
    if (!(state.trip.traveler?.acceptsUnverified ?? false) &&
        user != null &&
        !user.isKycVerified) {
      unawaited(
        KycRequiredBottomSheet.show(context, kycStatus: user.kycStatus),
      );
      return;
    }
    final (allowed, word) = _checkedWord();
    if (!allowed) return;
    unawaited(
      context.read<ShoppingProposalCubit>().submit(
        ShoppingProposalForm(
          draft: state.draft,
          trip: state.trip,
          deliveryDate: widget.args.deliveryDate,
          weightKg: state.weightKg,
          proposedTotal: state.transport!,
          parcelValue: state.parcelValue!,
          // Sous 500 €, la phrase au-dessus du bouton vaut engagement : elle
          // est toujours affichée quand il envoie.
          customsAccepted: state.customsAccepted || !state.highValue,
          method: state.method!,
          recipient: state.recipient!,
          weightByHand: state.weightByHand,
          priceOffered: state.offeredPrice != null,
          message: word,
        ),
      ),
    );
  }

  /// Ouvre la demande [bidId] à la place de la pile : vitrine Shopping puis
  /// demande. L'empilement attend l'image suivante, une fois la vitrine
  /// posée : demandé aussitôt, il partirait de l'ancienne pile.
  void _openRequest(String bidId) {
    final opener = widget.openRequest;
    if (opener != null) {
      opener(context, bidId);
      return;
    }
    final router = GoRouter.of(context)..go(kShoppingHomeRoute);
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => unawaited(router.push<void>('/bids/$bidId/negotiation')),
    );
  }

  void _onSending(BuildContext context, ShoppingProposalState state) {
    switch (state) {
      case ShoppingProposalSent(:final bidId):
        DonySnackbar.show(
          context,
          message: context.l10n.shoppingReserveSent,
          type: DonySnackbarType.success,
        );
        // « Discussions de prix » et Mes colis doivent voir la demande.
        refreshActivityAfterBidChange(context);
        _openRequest(bidId);
      case ShoppingProposalFailed():
        context.read<ShoppingProposalCubit>().acknowledgeError();
        _onFailure(context, state);
      case ShoppingProposalIdle() || ShoppingProposalSending():
        break;
    }
  }

  void _onFailure(BuildContext context, ShoppingProposalFailed state) {
    final l = context.l10n;
    if (state.kycRequired) {
      unawaited(
        KycRequiredBottomSheet.show(
          context,
          kycStatus: _user?.kycStatus ?? 'NOT_STARTED',
        ),
      );
      return;
    }
    if (state.alreadyBid) {
      // Demande déjà en cours sur ce trajet (envoyée ailleurs, ou vue des
      // voyageurs pas encore relue) : elle s'ouvre si elle est retrouvée.
      _message(context, l.shoppingProposalAlreadyBid);
      final existing = state.existingBidId;
      if (existing != null) _openRequest(existing);
      return;
    }
    switch (state.refusal) {
      case ShoppingProposalRefusal.deliveryOutdated:
        _message(context, l.shoppingProposalDeliveryOutdated);
        context.pop(ShoppingProposalResult.reloadTrips);
      case ShoppingProposalRefusal.agreementPending:
        _message(context, l.shoppingProposalAgreementPending);
        final existing = state.existingBidId;
        if (existing != null) {
          _openRequest(existing);
        } else {
          context.pop(ShoppingProposalResult.reloadTrips);
        }
      case ShoppingProposalRefusal.cashNotAllowed:
        if (_form.removeCash()) {
          _message(context, l.shoppingProposalCashNotAllowed);
        } else {
          _message(context, l.shoppingProposalCashNotAllowedOtherTraveler);
          context.pop(ShoppingProposalResult.reloadTrips);
        }
      case ShoppingProposalRefusal.rateLimited:
        _message(context, l.shoppingProposalRateLimited);
      case null:
        unawaited(ErrorPresenter.show(context, state.error));
    }
  }

  static void _message(BuildContext context, String message) =>
      DonySnackbar.show(
        context,
        message: message,
        type: DonySnackbarType.warning,
      );

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    // Lu au-dessus du Scaffold : son corps ne voit plus le clavier.
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    return MultiBlocListener(
      listeners: [
        BlocListener<ShoppingProposalCubit, ShoppingProposalState>(
          listener: _onSending,
        ),
        BlocListener<ShoppingReserveCubit, ShoppingReserveState>(
          listenWhen: (a, b) => a.customsAccepted != b.customsAccepted,
          listener: (_, state) => _fields.customs.value = state.customsAccepted,
        ),
        BlocListener<ShoppingReserveCubit, ShoppingReserveState>(
          listenWhen: (a, b) => a.step != b.step,
          listener: _onStep,
        ),
      ],
      child: BlocBuilder<ShoppingReserveCubit, ShoppingReserveState>(
        builder: (context, state) => PopScope(
          canPop: state.canLeave,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) _form.previous();
          },
          child: Scaffold(
            appBar: DonyAppBar(
              title: reserveTitle(l, state.trip),
              subtitle: l.shoppingReserveTrip(
                state.trip.departureCity,
                state.trip.arrivalCity,
                shoppingDayLabel(l, state.trip.departureDate),
              ),
              onBack: state.canLeave ? null : _form.previous,
            ),
            body: _BackSwipe(
              onBack: state.canLeave ? null : _form.previous,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (!keyboardOpen)
                    ShoppingStepsBar(
                      step: ShoppingJourneyStep.reserve,
                      progress: (
                        filled: state.step.index + 1,
                        total: ShoppingReserveStep.values.length,
                      ),
                    ),
                  Expanded(child: _steps(context, state)),
                ],
              ),
            ),
            bottomNavigationBar: _BottomBar(
              state: state,
              onNext: _next,
              onSend: _submit,
            ),
          ),
        ),
      ),
    );
  }

  /// L'étape affichée ; la suivante arrive en fondu, en haut de page.
  Widget _steps(BuildContext context, ShoppingReserveState state) {
    final h = DonyLayout.hPadding(context);
    return AnimatedSwitcher(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : DonyDuration.base,
      switchInCurve: DonyCurve.easeOut,
      switchOutCurve: DonyCurve.easeOut,
      layoutBuilder: (current, previous) =>
          Stack(fit: StackFit.expand, children: [...previous, ?current]),
      child: SingleChildScrollView(
        key: ValueKey(state.step),
        padding: EdgeInsets.fromLTRB(h, DonySpacing.lg, h, DonySpacing.lg),
        child: ReserveStepView(
          state: state,
          fields: _fields,
          createRecipientBloc: widget.createRecipientBloc,
        ),
      ),
    );
  }
}

/// Glissement depuis le bord gauche, sur iPhone : `PopScope` l'éteint quand
/// l'écran ne doit pas se fermer, il ramène ici à l'étape d'avant.
class _BackSwipe extends StatelessWidget {
  const _BackSwipe({required this.onBack, required this.child});

  /// Nul à la première étape : le geste du système quitte l'écran.
  final VoidCallback? onBack;
  final Widget child;

  static const double _edge = 20;
  static const double _minVelocity = 300;

  @override
  Widget build(BuildContext context) {
    final back = onBack;
    return Stack(
      children: [
        Positioned.fill(child: child),
        if (back != null && defaultTargetPlatform == TargetPlatform.iOS)
          PositionedDirectional(
            start: 0,
            top: 0,
            bottom: 0,
            width: _edge,
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              excludeFromSemantics: true,
              onHorizontalDragEnd: (details) {
                if ((details.primaryVelocity ?? 0) > _minVelocity) back();
              },
            ),
          ),
      ],
    );
  }
}

/// Bas fixe : la chose qui manque, ou l'engagement douane à la relecture, puis
/// « Continuer » ou « Envoyer à Moussa », en chargement pendant l'envoi.
class _BottomBar extends StatelessWidget {
  const _BottomBar({
    required this.state,
    required this.onNext,
    required this.onSend,
  });

  final ShoppingReserveState state;
  final VoidCallback onNext;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final h = DonyLayout.hPadding(context);
    final review = state.step == ShoppingReserveStep.review;
    final missing = state.stepMissing;
    final note = missing == null
        ? null
        : reserveMissingNote(l, missing, review: review);
    // Clavier ouvert : la barre remonte au-dessus de lui.
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: cs.surface,
          border: Border(top: BorderSide(color: cs.outlineVariant)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(h, DonySpacing.md, h, DonySpacing.md),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (note != null) ...[
                  Text(
                    note,
                    key: const Key('shopping-reserve-note'),
                    textAlign: TextAlign.center,
                    style: tt.titleSmall?.copyWith(color: cs.warning),
                  ),
                  const SizedBox(height: DonySpacing.sm),
                ],
                if (review && missing == null && !state.highValue) ...[
                  Text(
                    l.shoppingReserveCustomsLine,
                    key: const Key('shopping-reserve-customs-line'),
                    textAlign: TextAlign.center,
                    style: tt.bodySmall?.copyWith(
                      color: cs.onSurfaceVariant,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: DonySpacing.sm),
                ],
                if (review)
                  BlocBuilder<ShoppingProposalCubit, ShoppingProposalState>(
                    builder: (context, sending) => DonyButton(
                      key: const Key('shopping-reserve-send'),
                      label: reserveSendLabel(l, state.trip),
                      iconAsset: 'send',
                      flat: true,
                      isLoading: sending is ShoppingProposalSending,
                      onPressed: missing == null ? onSend : null,
                    ),
                  )
                else
                  DonyButton(
                    key: const Key('shopping-reserve-next'),
                    label: l.commonContinue,
                    flat: true,
                    onPressed: missing == null ? onNext : null,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
