import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/matching/presentation/widgets/parcel_status_pill.dart';
import 'package:dony/features/messaging/bloc/conversation_list/conversation_list_bloc.dart';
import 'package:dony/features/messaging/bloc/conversation_list/conversation_list_event.dart';
import 'package:dony/features/messaging/bloc/conversation_presence/conversation_presence_cubit.dart';
import 'package:dony/features/messaging/data/models/conversation_model.dart';
import 'package:dony/features/messaging/presentation/chat_labels.dart';
import 'package:dony/features/messaging/presentation/presence_labels.dart';
import 'package:dony/features/messaging/presentation/widgets/inquiry_note.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

class ConversationTile extends StatelessWidget {
  final ConversationModel conversation;

  /// Mode sélection (FLUTTER-M4) : `null` hors sélection, sinon l'état de la
  /// case à cocher affichée devant l'avatar.
  final bool? selected;

  /// Remplace l'ouverture du chat (le tap coche la case en mode sélection).
  final VoidCallback? onTap;

  /// Appui long : ouvre le mode sélection.
  final VoidCallback? onLongPress;

  const ConversationTile({
    super.key,
    required this.conversation,
    this.selected,
    this.onTap,
    this.onLongPress,
  });

  Future<void> _openChat(BuildContext context) async {
    // Le chat a son propre ChatBloc (registerFactory) : la liste ne sait
    // pas qu'un message a été envoyé/lu tant qu'on ne recharge pas au
    // retour (règle CLAUDE.md « Rafraîchissement après navigation »).
    final bloc = context.read<ConversationListBloc>();
    await context.push(
      '/conversations/${conversation.id}',
      extra: conversation,
    );
    bloc.add(const ConversationsLoadRequested());
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final l = context.l10n;
    final participant = conversation.otherParticipant;
    final unread = conversation.hasUnread;
    // État du colis (FLUTTER-EZ) : aucun badge sans statut servi (ancien back,
    // conversation sans colis) ni pour un statut sans libellé.
    final parcelBadge = conversation.parcelStatus == null
        ? null
        : parcelStatusBadge(
            cs,
            l,
            conversation.parcelStatus,
            returnPending: conversation.returnPending,
            shopping:
                conversation.parcelKind == ConversationModel.parcelKindShopping,
          );

    final isSelected = selected ?? false;
    // Surlignage : sélection d'abord, puis non-lu (teinte primary légère par
    // dessus la surface, lisible en clair comme en sombre).
    final background = isSelected
        ? Color.alphaBlend(cs.primary.withValues(alpha: 0.12), cs.surface)
        : unread
        ? Color.alphaBlend(cs.primary.withValues(alpha: 0.06), cs.surface)
        : cs.surface;
    return Semantics(
      selected: selected == null ? null : isSelected,
      onLongPressHint: onLongPress == null
          ? null
          : l.conversationSelectLongPressHint,
      child: Material(
        color: background,
        child: InkWell(
          onTap: onTap ?? () => _openChat(context),
          onLongPress: onLongPress,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: DonySpacing.lg,
              vertical: 12,
            ),
            child: Row(
              children: [
                // Case à cocher du mode sélection, glissée devant l'avatar.
                AnimatedSize(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOutCubic,
                  child: selected == null
                      ? const SizedBox.shrink()
                      : Padding(
                          padding: const EdgeInsets.only(right: DonySpacing.sm),
                          child: _SelectionCheck(
                            key: Key('conversation-select-${conversation.id}'),
                            selected: isSelected,
                            cs: cs,
                          ),
                        ),
                ),
                Stack(
                  children: [
                    DonyAvatar(
                      name: participant.name.isNotEmpty
                          ? participant.name
                          : '?',
                      imageUrl: participant.avatarUrl,
                    ),
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: _OnlineDot(
                        conversationId: conversation.id,
                        ringColor: background,
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: DonySpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: _NameAndPresence(
                              conversationId: conversation.id,
                              name: participant.name.isNotEmpty
                                  ? participant.name
                                  : l.conversationUserFallback,
                              nameStyle: tt.titleLarge?.copyWith(
                                fontWeight: unread
                                    ? FontWeight.w800
                                    : FontWeight.w700,
                                color: cs.onSurface,
                              ),
                            ),
                          ),
                          if (conversation.notificationsMuted) ...[
                            const SizedBox(width: DonySpacing.xs),
                            Semantics(
                              label: l.conversationNotificationsMutedSemantics,
                              child: Icon(
                                Icons.notifications_off_outlined,
                                key: const Key('conversation-tile-muted'),
                                size: 14,
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                          ],
                          if (conversation.lastMessageAt != null) ...[
                            const SizedBox(width: DonySpacing.xs),
                            Text(
                              formatConversationTime(
                                l,
                                conversation.lastMessageAt!,
                              ),
                              style: tt.labelSmall?.copyWith(
                                color: unread
                                    ? cs.primary
                                    : cs.onSurfaceVariant,
                                fontWeight: unread
                                    ? FontWeight.w700
                                    : FontWeight.w400,
                              ),
                            ),
                          ],
                        ],
                      ),
                      if (_contextLabel(l, conversation) != null ||
                          parcelBadge != null) ...[
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            if (_contextLabel(l, conversation)
                                case final label?)
                              Flexible(
                                child: _TripLabel(
                                  label: label,
                                  iconAsset:
                                      conversation.isRecipientConversation
                                      ? 'package'
                                      : conversation.isGpProInquiry
                                      ? 'user'
                                      : 'plane',
                                  cs: cs,
                                  tt: tt,
                                ),
                              ),
                            if (parcelBadge != null) ...[
                              const SizedBox(width: DonySpacing.sm),
                              ParcelStatusPill(
                                key: const Key(
                                  'conversation-tile-parcel-status',
                                ),
                                badge: parcelBadge,
                                compact: true,
                              ),
                            ],
                          ],
                        ),
                      ],
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              _previewText(l, conversation),
                              style: tt.bodySmall?.copyWith(
                                color: unread
                                    ? cs.onSurface
                                    : cs.onSurfaceVariant,
                                fontWeight: unread
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: DonySpacing.xs),
                          if (unread && conversation.unreadCount > 0)
                            _UnreadBadge(
                              count: conversation.unreadCount,
                              cs: cs,
                              tt: tt,
                            ),
                        ],
                      ),
                    ],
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

/// Le nom, puis en petit « En ligne » ou « Actif il y a 3 h ». Sur la même
/// ligne : la présence arrive après la liste, une ligne de plus ferait sauter
/// toutes les conversations. Si la place manque, le nom est coupé avant elle.
class _NameAndPresence extends StatelessWidget {
  const _NameAndPresence({
    required this.conversationId,
    required this.name,
    required this.nameStyle,
  });

  final String conversationId;
  final String name;
  final TextStyle? nameStyle;

  /// Part de la ligne que la présence peut prendre : assez pour le texte le
  /// plus long à 360 dp, sans effacer le nom en grand texte.
  static const _presenceShare = 0.6;

  @override
  Widget build(BuildContext context) {
    final presence = context.select(
      (ConversationPresenceCubit? c) => c?.state[conversationId],
    );
    final label = presenceLabel(context.l10n, presence);
    final nameText = Text(
      name,
      style: nameStyle,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
    if (label == null) return nameText;

    final cs = Theme.of(context).colorScheme;
    final online = presence!.online;
    return LayoutBuilder(
      builder: (context, constraints) => Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Flexible(child: nameText),
          const SizedBox(width: 6),
          ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: constraints.maxWidth * _presenceShare,
            ),
            child: Text(
              label,
              key: const Key('conversation-tile-presence'),
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: online ? cs.success : cs.onSurfaceVariant,
                fontWeight: online ? FontWeight.w700 : FontWeight.w500,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

/// Point vert de l'interlocuteur en ligne, à côté du texte qui le dit
/// ([_NameAndPresence]) et que le lecteur d'écran annonce. Rien hors d'un `PresenceScope` (liste
/// des archives) ou sans présence connue.
class _OnlineDot extends StatelessWidget {
  const _OnlineDot({required this.conversationId, required this.ringColor});

  final String conversationId;
  final Color ringColor;

  @override
  Widget build(BuildContext context) {
    final online = context.select(
      (ConversationPresenceCubit? c) =>
          c?.state[conversationId]?.online ?? false,
    );
    if (!online) return const SizedBox.shrink();
    return DonyPresenceDot(ringColor: ringColor);
  }
}

/// Case ronde du mode sélection. L'état coché est porté par la [Semantics]
/// de la tuile : la case elle-même n'est pas un contrôle séparé.
class _SelectionCheck extends StatelessWidget {
  final bool selected;
  final ColorScheme cs;
  const _SelectionCheck({super.key, required this.selected, required this.cs});

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOutCubic,
        width: 24,
        height: 24,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: selected ? cs.primary : Colors.transparent,
          border: Border.all(
            color: selected ? cs.primary : cs.outline,
            width: 2,
          ),
        ),
        child: selected
            ? Icon(Icons.check_rounded, size: 16, color: cs.onPrimary)
            : null,
      ),
    );
  }
}

/// Ligne de contexte sous le nom : le trajet, précédé pour une conversation
/// voyageur ↔ destinataire du rôle de l'interlocuteur tel que servi
/// (« Destinataire · Paris → Dakar ») pour la distinguer du fil avec
/// l'expéditeur du même colis. Une question à un GP Pro sans trajet dit
/// « Question à un GP Pro ».
String? _contextLabel(AppLocalizations l, ConversationModel c) {
  // Question à un GP Pro sans trajet (lot C) : pas de trajet à montrer.
  if (c.isGpProInquiry) return l.inquiryGpProBannerLabel;
  final trip = c.tripLabel;
  if (!c.isRecipientConversation) return trip;
  final served = c.otherParticipant.role?.trim();
  final role = (served != null && served.isNotEmpty)
      ? served
      : (c.viewerIsRecipient
            ? l.conversationKindTravelerFallback
            : l.conversationKindRecipientFallback);
  return trip == null ? role : '$role · $trip';
}

String _previewText(AppLocalizations l, ConversationModel c) {
  final preview = c.lastMessagePreview;
  if (preview == null || preview.isEmpty) {
    // Le back n'envoie aucun message d'accueil dans une question : la note
    // d'accueil du fil vide en tient lieu.
    if (c.isInquiry) return inquiryIntroText(l, c);
    return l.conversationStartedFallback;
  }
  return chatPreviewLabel(l, preview);
}

String formatConversationTime(AppLocalizations l, DateTime dt) {
  final local = dt.isUtc ? dt.toLocal() : dt;
  final now = DateTime.now();
  final diff = now.difference(local);
  if (diff.inMinutes < 1) {
    return l.conversationTimeJustNow;
  }
  final isToday =
      now.year == local.year &&
      now.month == local.month &&
      now.day == local.day;
  if (isToday) {
    return DateFormat.jm(l.localeName).format(local);
  }
  if (diff.inDays < 7) {
    return DateFormat.E(l.localeName).format(local);
  }
  return DateFormat.MMMd(l.localeName).format(local);
}

class _TripLabel extends StatelessWidget {
  final String label;
  final String iconAsset;
  final ColorScheme cs;
  final TextTheme tt;
  const _TripLabel({
    required this.label,
    required this.iconAsset,
    required this.cs,
    required this.tt,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        DonyIcon(iconAsset, size: 11, color: cs.primary),
        const SizedBox(width: DonySpacing.xs),
        Flexible(
          child: Text(
            label,
            style: tt.labelSmall?.copyWith(
              color: cs.primary,
              fontWeight: FontWeight.w500,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

class _UnreadBadge extends StatelessWidget {
  final int count;
  final ColorScheme cs;
  final TextTheme tt;
  const _UnreadBadge({required this.count, required this.cs, required this.tt});

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 20),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: cs.primary,
        borderRadius: BorderRadius.circular(DonyRadius.full),
      ),
      child: Text(
        count > 99 ? '99+' : '$count',
        style: tt.labelSmall?.copyWith(
          color: cs.onPrimary,
          fontWeight: FontWeight.w700,
          fontSize: 11,
        ),
        textAlign: TextAlign.center,
      ),
    );
  }
}
