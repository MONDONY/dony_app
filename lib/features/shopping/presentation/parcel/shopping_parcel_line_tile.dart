import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:flutter/material.dart';

/// Geste court à droite d'une ligne, à la place du chevron (« Ajouter »).
typedef ShoppingParcelLineAction = ({
  Key key,
  String label,

  /// Lu par le lecteur d'écran (« Ajouter le numéro »).
  String semantics,
  VoidCallback onTap,
});

/// Une ligne de la fiche d'un achat : icône, titre, précision, chevron. Toute
/// la ligne se touche ; sans [onTap], elle se lit seulement.
class ShoppingParcelLineTile extends StatelessWidget {
  const ShoppingParcelLineTile({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.subtitleMaxLines,
    this.onTap,
    this.action,
  });

  final String icon;
  final String title;
  final String? subtitle;

  /// Pour une précision de longueur libre (noms des articles), que la feuille
  /// de la ligne montre en entier.
  final int? subtitleMaxLines;
  final VoidCallback? onTap;
  final ShoppingParcelLineAction? action;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final sub = subtitle;
    final act = action;
    final text = Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          title,
          style: tt.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: cs.onSurface,
            height: 1.35,
          ),
        ),
        if (sub != null)
          Text(
            sub,
            maxLines: subtitleMaxLines,
            overflow: subtitleMaxLines == null ? null : TextOverflow.ellipsis,
            style: tt.bodySmall?.copyWith(
              color: cs.onSurfaceVariant,
              height: 1.35,
              letterSpacing: 0,
            ),
          ),
      ],
    );
    final body = MergeSemantics(
      child: Semantics(
        button: onTap != null,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: EdgeInsetsDirectional.fromSTEB(
              DonySpacing.base,
              _vertical,
              act == null ? DonySpacing.md : 0,
              _vertical,
            ),
            child: Row(
              children: [
                DonyIcon(icon, size: 20, color: cs.primary),
                const SizedBox(width: DonySpacing.md),
                Expanded(child: text),
                if (act == null && onTap != null) ...[
                  const SizedBox(width: DonySpacing.sm),
                  DonyIcon(
                    'chevron-right',
                    size: 18,
                    color: cs.onSurfaceVariant,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
    if (act == null) return body;
    return Row(
      children: [
        Expanded(child: body),
        Semantics(
          button: true,
          label: act.semantics,
          excludeSemantics: true,
          onTap: act.onTap,
          child: TextButton(
            key: act.key,
            onPressed: act.onTap,
            style: TextButton.styleFrom(
              minimumSize: const Size(kDonyMinTapTarget, kDonyMinTapTarget),
              padding: const EdgeInsetsDirectional.only(
                start: DonySpacing.md,
                end: DonySpacing.base,
              ),
            ),
            child: Text(act.label, maxLines: 1, softWrap: false),
          ),
        ),
      ],
    );
  }

  static const double _vertical = 6;
}
