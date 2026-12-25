import 'dart:async';

import 'package:dony/core/di/injection.dart';
import 'package:dony/features/assistant/presentation/assistant_bubble_blockers.dart';
import 'package:dony/features/matching/bloc/bid_negotiation_bloc.dart';
import 'package:dony/features/matching/bloc/bid_negotiation_event.dart';
import 'package:dony/features/matching/bloc/bid_negotiation_state.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/data/models/bid_negotiation.dart';
import 'package:dony/features/messaging/bloc/open/conversation_open_bloc.dart';
import 'package:dony/features/messaging/bloc/open/conversation_open_event.dart';
import 'package:dony/features/messaging/bloc/open/conversation_open_state.dart';
import 'package:dony/features/messaging/presentation/chat_deal.dart';
import 'package:dony/features/messaging/presentation/chat_deal_shell.dart';
import 'package:dony/features/messaging/presentation/chat_embed.dart';
import 'package:dony/features/messaging/presentation/conversation_page.dart';
import 'package:dony/features/profile/presentation/screens/profile_public_screen.dart';
import 'package:dony/features/shopping/domain/shopping_reached_step.dart';
import 'package:dony/features/shopping/domain/shopping_request_stage.dart';
import 'package:dony/features/shopping/presentation/parcel/shopping_parcel_header_labels.dart';
import 'package:dony/features/shopping/presentation/request/shopping_request_thread.dart';
import 'package:dony/features/shopping/presentation/shopping_reached_log.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// Onglet « Discussion » du colis d'un achat en ligne : la conversation du
/// colis, la même que dans Messages, avec les étapes de la demande dans le fil.
///
/// Le résumé, l'adresse et les décisions sont dans l'onglet « Colis ». La
/// demande et la conversation ne dépendent pas l'une de l'autre : sans demande
/// lisible, les messages restent ; sans conversation, « Réessayer ».
class ShoppingParcelDiscussion extends StatefulWidget {
  const ShoppingParcelDiscussion({
    super.key,
    required this.bid,
    required this.isSender,
    required this.onOpenParcel,
  });

  final BidModel bid;
  final bool isSender;

  /// Passe à l'onglet « Colis ».
  final VoidCallback onOpenParcel;

  @override
  State<ShoppingParcelDiscussion> createState() =>
      _ShoppingParcelDiscussionState();
}

class _ShoppingParcelDiscussionState extends State<ShoppingParcelDiscussion> {
  /// Le sien : celui de la fiche ouvre un écran.
  final _opening = getIt<ConversationOpenBloc>();
  final _request = getIt<BidNegotiationBloc>();

  @override
  void initState() {
    super.initState();
    _open();
    _request.add(BidNegotiationFetchRequested(widget.bid.id));
  }

  @override
  void dispose() {
    unawaited(_opening.close());
    unawaited(_request.close());
    super.dispose();
  }

  void _open() => _opening.add(ConversationOpenRequested(widget.bid.id));

  @override
  Widget build(BuildContext context) {
    _logReached(context);
    // La bulle de l'assistant couvrirait la saisie. Les messages passagers
    // s'affichent ici, au-dessus du clavier : l'écran autour ne se
    // redimensionne pas.
    return HideAssistantBubble(
      child: ScaffoldMessenger(
        child: BlocBuilder<BidNegotiationBloc, BidNegotiationState>(
          bloc: _request,
          builder: (context, request) =>
              BlocBuilder<ConversationOpenBloc, ConversationOpenState>(
                bloc: _opening,
                // Relue (personne bloquée) : elle reste affichée en attendant.
                buildWhen: (previous, current) =>
                    previous is! ConversationOpenSuccess ||
                    current is! ConversationOpenLoading,
                builder: (context, opening) =>
                    _conversation(context, opening, _deal(context, request)),
              ),
        ),
      ),
    );
  }

  Widget _conversation(
    BuildContext context,
    ConversationOpenState opening,
    ChatDeal deal,
  ) {
    final bid = widget.bid;
    final embed = ChatEmbed(
      subtitle: shoppingParcelDepartureLine(
        context.l10n,
        bid,
        isSender: widget.isSender,
      ),
      onOpenParcel: widget.onOpenParcel,
      onBlocked: _open,
    );
    if (opening is ConversationOpenSuccess) {
      return ConversationPage(
        // Relue, elle porte d'autres droits : l'écran repart d'elle.
        key: ObjectKey(opening.conversation),
        conversation: opening.conversation,
        deal: deal,
        embed: embed,
      );
    }
    final profile = (widget.isSender ? bid.travelerId : bid.senderId) ?? '';
    return ChatDealShell(
      name: (widget.isSender ? bid.travelerName : bid.senderName) ?? '',
      deal: deal,
      embed: embed,
      error: opening is ConversationOpenError ? opening.error : null,
      onRetry: _open,
      onOpenProfile: profile.isEmpty
          ? null
          : () => unawaited(
              context.push<void>(
                '/profile/public',
                extra: ProfilePublicArgs(userId: profile),
              ),
            ),
    );
  }

  ChatDeal _deal(BuildContext context, BidNegotiationState state) {
    final request = switch (state) {
      BidNegotiationLoaded(:final negotiation) => negotiation,
      _ => null,
    };
    return ChatDeal(
      // Vocaux et appel suivent le colis : la conversation se relit quand il
      // avance.
      parcelStatus: widget.bid.status,
      items: request == null ? const [] : _steps(context.l10n, request),
    );
  }

  /// Sans l'adresse du voyageur : elle est dans l'onglet « Colis ».
  List<ChatDealItem> _steps(AppLocalizations l, BidNegotiation request) {
    final stage = shoppingRequestStageOf(request, now: DateTime.now());
    return stage == null ? const [] : shoppingRequestItems(l, request, stage);
  }

  /// Ouvert par un lien, l'onglet « Colis », qui le mesure aussi, n'a pas
  /// encore été vu.
  void _logReached(BuildContext context) {
    if (!widget.isSender) return;
    final bid = widget.bid;
    ShoppingReachedLog.log(
      context,
      bidId: bid.id,
      step: shoppingReachedStepOf(bid),
      merchantCode: bid.shopping?.merchantCode,
      merchantName: bid.shopping?.merchantName,
    );
  }
}
