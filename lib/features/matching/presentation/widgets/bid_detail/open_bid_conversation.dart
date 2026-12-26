import 'package:dony/core/utils/maybe_read.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/messaging/bloc/open/conversation_open_bloc.dart';
import 'package:dony/features/messaging/bloc/open/conversation_open_event.dart';
import 'package:dony/features/shopping/bloc/shopping_parcel_tab_cubit.dart';
import 'package:dony/features/shopping/domain/shopping_parcel_tabs.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Ouvre la conversation du colis depuis sa fiche : l'onglet « Discussion »
/// d'un achat en ligne, l'écran de la conversation sinon.
///
/// Requiert un [ConversationOpenBloc] dans le contexte.
void openBidConversation(BuildContext context, BidModel bid) {
  if (shoppingParcelHasTabs(bid)) {
    final tabs = maybeRead<ShoppingParcelTabCubit>(context);
    if (tabs != null) return tabs.show(ShoppingParcelTab.discussion);
  }
  context.read<ConversationOpenBloc>().add(ConversationOpenRequested(bid.id));
}
