import 'dart:async';

import 'package:dony/core/customs/customs_value.dart' show readParcelValue;
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/error_presenter.dart';
import 'package:dony/core/utils/maybe_read.dart';
import 'package:dony/features/auth/bloc/auth_bloc.dart';
import 'package:dony/features/auth/bloc/auth_state.dart';
import 'package:dony/features/auth/data/models/user_model.dart';
import 'package:dony/features/kyc/presentation/widgets/kyc_required_bottom_sheet.dart';
import 'package:dony/features/matching/data/models/bid_model.dart'
    show BidPaymentMethod;
import 'package:dony/features/matching/presentation/activity_refresh.dart';
import 'package:dony/features/matching/presentation/widgets/bid_form/bid_disclaimer_check.dart';
import 'package:dony/features/matching/presentation/widgets/bid_form/bid_parcel_value_field.dart';
import 'package:dony/features/recipients/bloc/recipient_bloc.dart';
import 'package:dony/features/shopping/bloc/shopping_proposal_cubit.dart';
import 'package:dony/features/shopping/bloc/shopping_reserve_cubit.dart';
import 'package:dony/features/shopping/domain/shopping_journey_step.dart';
import 'package:dony/features/shopping/domain/shopping_order_total.dart';
import 'package:dony/features/shopping/domain/shopping_proposal_refusal.dart';
import 'package:dony/features/shopping/presentation/reserve/reserve_cards.dart';
import 'package:dony/features/shopping/presentation/reserve/reserve_labels.dart';
import 'package:dony/features/shopping/presentation/reserve/reserve_sheets.dart';
import 'package:dony/features/shopping/presentation/shopping_routes.dart';
import 'package:dony/features/shopping/presentation/shopping_selection_sheet.dart';
import 'package:dony/features/shopping/presentation/shopping_steps_header.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// Ouvre la demande créée (tests).
typedef ShoppingRequestOpener =
    void Function(BuildContext context, String bidId);

