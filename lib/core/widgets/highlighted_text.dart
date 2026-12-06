import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/utils/text_search.dart';
import 'package:flutter/material.dart';

/// Texte sur une ligne dont le terme de recherche [query] est surligné (casse
/// et accents ignorés). Sans recherche, ou terme absent : le texte tel quel.
/// Repris par les cartes de colis des listes du voyageur (`BidCard`,
/// `ExternalParcelCard`).
class HighlightedText extends StatelessWidget {
  final String text;
  final String query;
  final TextStyle? style;

  const HighlightedText({
    super.key,
    required this.text,
    required this.query,
    this.style,
  });

  @override
  Widget build(BuildContext context) {
    final q = normalizeSearch(query.trim());
    if (q.isEmpty) {
      return Text(
        text,
        style: style,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      );
    }
    // normalizeSearch préserve la longueur → les index sont valides sur `text`.
    final idx = normalizeSearch(text).indexOf(q);
    if (idx < 0 || idx + q.length > text.length) {
      return Text(
        text,
        style: style,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      );
    }
    final cs = Theme.of(context).colorScheme;
    final highlight = (style ?? const TextStyle()).copyWith(
      backgroundColor: cs.warningLight,
      color: cs.onSurface,
      fontWeight: FontWeight.w800,
    );
    return Text.rich(
      TextSpan(
        style: style,
        children: [
          TextSpan(text: text.substring(0, idx)),
          TextSpan(text: text.substring(idx, idx + q.length), style: highlight),
          TextSpan(text: text.substring(idx + q.length)),
        ],
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }
}
