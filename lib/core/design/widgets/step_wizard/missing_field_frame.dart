import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Entoure un champ d'un contour orange et affiche sous lui le message de ce
/// qui manque, quand [active].
///
/// Le contour (2 px, `terra500`) est toujours présent, transparent au repos :
/// le champ ne bouge donc pas quand il se marque. Le message (`terra700`,
/// gras, 13 px) est une zone « live » : le lecteur d'écran l'annonce dès qu'il
/// apparaît.
///
/// Seul le premier champ manquant de l'écran passe [scrollTarget] : à chaque
/// passage à actif, ou à chaque nouvel [attempt] alors que le champ reste
/// actif (nouveau « Suivant » refusé), lui seul fait vibrer le téléphone, ramène
/// le champ dans l'écran et lui donne [focusNode]. Les autres cadres actifs
/// affichent contour et message sans vibrer ni défiler : un écran à plusieurs
/// champs manquants ne vibre qu'une fois et ne se dispute pas le défilement.
class MissingFieldFrame extends StatefulWidget {
  const MissingFieldFrame({
    super.key,
    required this.active,
    required this.message,
    required this.attempt,
    required this.child,
    this.scrollTarget = false,
    this.focusNode,
    this.radius = const BorderRadius.all(Radius.circular(DonyRadius.card)),
  });

  final bool active;

  /// Ce qui manque, en une phrase (« Indiquez le poids de votre colis »).
  final String message;

  /// Compteur d'essais de « Suivant » : un changement alors que [active]
  /// reste vrai rejoue le retour haptique, le défilement et le focus.
  final int attempt;

  final Widget child;

  /// Premier champ manquant de l'écran : défile jusqu'à lui et le focalise.
  final bool scrollTarget;

  /// Focus donné au champ quand [scrollTarget] est vrai.
  final FocusNode? focusNode;

  final BorderRadius radius;

  @override
  State<MissingFieldFrame> createState() => _MissingFieldFrameState();
}

class _MissingFieldFrameState extends State<MissingFieldFrame> {
  // Pas de setState : l'état visuel se lit sur `widget`. Ce State n'existe que
  // pour réagir au changement de `active` / `attempt` (didUpdateWidget).
  @override
  void didUpdateWidget(MissingFieldFrame oldWidget) {
    super.didUpdateWidget(oldWidget);
    final becameActive = widget.active && !oldWidget.active;
    final retried = widget.active && widget.attempt != oldWidget.attempt;
    if (!becameActive && !retried) return;

    // Une seule vibration par « Suivant » refusé : seul le premier champ
    // manquant (scrollTarget) la déclenche, pas chaque cadre actif.
    if (!widget.scrollTarget) return;
    HapticFeedback.mediumImpact();
    // Après l'image : le message vient d'être ajouté, la hauteur finale du
    // cadre est connue quand on défile.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      // Sans Scrollable parent, ensureVisible ne fait simplement rien.
      unawaited(
        Scrollable.ensureVisible(
          context,
          alignment: 0.15,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
        ),
      );
      widget.focusNode?.requestFocus();
    });
  }

  @override
  Widget build(BuildContext context) {
    final active = widget.active;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        DecoratedBox(
          key: const Key('missing-field-border'),
          decoration: BoxDecoration(
            borderRadius: widget.radius,
            border: Border.all(
              color: active ? DonyColors.terra500 : Colors.transparent,
              width: 2,
            ),
          ),
          child: widget.child,
        ),
        if (active) _Message(widget.message),
      ],
    );
  }
}

class _Message extends StatelessWidget {
  const _Message(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Semantics(
        liveRegion: true,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: DonyIcon('info', size: 16, color: cs.onSecondaryContainer),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                text,
                style: TextStyle(
                  color: cs.onSecondaryContainer,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  height: 1.3,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
