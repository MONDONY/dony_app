import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Fait défiler le [Scrollable] qui contient [context] pour montrer tout le
/// widget de [context] (par exemple un champ et la liste de propositions
/// posée dessous) dans la zone visible, au-dessus du clavier quand l'écran
/// se redimensionne pour lui.
///
/// Règle : le bas du widget d'abord (la liste entière), sauf si le widget
/// est plus haut que la zone visible, auquel cas son haut (le champ) reste en
/// tête. Rien ne bouge quand tout est déjà visible. Sans [Scrollable] parent,
/// ou avant la première mise en page, l'appel ne fait rien.
Future<void> revealInScrollable(
  BuildContext context, {
  Duration duration = const Duration(milliseconds: 220),
  Curve curve = Curves.easeOutCubic,
}) async {
  final box = context.findRenderObject();
  if (box == null || !box.attached) return;
  final position = Scrollable.maybeOf(context)?.position;
  final viewport = RenderAbstractViewport.maybeOf(box);
  if (position == null || viewport == null) return;
  if (!position.hasContentDimensions || !position.hasViewportDimension) return;
  // Décalage qui pose le haut du widget en haut de la zone visible, et celui
  // qui pose son bas en bas de la zone visible.
  final top = viewport.getOffsetToReveal(box, 0).offset;
  final bottom = viewport.getOffsetToReveal(box, 1).offset;
  var target = position.pixels;
  if (target < bottom) target = bottom;
  if (target > top) target = top;
  target = target.clamp(position.minScrollExtent, position.maxScrollExtent);
  if ((target - position.pixels).abs() < 1) return;
  if (duration == Duration.zero) {
    position.jumpTo(target);
    return;
  }
  await position.animateTo(target, duration: duration, curve: curve);
}
