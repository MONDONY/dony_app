import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// Bande d'une discussion posée dans un autre écran, à la place de la barre du
/// haut : l'interlocuteur, puis l'appel et le menu.
class ChatEmbedBand extends StatelessWidget {
  const ChatEmbedBand({
    super.key,
    required this.header,
    this.actions = const [],
  });

  final Widget header;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return DonyReplayMask(
      child: Material(
        key: const Key('chat-embed-band'),
        color: cs.surface,
        shape: Border(bottom: BorderSide(color: cs.outlineVariant)),
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            DonySpacing.base,
            DonySpacing.xs,
            // Le menu porte sa propre marge.
            actions.isEmpty ? DonySpacing.base : DonySpacing.xs,
            DonySpacing.xs,
          ),
          child: ConstrainedBox(
            // Celle du menu : la bande ne bouge pas quand il arrive.
            constraints: const BoxConstraints(
              minHeight: kMinInteractiveDimension,
            ),
            child: Row(
              children: [
                Expanded(child: header),
                ...actions,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// « Appeler » de la bande. En grand texte, l'icône seule : le nom garde sa
/// place.
class ChatEmbedCallButton extends StatelessWidget {
  const ChatEmbedCallButton({
    super.key,
    required this.onPressed,
    this.loading = false,
  });

  final VoidCallback onPressed;

  /// Numéro demandé au serveur : l'appel attend.
  final bool loading;

  static const double _labelMaxScale = 1.2;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final labelled =
        MediaQuery.textScalerOf(context).scale(1) <= _labelMaxScale;
    return Tooltip(
      message: labelled ? '' : l.chatCallTooltip,
      child: Semantics(
        button: true,
        label: l.chatCallTooltip,
        excludeSemantics: true,
        child: Material(
          key: const Key('chat-embed-call'),
          color: cs.primaryContainer,
          borderRadius: BorderRadius.circular(DonyRadius.full),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: loading ? null : onPressed,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minWidth: kDonyMinTapTarget,
                minHeight: kDonyMinTapTarget,
              ),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: labelled ? DonySpacing.base : 0,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  spacing: DonySpacing.sm,
                  children: [
                    if (loading)
                      SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: cs.primary,
                        ),
                      )
                    else
                      DonyIcon('phone', size: 18, color: cs.primary),
                    if (labelled)
                      Text(
                        l.chatCallTooltip,
                        maxLines: 1,
                        softWrap: false,
                        style: tt.labelLarge?.copyWith(color: cs.primary),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
