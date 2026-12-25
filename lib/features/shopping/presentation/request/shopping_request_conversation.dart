import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/get_it_safe.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/assistant/presentation/assistant_bubble_blockers.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/data/models/bid_negotiation.dart';
import 'package:dony/features/messaging/bloc/open/conversation_open_bloc.dart';
import 'package:dony/features/messaging/bloc/open/conversation_open_event.dart';
import 'package:dony/features/messaging/bloc/open/conversation_open_state.dart';
import 'package:dony/features/messaging/data/models/conversation_model.dart';
import 'package:dony/features/messaging/presentation/chat_deal.dart';
import 'package:dony/features/messaging/presentation/chat_deal_shell.dart';
import 'package:dony/features/messaging/presentation/conversation_page.dart';
import 'package:dony/features/profile/presentation/screens/profile_public_screen.dart';
import 'package:dony/features/shopping/bloc/shopping_address_cubit.dart';
import 'package:dony/features/shopping/domain/shopping_reached_step.dart';
import 'package:dony/features/shopping/domain/shopping_request_stage.dart';
import 'package:dony/features/shopping/presentation/request/shopping_request_bar.dart';
import 'package:dony/features/shopping/presentation/request/shopping_request_deal.dart';
import 'package:dony/features/shopping/presentation/shopping_order_sheet.dart';
import 'package:dony/features/shopping/presentation/shopping_reached_log.dart';
import 'package:dony/features/shopping/presentation/shopping_return_watcher.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// La demande d'un achat en ligne dans la conversation de son colis : un seul
/// écran, de la demande à la livraison, pour le client et pour le voyageur.
///
/// Deux entrées, le même contenu : la demande ([negotiation] d'abord, la
/// conversation se lit ensuite) ou Messages ([conversation] d'abord, la
/// demande se lit ensuite). La demande ne dépend jamais de la messagerie, ni
/// l'inverse : sans conversation, le résumé et la décision restent ; sans
/// demande ([failed]), la conversation s'affiche comme une autre.
class ShoppingRequestConversation extends StatefulWidget {
  const ShoppingRequestConversation({
    super.key,
    required this.bidId,
    required this.negotiation,
    required this.gestures,
    required this.paid,
    this.conversation,
    this.busy = false,
    this.failed = false,
  });

  final String bidId;

  /// Demande lue, nulle tant qu'elle ne l'est pas.
  final BidNegotiation? negotiation;
  final ShoppingRequestGestures gestures;

  /// Le transport vient d'être payé, le back ne l'a pas encore dit.
  final ValueListenable<bool> paid;
  final ConversationModel? conversation;

  /// Une réponse est en route : les boutons attendent.
  final bool busy;

  /// La demande ne se lit pas.
  final bool failed;

  @override
  State<ShoppingRequestConversation> createState() =>
      _ShoppingRequestConversationState();
}

