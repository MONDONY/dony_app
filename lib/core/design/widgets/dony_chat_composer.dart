import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// Actions photo de la barre de saisie : « + » (choix galerie / appareil
/// photo) et raccourci appareil photo.
///
/// [locked] : les photos ne sont pas (encore) permises, les deux boutons sont
/// grisés et leur tap appelle [onLocked] pour expliquer pourquoi.
class DonyComposerAttach {
  const DonyComposerAttach({
    required this.onPlus,
    required this.onCamera,
    required this.onLocked,
    this.locked = false,
  });

  final VoidCallback onPlus;
  final VoidCallback onCamera;
  final VoidCallback onLocked;
  final bool locked;
}

/// Micro de la barre de saisie (messages vocaux, YADO-2249) : il prend la place
/// du bouton d'envoi tant que le champ est vide.
///
/// [locked] : les vocaux ne sont pas (encore) permis, le micro est grisé et son
/// tap appelle [onLocked] pour expliquer pourquoi.
class DonyComposerMic {
  const DonyComposerMic({
    required this.onTap,
    required this.onLocked,
    this.locked = false,
  });

  final VoidCallback onTap;
  final VoidCallback onLocked;
  final bool locked;
}

/// Barre de saisie façon WhatsApp, partagée par le chat des messages et le fil
/// d'un ticket de support : « + » à gauche, champ au milieu, appareil photo à
/// l'intérieur à droite (masqué dès qu'un texte est saisi), bouton rond
/// d'envoi.
///
/// [canSend] est évaluée avec le texte courant à chaque frappe : l'appelant
/// décide (le support autorise l'envoi d'images sans texte). Aucun état local :
/// tout passe par un [ValueListenableBuilder] sur [controller].
class DonyChatComposer extends StatelessWidget {
  const DonyChatComposer({
    super.key,
    required this.controller,
    required this.hintText,
    required this.onSend,
    required this.canSend,
    this.focusNode,
    this.sending = false,
    this.attach,
    this.mic,
    this.above,
    this.maxLength,
    this.onSubmitted,
    this.showTopBorder = true,
  });

  final TextEditingController controller;
  final String hintText;
  final VoidCallback onSend;
  final bool Function(String draft) canSend;
  final FocusNode? focusNode;
  final bool sending;

  /// `null` : ni « + » ni appareil photo.
  final DonyComposerAttach? attach;

  /// `null` : pas de micro, le bouton d'envoi reste seul (chat du support,
  /// fonction éteinte). Sinon le micro remplace l'envoi tant que le champ est
  /// vide.
  final DonyComposerMic? mic;

  /// Contenu posé au-dessus de la pilule (vignettes d'images en attente).
  final Widget? above;
  final int? maxLength;

  /// Action du clavier (touche de validation) : le support y envoie le message.
  final ValueChanged<String>? onSubmitted;

  /// Faux sous une barre qui porte déjà le filet supérieur (barre de réponse).
  final bool showTopBorder;

