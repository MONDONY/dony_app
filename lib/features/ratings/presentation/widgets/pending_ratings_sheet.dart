import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/ratings/data/models/rating_request.dart';
import 'package:dony/features/ratings/presentation/rating_routes.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

/// Source de la file ouverte depuis la feuille du shell.
const String kRatingQueueAppOpenSource = 'app_open';

/// Feuille « N avis à donner » (planche 4), ouverte par le shell à
/// l'ouverture ou au retour au premier plan : une ligne par avis, le délai le
/// plus court, « donner mes avis » puis « plus tard », empilés en pleine
/// largeur dans le `stickyBottom`.
abstract final class PendingRatingsSheet {
  /// Se termine à la fermeture de la feuille. « donner mes avis » ouvre la
  /// file ; une ligne l'ouvre sur cet avis ; « plus tard » ferme seulement.
  static Future<void> show(
    BuildContext context,
    List<RatingRequest> requests, {
    DateTime? now,
  }) async {
    final router = GoRouter.of(context);
    final l = context.l10n;
    final choice = await DonyBottomSheet.show<_Choice>(
      context,
      title: l.ratingPendingSheetTitle(requests.length),
      subtitle: l.ratingPendingSheetBody,
      analyticsName: 'ratings/pending-sheet',
      stickyBottom: Builder(
        builder: (ctx) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DonyButton(
              label: ctx.l10n.ratingPendingSheetCta,
              flat: true,
              onPressed: () => Navigator.of(ctx).pop(const _Choice(null)),
            ),
            const SizedBox(height: DonySpacing.xs),
            SizedBox(
              height: kDonyMinTapTarget,
              child: TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: Text(
                  ctx.l10n.ratingQueueLater,
                  maxLines: 1,
                  softWrap: false,
                ),
              ),
            ),
          ],
        ),
      ),
      child: _PendingRatingsList(
        requests: requests,
        now: now ?? DateTime.now(),
      ),
    );
    if (choice == null) return;
    await router.push<void>(
      Uri(
        path: kRatingQueueRoute,
        queryParameters: {
          if (choice.focusBidId != null) 'focus': choice.focusBidId,
          'source': kRatingQueueAppOpenSource,
        },
      ).toString(),
    );
  }
}

/// Réponse de la feuille : la file, éventuellement placée sur un colis.
class _Choice {
  const _Choice(this.focusBidId);

  final String? focusBidId;
}

class _PendingRatingsList extends StatelessWidget {
  const _PendingRatingsList({required this.requests, required this.now});

  final List<RatingRequest> requests;
  final DateTime now;

  /// Jours pleins avant la clôture du premier avis à échoir, jamais négatif.
  int get _daysLeft {
    final soonest = requests
        .map((r) => r.expiresAt)
        .reduce((a, b) => a.isBefore(b) ? a : b);
    final days = soonest.difference(now).inDays;
    return days < 0 ? 0 : days;
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < requests.length; i++)
          _PendingRatingRow(
            request: requests[i],
            divider: i < requests.length - 1,
          ),
        if (requests.isNotEmpty) ...[
          const SizedBox(height: DonySpacing.md),
          Text(
            l.ratingPendingSheetDaysLeft(_daysLeft),
            textAlign: TextAlign.center,
            style: text.bodyMedium?.copyWith(
              fontSize: 13,
              color: cs.onSurfaceVariant,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ],
    );
  }
}

class _PendingRatingRow extends StatelessWidget {
  const _PendingRatingRow({required this.request, required this.divider});

  final RatingRequest request;
  final bool divider;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final day = DateFormat.MMMd(l.localeName);
    final weight = NumberFormat.decimalPattern(l.localeName)
      ..maximumFractionDigits = 1;
    final focus = request.bidIds.isEmpty ? null : request.bidIds.first;
    return InkWell(
      onTap: () => Navigator.of(context).pop(_Choice(focus)),
      child: Container(
        constraints: const BoxConstraints(minHeight: kDonyMinTapTarget),
        padding: const EdgeInsets.symmetric(vertical: DonySpacing.md),
        decoration: divider
            ? BoxDecoration(
                border: Border(bottom: BorderSide(color: cs.outlineVariant)),
              )
            : null,
        child: Row(
          children: [
            DonyAvatar(
              name: request.otherPartyName,
              imageUrl: request.otherPartyAvatarUrl,
            ),
            const SizedBox(width: DonySpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    request.otherPartyName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.titleMedium?.copyWith(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: cs.onSurface,
                    ),
                  ),
                  const SizedBox(height: DonySpacing.xxs),
                  Text(
                    l.ratingQueueParcelLine(
                      request.parcelCount,
                      weight.format(request.totalWeightKg),
                      day.format(request.lastDeliveredAt.toLocal()),
                    ),
                    style: text.bodyMedium?.copyWith(
                      fontSize: 13,
                      color: cs.onSurfaceVariant,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: DonySpacing.sm),
            DonyIcon('chevron-right', size: 20, color: cs.onSurfaceVariant),
          ],
        ),
      ),
    );
  }
}
