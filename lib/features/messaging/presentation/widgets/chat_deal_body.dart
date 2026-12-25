import 'package:dony/core/design/design_system.dart';
import 'package:dony/features/messaging/presentation/chat_deal.dart';
import 'package:flutter/material.dart';

/// Corps d'une discussion qui porte un échange ([ChatDeal]) : résumé épinglé,
/// fil, barre de décision, saisie.
///
/// Le fil garde toujours une place : le résumé et la barre sont plafonnés et
/// défilent en eux-mêmes au-delà. Clavier ouvert, ils se réduisent.
class ChatDealBody extends StatelessWidget {
  const ChatDealBody({
    super.key,
    required this.deal,
    required this.keyboardOpen,
    required this.thread,
    this.notices = const SizedBox.shrink(),
    this.composer,
  });

  final ChatDeal deal;

  /// Lu au-dessus du `Scaffold` : son corps ne voit plus le clavier.
  final bool keyboardOpen;
  final Widget thread;

  /// Rétention, support, lecture seule.
  final Widget notices;

  /// Saisie, nulle tant que la conversation n'est pas lue.
  final Widget? composer;

  /// Part du corps que la barre de décision ne dépasse jamais.
  static const double _barShare = 0.42;

  /// Part de ce qui reste au-dessus de la barre laissée au résumé déplié.
  static const double _headerShare = 0.75;

  @override
  Widget build(BuildContext context) {
    final bar = deal.bar;
    final header = deal.header;
    final composer = this.composer;
    return LayoutBuilder(
      builder: (context, body) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: LayoutBuilder(
              builder: (context, top) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (header != null)
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: top.maxHeight * _headerShare,
                      ),
                      child: header(
                        context,
                        compact: keyboardOpen,
                        notices: notices,
                      ),
                    )
                  else
                    // Sans résumé, les rappels sont en tête. Gardés montés :
                    // la ligne du support ne se relit pas à chaque ouverture
                    // du clavier.
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: top.maxHeight * _headerShare,
                      ),
                      child: SingleChildScrollView(
                        child: Visibility(
                          visible: !keyboardOpen,
                          maintainState: true,
                          child: notices,
                        ),
                      ),
                    ),
                  Expanded(child: thread),
                ],
              ),
            ),
          ),
          if (bar != null)
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: body.maxHeight * _barShare,
              ),
              child: _Bar(
                last: composer == null,
                child: bar(context, compact: keyboardOpen),
              ),
            ),
          ?composer,
        ],
      ),
    );
  }
}

/// Barre de décision, collée à la saisie. Trop haute pour sa place, elle défile
/// depuis le bas : les boutons d'abord.
class _Bar extends StatelessWidget {
  const _Bar({required this.child, required this.last});

  final Widget child;

  /// Rien dessous : elle porte la marge du bas de l'écran.
  final bool last;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return DecoratedBox(
      key: const Key('chat-deal-bar'),
      decoration: BoxDecoration(
        color: cs.surface,
        border: Border(top: BorderSide(color: cs.outlineVariant)),
      ),
      child: SafeArea(
        top: false,
        bottom: last,
        child: SingleChildScrollView(
          reverse: true,
          physics: const ClampingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            DonySpacing.base,
            DonySpacing.md,
            DonySpacing.base,
            DonySpacing.xs,
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Phrases toutes prêtes, sur une ligne qui défile.
class ChatQuickReplies extends StatelessWidget {
  const ChatQuickReplies({
    super.key,
    required this.replies,
    required this.onSelected,
  });

  final List<String> replies;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Material(
      key: const Key('chat-quick-replies'),
      color: cs.surface,
      shape: Border(top: BorderSide(color: cs.outlineVariant)),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(
          DonySpacing.base,
          DonySpacing.sm,
          DonySpacing.base,
          0,
        ),
        child: Row(
          spacing: DonySpacing.sm,
          children: [
            for (final (i, reply) in replies.indexed)
              InkWell(
                key: Key('chat-quick-reply-$i'),
                onTap: () => onSelected(i),
                borderRadius: BorderRadius.circular(DonyRadius.full),
                child: Container(
                  constraints: const BoxConstraints(
                    minHeight: kDonyMinTapTarget,
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: DonySpacing.base,
                    vertical: DonySpacing.sm,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(DonyRadius.full),
                    border: Border.all(color: cs.outline),
                  ),
                  child: Center(
                    widthFactor: 1,
                    child: Text(
                      reply,
                      maxLines: 1,
                      softWrap: false,
                      style: tt.titleSmall?.copyWith(color: cs.onSurface),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
