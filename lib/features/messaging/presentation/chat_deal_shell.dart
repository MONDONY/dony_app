import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/error/error_presenter.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/messaging/presentation/chat_deal.dart';
import 'package:dony/features/messaging/presentation/chat_embed.dart';
import 'package:dony/features/messaging/presentation/widgets/chat_deal_body.dart';
import 'package:dony/features/messaging/presentation/widgets/chat_deal_menu.dart';
import 'package:dony/features/messaging/presentation/widgets/chat_embed_band.dart';
import 'package:dony/features/messaging/presentation/widgets/chat_participant_title.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// Discussion d'un échange dont la conversation n'est pas encore lue, ou ne se
/// lit pas : le résumé et la barre de décision sont déjà là, un squelette ou
/// « Réessayer » tient la place du fil. Décider ne dépend jamais de la
/// messagerie.
class ChatDealShell extends StatelessWidget {
  const ChatDealShell({
    super.key,
    required this.name,
    required this.deal,
    required this.onRetry,
    this.gpPro = false,
    this.error,
    this.onOpenProfile,
    this.embed,
  });

  final String name;
  final bool gpPro;
  final ChatDeal deal;

  /// Lecture impossible, et pourquoi. Nul : lecture en cours.
  final AppException? error;
  final VoidCallback onRetry;

  /// Nul sans profil à ouvrir.
  final VoidCallback? onOpenProfile;

  /// Discussion posée dans un autre écran, qui a déjà sa barre du haut.
  final ChatEmbed? embed;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final l = context.l10n;
    final shown = name.trim().isEmpty ? l.chatUnknownConversationLabel : name;
    final error = this.error;
    final failure = error == null
        ? null
        : ErrorPresenter.resolve(error, l10n: l);
    final embed = this.embed;
    final header = ChatParticipantHeader(
      enabled: onOpenProfile != null,
      semanticsLabel: gpPro
          ? l.chatOpenGpProParticipantProfileSemantics(shown)
          : l.chatOpenParticipantProfileSemantics(shown),
      onTap: onOpenProfile ?? () {},
      child: ChatParticipantTitle(
        name: shown,
        gpPro: gpPro,
        subtitle: embed?.subtitle ?? deal.subtitle,
        subtitleStyle: tt.bodySmall,
        subtitleMaxLines: embed == null ? 1 : 2,
      ),
    );
    final body = ChatDealBody(
      deal: deal,
      keyboardOpen: false,
      thread: failure == null
          ? const SingleChildScrollView(
              child: DonyChatSkeleton(key: Key('chat-deal-loading')),
            )
          : SingleChildScrollView(
              child: DonyEmptyState(
                key: const Key('chat-deal-error'),
                type: DonyEmptyStateType.error,
                iconAsset: 'wifi-off',
                title: failure.title,
                description: failure.message,
                actionLabel: l.commonRetry,
                onAction: onRetry,
              ),
            ),
    );
    if (embed != null) {
      return Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ChatEmbedBand(header: header),
            Expanded(child: body),
          ],
        ),
      );
    }
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: cs.surface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleSpacing: 0,
        leading: const DonyAppBarBackButton(),
        title: header,
        actions: [
          if (deal.menu.isNotEmpty)
            PopupMenuButton<String>(
              icon: DonyIcon('ellipsis', size: 22, color: cs.onSurface),
              onSelected: (value) => deal.menu
                  .firstWhere((action) => action.id == value)
                  .onSelected(),
              itemBuilder: (context) => [
                for (final action in deal.menu)
                  chatDealMenuItem(context, action),
              ],
            ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(height: 1, color: cs.outlineVariant),
        ),
      ),
      body: body,
    );
  }
}