/// « Réserver Moussa » (`/shopping/proposer`), ouvert depuis un voyageur
/// choisi ([ShoppingProposalArgs]) : la demande entière sur une page, déjà
/// remplie ([ShoppingReserveCubit]).
///
/// La liste, le poids estimé d'après les articles, qui récupère le colis, le
/// moyen de payer le transport, puis articles + transport. Le moyen se choisit
/// ici : le voyageur le voit avant d'accepter. Le bouton est actif dès
/// l'ouverture pour une liste avec des prix et un client qui vit dans le pays
/// d'arrivée ; sinon une ligne dit la seule chose qui manque, et le bouton
/// ouvre lui-même le choix de la personne quand c'est elle.
///
/// AUCUN paiement ici. Sous 500 € d'articles, une phrase au-dessus du bouton
/// vaut engagement sur la douane ; au-delà, la case est obligatoire. Un article sans prix : pas
/// de total, et la valeur de la commande se saisit, car le back l'exige.
///
/// Envoi par [ShoppingProposalCubit]. Succès : la demande remplace toute la
/// pile, posée sur la vitrine Shopping. Espèces refusées par le back (422
/// `shopping-cash-not-allowed`) : elles quittent l'écran ; trajet en espèces
/// seules, ou date refusée : retour à la vue des voyageurs, qui se relit
/// ([ShoppingProposalResult.reloadTrips]).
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
        ),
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
  // Case douane de l'encart partagé : recopiée de l'état et vers lui.
  final _customs = ValueNotifier<bool>(false);
  final _value = TextEditingController();

  ShoppingReserveCubit get _form => context.read<ShoppingReserveCubit>();
  UserModel? get _user => maybeRead<AuthBloc>(context)?.state.currentUser;

  @override
  void initState() {
    super.initState();
    _customs.addListener(_onCustoms);
    _value.addListener(_onValue);
  }

  @override
  void dispose() {
    _customs.dispose();
    _value.dispose();
    super.dispose();
  }

  void _onCustoms() {
    if (_customs.value == _form.state.customsAccepted) return;
    _form.acceptCustoms(accepted: _customs.value);
  }

  void _onValue() =>
      _form.typeValue(readParcelValue(_value.text, _form.state.currency));

  Future<void> _editList() async {
    await ShoppingSelectionSheet.edit(
      context,
      merchantKey: widget.args.draft.merchantKey,
    );
    if (mounted) _form.reloadItems();
  }

  Future<void> _chooseMethod() async {
    final method = await showReserveMethodSheet(context, _form.state);
    if (mounted && method != null) _form.setMethod(method);
  }

  Future<void> _offerPrice() async {
    final price = await showReservePriceSheet(context, _form.state);
    if (mounted && price != null) _form.offerPrice(price);
  }

  Future<void> _chooseRecipient() async {
    final recipient = await showReserveRecipientSheet(
      context,
      _form.state,
      me: shoppingRecipientMe(_user),
      createRecipientBloc: widget.createRecipientBloc,
    );
    if (mounted && recipient != null) _form.setRecipient(recipient);
  }

  void _submit() {
    final state = _form.state;
    if (state.missing == ShoppingReserveMissing.recipient) {
      unawaited(_chooseRecipient());
      return;
    }
    if (state.missing != null) return;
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
    final recipient = state.recipient!;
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
          recipientName: recipient.name,
          recipientPhone: recipient.phone,
          recipientUsername: recipient.username,
          weightByHand: state.weightByHand,
          priceOffered: state.offeredPrice != null,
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
    final h = DonyLayout.hPadding(context);
    // Lu au-dessus du Scaffold : son corps ne voit plus le clavier.
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    const gap = SizedBox(height: DonySpacing.md);
    return BlocListener<ShoppingProposalCubit, ShoppingProposalState>(
      listener: _onSending,
      child: BlocConsumer<ShoppingReserveCubit, ShoppingReserveState>(
        listenWhen: (a, b) => a.customsAccepted != b.customsAccepted,
        listener: (_, state) => _customs.value = state.customsAccepted,
        builder: (context, state) => Scaffold(
          appBar: DonyAppBar(title: reserveTitle(l, state.trip)),
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!keyboardOpen) ...[
                const ShoppingStepsBar(step: ShoppingJourneyStep.reserve),
                ReserveTripStrip(state: state),
              ],
              Expanded(
                child: ListView(
                  padding: EdgeInsets.fromLTRB(
                    h,
                    DonySpacing.md,
                    h,
                    DonySpacing.lg,
                  ),
                  children: [
                    ReserveListCard(
                      state: state,
                      onEdit: _form.listEditable
                          ? () => unawaited(_editList())
                          : null,
                    ),
                    gap,
                    ReserveDetailsCard(
                      state: state,
                      onWeight: _form.setWeight,
                      onRecipient: () => unawaited(_chooseRecipient()),
                      onMethod: () => unawaited(_chooseMethod()),
                    ),
                    if (state.items.isNotEmpty) ...[
                      gap,
                      ReserveTotalCard(
                        state: state,
                        onOfferPrice: () => unawaited(_offerPrice()),
                      ),
                      if (state.itemsTotal is ShoppingItemsUnpriced) ...[
                        gap,
                        BidParcelValueField(
                          controller: _value,
                          currency: state.currency,
                          highValue: state.highValue,
                          fieldKey: const Key('shopping-reserve-value-field'),
                        ),
                      ],
                    ],
                    if (state.method == BidPaymentMethod.cash) ...[
                      gap,
                      ReserveCashNote(state: state),
                    ],
                    if (state.highValue) ...[
                      gap,
                      BidDisclaimerCheck(
                        accepted: _customs,
                        currency: state.currency,
                        highValue: true,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          bottomNavigationBar: _BottomBar(state: state, onSend: _submit),
        ),
      ),
    );
  }
}

/// Bas fixe : « Vous ne payez rien maintenant. », ou la seule chose qui
/// manque, puis « Réserver Moussa », en chargement pendant l'envoi.
class _BottomBar extends StatelessWidget {
  const _BottomBar({required this.state, required this.onSend});

  final ShoppingReserveState state;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final h = DonyLayout.hPadding(context);
    final missing = state.missing;
    final note = switch (missing) {
      // La carte de la liste le dit déjà.
      ShoppingReserveMissing.items => null,
      ShoppingReserveMissing.value => l.shoppingReserveMissingValue,
      ShoppingReserveMissing.method => l.shoppingReserveMissingMethod,
      ShoppingReserveMissing.price => l.shoppingReserveMissingPrice,
      ShoppingReserveMissing.customs => l.shoppingReserveMissingCustoms,
      ShoppingReserveMissing.recipient => l.shoppingReserveMissingRecipient,
      null => l.shoppingReserveNothingNow,
    };
    // Clavier ouvert : la barre remonte au-dessus de lui.
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Material(
        color: cs.surface,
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
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: missing == null ? cs.onSurface : cs.warning,
                    ),
                  ),
                  const SizedBox(height: DonySpacing.sm),
                ],
                if (missing == null && !state.highValue) ...[
                  Text(
                    l.shoppingReserveCustomsLine,
                    key: const Key('shopping-reserve-customs-line'),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: cs.onSurfaceVariant,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: DonySpacing.sm),
                ],
                BlocBuilder<ShoppingProposalCubit, ShoppingProposalState>(
                  builder: (context, sending) => DonyButton(
                    key: const Key('shopping-reserve-send'),
                    label: reserveTitle(l, state.trip),
                    isLoading: sending is ShoppingProposalSending,
                    onPressed:
                        sending is! ShoppingProposalSending &&
                            (missing == null ||
                                missing == ShoppingReserveMissing.recipient)
                        ? onSend
                        : null,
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
