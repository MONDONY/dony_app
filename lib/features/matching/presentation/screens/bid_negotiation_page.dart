import 'package:dony/core/di/injection.dart';
import 'package:dony/core/utils/maybe_read.dart';
import 'package:dony/features/auth/bloc/auth_bloc.dart';
import 'package:dony/features/auth/bloc/auth_state.dart';
import 'package:dony/features/matching/bloc/bid_acceptance_bloc.dart';
import 'package:dony/features/matching/bloc/bid_negotiation_bloc.dart';
import 'package:dony/features/matching/bloc/bid_negotiation_event.dart';
import 'package:dony/features/matching/presentation/screens/bid_negotiation_thread_screen.dart';
import 'package:dony/features/messaging/data/models/conversation_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// [BidNegotiationThreadScreen] et les blocs qu'il attend, pour ses deux
/// entrées : la route `/bids/:bidId/negotiation`, et la conversation d'un achat
/// en ligne ouverte depuis Messages ou une notification ([conversation]).
class BidNegotiationPage extends StatelessWidget {
  const BidNegotiationPage({
    super.key,
    required this.bidId,
    this.archived = false,
    this.conversation,
  });

  final String bidId;
  final bool archived;
  final ConversationModel? conversation;

  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider<BidNegotiationBloc>(
        create: (_) =>
            getIt<BidNegotiationBloc>()
              ..add(BidNegotiationFetchRequested(bidId)),
      ),
      // Accord en espèces côté voyageur (FLUTTER-H7) : le fil règle la
      // commission par le même flux que le détail du colis. Pas de BidBloc
      // ici : il masquerait le BidBloc global que refreshActivityAfterBidChange
      // rafraîchit ; le refus du colis crée le sien sous la barre d'actions.
      BlocProvider<BidAcceptanceBloc>(
        create: (_) => getIt<BidAcceptanceBloc>(),
      ),
    ],
    child: BidNegotiationThreadScreen(
      bidId: bidId,
      // Sert seulement à poser les bulles du bon côté (FLUTTER-BM) : le fil
      // sait se replier sans lui.
      viewerUserId: maybeRead<AuthBloc>(context)?.state.currentUser?.id,
      archived: archived,
      conversation: conversation,
    ),
  );
}
