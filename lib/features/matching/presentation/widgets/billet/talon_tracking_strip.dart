import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/utils/share_position.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/tracking_actions.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

/// Bande « numéro de suivi » en pied de talon : code-barres décoratif,
/// numéro, aide « identifiant public, pas un code de remise » (FLUTTER-J2),
/// et actions Copier / Partager.
class TalonTrackingStrip extends StatelessWidget {
  final String trackingNumber;

  /// Jeton de la page publique de suivi (`BidModel.trackingToken`). Quand il
  /// est connu, le partage porte le lien https en plus du numéro : sans lui,
  /// le destinataire recevait un numéro seul et n'avait rien à ouvrir.
  final String? trackingToken;

  const TalonTrackingStrip({
    super.key,
    required this.trackingNumber,
    this.trackingToken,
  });

  String _shareText(AppLocalizations l) {
    final token = trackingToken;
    if (token == null || token.isEmpty) {
      return l.ticketShareTrackingMessage(trackingNumber);
    }
    return l.ticketShareTrackingMessageWithLink(
      trackingNumber,
      trackingPublicUrl(token),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final l = context.l10n;

    return Container(
      padding: const EdgeInsets.only(top: DonySpacing.md),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: cs.outline)),
      ),
      child: Row(
        children: [
          const _BarcodeGlyph(),
          const SizedBox(width: DonySpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l.ticketTrackingNumberSectionLabel,
                  style: tt.bodySmall?.copyWith(
                    // bodySmall (12px) — plancher HIG ≥ 12px
                    color: cs.onSurfaceVariant,
                    letterSpacing: 0.6,
                  ),
                ),
                // Toujours en entier : il s'affichait tronqué (« DON-MZ3DWW… »,
                // recette Redmi, 360 dp). Il tient sur une ligne à 360 dp ; en
                // très grand texte, il passe à la ligne plutôt que de se couper.
                Text(
                  trackingNumber,
                  key: const Key('talon-tracking-number'),
                  style: tt.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.5,
                  ),
                ),
                // Le numéro est public (page de suivi, destinataire) : vu des
                // deux côtés, il passait pour un code en double (FLUTTER-J2).
                Text(
                  l.ticketTrackingNumberHelp,
                  key: const Key('talon-tracking-help'),
                  style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                ),
              ],
            ),
          ),
          // Copier et Partager l'un sur l'autre : côte à côte, ils prenaient
          // 96 dp de large et ne laissaient au numéro que ~140 dp à 360 dp.
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                key: const Key('talon-copy-button'),
                icon: DonyIcon('copy', color: cs.primary, size: 20),
                tooltip: l.commonCopy,
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: trackingNumber));
                  DonySnackbar.show(
                    context,
                    message: l.ticketTrackingNumberCopiedSnackbar,
                    type: DonySnackbarType.success,
                  );
                },
              ),
              IconButton(
                key: const Key('talon-share-button'),
                icon: DonyIcon('share-curved', color: cs.primary, size: 20),
                tooltip: l.commonShare,
                onPressed: () => Share.share(
                  _shareText(l),
                  sharePositionOrigin: sharePositionOriginFor(context),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BarcodeGlyph extends StatelessWidget {
  const _BarcodeGlyph();

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      width: 40,
      height: 34,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(DonyRadius.sm),
        border: Border.all(color: cs.outline),
      ),
      child: CustomPaint(painter: _BarcodePainter(cs.onSurface)),
    );
  }
}

class _BarcodePainter extends CustomPainter {
  final Color color;
  _BarcodePainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = color;
    const widths = [2.0, 1.0, 3.0, 1.0, 2.0, 1.0, 1.0, 3.0, 2.0, 1.0];
    double x = 4;
    for (final w in widths) {
      canvas.drawRect(Rect.fromLTWH(x, 6, w, size.height - 12), p);
      x += w + 2;
    }
  }

  @override
  bool shouldRepaint(_BarcodePainter old) => old.color != color;
}