class _ShoppingRequestConversationState
    extends State<ShoppingRequestConversation> {
  final _summaryOpen = ValueNotifier<bool?>(null);

  /// Lecture de la conversation du colis, nulle quand elle est donnée.
  ConversationOpenBloc? _opening;
  late final ShoppingAddressCubit? _address = getItSafe<ShoppingAddressCubit>();

  /// Statut pour lequel le colis a été lu.
  String? _addressStatus;

  /// Retour du site du marchand : une commande a pu y être enregistrée.
  late final ShoppingReturnWatcher _returns = ShoppingReturnWatcher(
    onReturn: () {
      if (_addressStatus != null) _loadAddress();
    },
  );

  @override
  void initState() {
    super.initState();
    if (widget.conversation == null) {
      _opening = getIt<ConversationOpenBloc>();
      _openConversation();
    }
    _syncAddress();
  }

  @override
  void didUpdateWidget(ShoppingRequestConversation oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncAddress();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _returns.attach(context);
  }

  @override
  void dispose() {
    _returns.dispose();
    _summaryOpen.dispose();
    unawaited(_opening?.close());
    unawaited(_address?.close());
    super.dispose();
  }

  void _openConversation() => _opening?.add(
    ShoppingThreadChatOpenRequested(
      widget.bidId,
      role: widget.negotiation?.viewerRole ?? 'sender',
    ),
  );

  /// L'adresse du voyageur, pour le client, dès que la place est réservée ;
  /// relue à chaque changement de statut.
  void _syncAddress() {
    final n = widget.negotiation;
    if (n == null || n.isTravelerView || n.status == _addressStatus) return;
    switch (shoppingRequestStageOf(n, now: DateTime.now())) {
      case ShoppingRequestStage.booked || ShoppingRequestStage.underway:
        _addressStatus = n.status;
        _loadAddress();
      default:
        break;
    }
  }

  void _loadAddress() => unawaited(_address?.load(widget.bidId));

  Future<void> _order(BidModel bid) async {
    final updated = await openShoppingOrderSheet(context, bid);
    if (updated != null) _address?.replace(updated);
  }

  void _toggleSummary(bool expanded) {
    _summaryOpen.value = expanded;
    // Geste d'intention, sans état métier.
    unawaited(
      getItSafe<AnalyticsService>()?.logEvent(
        AnalyticsEvents.shoppingRequestSummaryToggled,
        properties: {
          'expanded': expanded,
          'role': ?widget.negotiation?.viewerRole,
        },
      ),
    );
  }

  /// La position seule : jamais le texte.
  void _logQuickReply(int index) => unawaited(
    getItSafe<AnalyticsService>()?.logEvent(
      AnalyticsEvents.shoppingQuickReplyUsed,
      properties: {'position': index + 1},
    ),
  );

  @override
  Widget build(BuildContext context) {
    final address = _address;
    // La bulle de l'assistant couvrirait la saisie.
    return HideAssistantBubble(
      child: ValueListenableBuilder<bool>(
        valueListenable: widget.paid,
        builder: (context, paid, _) => address == null
            ? _conversation(context, _deal(context, null, paid: paid))
            : BlocBuilder<ShoppingAddressCubit, ShoppingAddressState>(
                bloc: address,
                builder: (context, state) =>
                    _conversation(context, _deal(context, state, paid: paid)),
              ),
      ),
    );
  }

  ChatDeal? _deal(
    BuildContext context,
    ShoppingAddressState? address, {
    required bool paid,
  }) {
    final n = widget.negotiation;
    final now = DateTime.now();
    final stage = n == null ? null : shoppingRequestStageOf(n, now: now);
    if (n == null || stage == null) {
      return widget.failed ? null : const ChatDeal(header: _loadingSummary);
    }
    _logReached(context, n, stage, address);
    return shoppingRequestDeal(
      context,
      negotiation: n,
      stage: stage,
      now: now,
      gestures: widget.gestures,
      summaryOpen: _summaryOpen,
      onSummaryToggled: _toggleSummary,
      onQuickReply: _logQuickReply,
      onOrdered: (bid) => unawaited(_order(bid)),
      onRetryAddress: _loadAddress,
      busy: widget.busy,
      settling: paid,
      address: address,
    );
  }

  void _logReached(
    BuildContext context,
    BidNegotiation n,
    ShoppingRequestStage stage,
    ShoppingAddressState? address,
  ) {
    if (n.isTravelerView) return;
    final parcel = switch (address) {
      ShoppingAddressReady(:final bid) ||
      ShoppingAddressMoved(:final bid) => bid,
      _ => null,
    };
    ShoppingReachedLog.log(
      context,
      bidId: n.bidId,
      step: parcel == null
          ? shoppingReachedStepAt(stage)
          : shoppingReachedStepOf(parcel),
      merchantCode: parcel?.shopping?.merchantCode,
      merchantName: n.shoppingMerchantName,
    );
  }

  static Widget _loadingSummary(
    BuildContext context, {
    required bool compact,
    required Widget notices,
  }) => SingleChildScrollView(
    key: const Key('shopping-request-loading'),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(
            horizontal: DonySpacing.base,
            vertical: DonySpacing.sm,
          ),
          child: DonySkeletonBox(height: 40),
        ),
        Visibility(visible: !compact, maintainState: true, child: notices),
      ],
    ),
  );

  Widget _conversation(BuildContext context, ChatDeal? deal) {
    final given = widget.conversation;
    if (given != null) {
      return ConversationPage(conversation: given, deal: deal);
    }
    return BlocBuilder<ConversationOpenBloc, ConversationOpenState>(
      bloc: _opening,
      builder: (context, state) {
        if (state is ConversationOpenSuccess) {
          return ConversationPage(conversation: state.conversation, deal: deal);
        }
        final n = widget.negotiation;
        final profile = n?.counterpartyId ?? '';
        return ChatDealShell(
          name: n?.counterpartyName ?? '',
          gpPro: n?.counterpartyGpPro ?? false,
          deal: deal ?? const ChatDeal(),
          error: state is ConversationOpenError ? state.error : null,
          onRetry: _openConversation,
          onOpenProfile: profile.isEmpty
              ? null
              : () => unawaited(
                  context.push<void>(
                    '/profile/public',
                    extra: ProfilePublicArgs(userId: profile),
                  ),
                ),
        );
      },
    );
  }
}
