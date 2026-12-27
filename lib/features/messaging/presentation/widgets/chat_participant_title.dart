import 'package:dony/core/design/design_system.dart';
import 'package:dony/features/messaging/data/models/conversation_presence.dart';
import 'package:dony/features/messaging/presentation/presence_labels.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// En-tête touchable d'une discussion : ouvre le profil de l'interlocuteur.
/// Inerte sans profil à ouvrir ([enabled] faux).
class ChatParticipantHeader extends StatelessWidget {
  final bool enabled;
  final String semanticsLabel;
  final VoidCallback onTap;
  final Widget child;
  const ChatParticipantHeader({
    super.key,
    required this.enabled,
    required this.semanticsLabel,
    required this.onTap,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    if (!enabled) return child;
    return Semantics(
      button: true,
      container: true,
      excludeSemantics: true,
      label: semanticsLabel,
      child: InkWell(
        key: const Key('chat-participant-header'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(DonyRadius.card),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: DonySpacing.xs),
          child: child,
        ),
      ),
    );
  }
}

/// Avatar, nom et ligne du dessous de l'interlocuteur, dans la barre du haut
/// d'une discussion.
class ChatParticipantTitle extends StatelessWidget {
  const ChatParticipantTitle({
    super.key,
    required this.name,
    this.avatarName,
    this.avatarUrl,
    this.subtitle,
    this.verified = false,
    this.gpPro = false,
    this.subtitleStyle,
    this.subtitleMaxLines = 1,
    this.presence,
  });

  final String name;

  /// Nom dont l'avatar prend les initiales, à défaut [name].
  final String? avatarName;
  final String? avatarUrl;
  final String? subtitle;
  final bool verified;
  final bool gpPro;

  /// Style du dessous, à défaut le plus petit libellé.
  final TextStyle? subtitleStyle;

  /// Une barre du haut n'a de place que pour une ligne.
  final int subtitleMaxLines;

  /// Présence de l'interlocuteur, devant [subtitle] : si la place manque, c'est
  /// lui qui est coupé.
  final ConversationPresence? presence;

  /// Interligne qui donne à `bodySmall` la hauteur de ligne de `labelSmall`.
  static double? _roleLineRatio(TextTheme tt) {
    final role = tt.labelSmall;
    final size = tt.bodySmall?.fontSize;
    if (role?.fontSize == null || role?.height == null || size == null) {
      return null;
    }
    return role!.fontSize! * role.height! / size;
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final subtitle = this.subtitle ?? '';
    return Row(
      children: [
        DonyAvatar(
          name: avatarName ?? name,
          imageUrl: avatarUrl,
          size: DonyAvatarSize.sm,
          verified: verified,
        ),
        const SizedBox(width: DonySpacing.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      name,
                      style: tt.titleLarge?.copyWith(
                        color: cs.onSurface,
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (gpPro) ...[
                    const SizedBox(width: DonySpacing.xs),
                    const GpProBadge(
                      size: GpProBadgeSize.compact,
                      surface: 'chat',
                      // Le tap appartient à l'en-tête (profil) ; le libellé de
                      // l'en-tête annonce GP Pro.
                      interactive: false,
                    ),
                  ],
                ],
              ),
              if (presenceLabel(context.l10n, presence) case final label?)
                Text.rich(
                  key: const Key('chat-participant-subtitle'),
                  TextSpan(
                    children: [
                      if (presence!.online)
                        const WidgetSpan(
                          alignment: PlaceholderAlignment.middle,
                          child: Padding(
                            padding: EdgeInsets.only(right: 5),
                            child: DonyPresenceDot(size: 7),
                          ),
                        ),
                      TextSpan(
                        text: label,
                        style: TextStyle(
                          color: presence!.online ? cs.success : null,
                          fontWeight: presence!.online
                              ? FontWeight.w700
                              : FontWeight.w600,
                        ),
                      ),
                      if (subtitle.isNotEmpty) TextSpan(text: ' · $subtitle'),
                    ],
                  ),
                  // Même hauteur de ligne que le rôle seul (`labelSmall`) : le
                  // nom ne bouge pas quand la présence arrive.
                  style:
                      (subtitleStyle ??
                              tt.bodySmall?.copyWith(
                                height: _roleLineRatio(tt),
                              ))
                          ?.copyWith(color: cs.onSurfaceVariant),
                  maxLines: subtitleMaxLines,
                  overflow: TextOverflow.ellipsis,
                )
              else if (subtitle.isNotEmpty)
                Text(
                  subtitle,
                  key: const Key('chat-participant-subtitle'),
                  style: (subtitleStyle ?? tt.labelSmall)?.copyWith(
                    color: cs.onSurfaceVariant,
                  ),
                  maxLines: subtitleMaxLines,
                  overflow: TextOverflow.ellipsis,
                ),
            ],
          ),
        ),
      ],
    );
  }
}
