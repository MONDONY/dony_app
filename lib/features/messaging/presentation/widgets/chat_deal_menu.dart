import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/messaging/presentation/chat_deal.dart';
import 'package:flutter/material.dart';

/// Entrée du menu ⋯ d'une discussion apportée par son échange.
PopupMenuItem<String> chatDealMenuItem(
  BuildContext context,
  ChatDealAction action,
) {
  final cs = Theme.of(context).colorScheme;
  return PopupMenuItem<String>(
    key: Key('chat-menu-${action.id}'),
    value: action.id,
    child: Row(
      children: [
        DonyIcon(action.icon, size: 20, color: cs.onSurfaceVariant),
        const SizedBox(width: DonySpacing.sm),
        Flexible(
          child: Text(
            action.label,
            style: Theme.of(context).textTheme.bodyMedium,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    ),
  );
}