  static const double _hit = 44;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final attach = this.attach;
    final animation = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 160);

    return AnimatedPadding(
      padding: EdgeInsets.only(bottom: bottom),
      duration: animation,
      curve: Curves.easeOutCubic,
      child: Container(
        decoration: BoxDecoration(
          color: cs.surface,
          border: showTopBorder
              ? Border(top: BorderSide(color: cs.outlineVariant))
              : null,
        ),
        padding: EdgeInsets.fromLTRB(
          DonySpacing.lg,
          DonySpacing.sm,
          DonySpacing.lg,
          DonySpacing.sm + MediaQuery.paddingOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ?above,
            Container(
              key: const Key('chat-composer-pill'),
              constraints: const BoxConstraints(maxHeight: 132),
              decoration: BoxDecoration(
                color: cs.surfaceContainerHighest,
                // Pas d'arrondi complet : la zone grandit avec le message.
                borderRadius: BorderRadius.circular(DonyRadius.card),
                border: context.a11y.highContrast
                    ? Border.all(color: cs.outline, width: 1.5)
                    : null,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: ValueListenableBuilder<TextEditingValue>(
                valueListenable: controller,
                builder: (context, value, _) {
                  final hasText = value.text.trim().isNotEmpty;
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      if (attach != null)
                        _IconAction(
                          key: const Key('chat-attach-button'),
                          icon: Icons.add_rounded,
                          semanticsLabel: attach.locked
                              ? context.l10n.chatPhotoLockedSemantics
                              : context.l10n.chatAttachPhotoTooltip,
                          dimmed: attach.locked,
                          onTap: attach.locked
                              ? attach.onLocked
                              : attach.onPlus,
                        )
                      else
                        const SizedBox(width: DonySpacing.sm),
                      Expanded(
                        child: DonyReplayMask(
                          child: TextField(
                            key: const Key('chat-composer-field'),
                            controller: controller,
                            focusNode: focusNode,
                            maxLines: null,
                            minLines: 1,
                            maxLength: maxLength,
                            onSubmitted: onSubmitted,
                            keyboardType: TextInputType.multiline,
                            textInputAction: TextInputAction.newline,
                            style: tt.bodyMedium?.copyWith(color: cs.onSurface),
                            decoration: InputDecoration(
                              hintText: hintText,
                              hintStyle: tt.bodyMedium?.copyWith(
                                color: cs.onSurfaceVariant,
                              ),
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              filled: false,
                              counterText: '',
                              contentPadding: const EdgeInsets.symmetric(
                                vertical: 11,
                              ),
                              isDense: true,
                            ),
                          ),
                        ),
                      ),
                      if (attach != null && !hasText)
                        _IconAction(
                          key: const Key('chat-camera-button'),
                          icon: Icons.photo_camera_outlined,
                          semanticsLabel: attach.locked
                              ? context.l10n.chatPhotoLockedSemantics
                              : context.l10n.commonTakePhoto,
                          dimmed: attach.locked,
                          onTap: attach.locked
                              ? attach.onLocked
                              : attach.onCamera,
                        ),
                      if (mic != null && !hasText)
                        _MicButton(
                          key: const Key('chat-mic-button'),
                          locked: mic!.locked,
                          onTap: mic!.locked ? mic!.onLocked : mic!.onTap,
                        )
                      else
                        _SendButton(
                          key: const Key('chat-send-button'),
                          enabled: canSend(value.text) && !sending,
                          sending: sending,
                          onTap: onSend,
                          duration: reduceMotion
                              ? Duration.zero
                              : const Duration(milliseconds: 150),
                        ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Icône seule de la pilule : zone tactile de 44 pt, nom accessible.
class _IconAction extends StatelessWidget {
  const _IconAction({
    super.key,
    required this.icon,
    required this.semanticsLabel,
    required this.onTap,
    this.dimmed = false,
  });

  final IconData icon;
  final String semanticsLabel;
  final VoidCallback onTap;
  final bool dimmed;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      label: semanticsLabel,
      container: true,
      excludeSemantics: true,
      child: DonyPressable(
        onTap: onTap,
        child: SizedBox(
          width: DonyChatComposer._hit,
          height: DonyChatComposer._hit,
          child: Opacity(
            opacity: dimmed ? 0.4 : 1,
            child: Icon(icon, size: 24, color: cs.onSurfaceVariant),
          ),
        ),
      ),
    );
  }
}

/// Bouton rond d'envoi : primaire quand [enabled], grisé sinon, spinner
/// pendant l'envoi.
class _SendButton extends StatelessWidget {
  const _SendButton({
    super.key,
    required this.enabled,
    required this.sending,
    required this.onTap,
    required this.duration,
  });

  final bool enabled;
  final bool sending;
  final VoidCallback onTap;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    if (sending) {
      return const SizedBox(
        width: DonyChatComposer._hit,
        height: DonyChatComposer._hit,
        child: Center(
          child: SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(strokeWidth: 2.5),
          ),
        ),
      );
    }
    // Zone tactile de 44 pt (opaque jusqu'aux bords), disque visuel de 38 pt
    // dont l'InkWell porte l'ondulation.
    return Semantics(
      button: true,
      enabled: enabled,
      label: context.l10n.chatSendMessageSemantics,
      container: true,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: enabled ? onTap : null,
        child: SizedBox(
          width: DonyChatComposer._hit,
          height: DonyChatComposer._hit,
          child: Center(
            child: AnimatedScale(
              scale: enabled ? 1.0 : 0.85,
              duration: duration,
              curve: Curves.easeOutCubic,
              child: Material(
                color: enabled ? cs.primary : cs.surface,
                shape: const CircleBorder(),
                // Ondulation seulement : le tap et le nom accessible sont portés
                // par le GestureDetector et le Semantics englobants.
                child: InkResponse(
                  customBorder: const CircleBorder(),
                  onTap: enabled ? onTap : null,
                  child: SizedBox(
                    width: 38,
                    height: 38,
                    child: DonyIcon(
                      'send',
                      color: enabled ? cs.onPrimary : cs.onSurfaceVariant,
                      size: 18,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Bouton rond du micro : primaire, grisé quand les vocaux ne sont pas permis.
class _MicButton extends StatelessWidget {
  const _MicButton({super.key, required this.locked, required this.onTap});

  final bool locked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final l = context.l10n;
    return Semantics(
      button: true,
      label: locked ? l.chatVoiceLockedSemantics : l.chatVoiceRecordTooltip,
      container: true,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: DonyChatComposer._hit,
          height: DonyChatComposer._hit,
          child: Center(
            child: Opacity(
              opacity: locked ? 0.4 : 1,
              child: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: cs.primary,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Icon(Icons.mic_rounded, size: 20, color: cs.onPrimary),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
