import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/storage/hive_service.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/kyc/presentation/kyc_return_route.dart';
import 'package:dony/features/tracking/data/blocked_queue_notices.dart';
import 'package:dony/features/tracking/data/models/offline_queue_entry.dart';
import 'package:dony/features/tracking/data/offline_sync_service.dart';
import 'package:dony/features/tracking/presentation/tracking_labels.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hive_flutter/hive_flutter.dart';

class OfflineScanQueueScreen extends StatelessWidget {
  const OfflineScanQueueScreen({super.key});

  static String _relativeTime(AppLocalizations l, String isoTimestamp) {
    final ts = DateTime.tryParse(isoTimestamp);
    if (ts == null) {
      return '';
    }
    final diff = DateTime.now().toUtc().difference(ts);
    return scanRelativeTime(l, diff);
  }

  /// Nom de l'étape (même vocabulaire que le reste du suivi) et phrase de la
  /// ligne. La file contient DEPART, TRANSIT, STORE_ARRIVAL (les étapes du
  /// back, `TrackingEventType`) et les lots du trajet : l'arrivée (ARRIVEE)
  /// passe par la confirmation de livraison, en ligne seulement.
  static (String, String) _eventTexts(
    AppLocalizations l,
    OfflineQueueEntry entry,
  ) => switch (entry.kind) {
    QueueEntryKind.handoverBatch => (
      l.scanOfflineBatchHandoverLabel,
      l.scanOfflineDescHandoverBatch,
    ),
    QueueEntryKind.arrivedBatch => (
      l.scanOfflineBatchArrivedLabel,
      l.scanOfflineDescArrivedBatch,
    ),
    _ => switch (entry.eventType) {
      'DEPART' => (trackingStepLabel(l, 'DEPART'), l.scanOfflineDescPickup),
      'TRANSIT' => (trackingStepLabel(l, 'TRANSIT'), l.scanOfflineDescTransit),
      'STORE_ARRIVAL' => (
        trackingStepLabel(l, 'STORE_ARRIVAL'),
        l.scanOfflineDescStoreArrival,
      ),
      _ => (l.scanOfflineEventDefaultLabel, l.scanOfflineDescDefault),
    },
  };

  /// Message d'un geste refusé pour de bon au rejeu : dit quoi comprendre,
  /// jamais un code technique.
  static String _blockedText(AppLocalizations l, BlockedQueueEntry entry) =>
      switch (entry.reason) {
        BlockedReason.wrongStore => l.scanOfflineBlockedWrongStore,
        BlockedReason.kycRequired => l.scanOfflineBlockedKyc,
        BlockedReason.gone => l.scanOfflineBlockedGone,
      };

  /// Code court d'une ligne : colis pour une étape, trajet pour un lot.
  static String _shortCode(AppLocalizations l, OfflineQueueEntry entry) {
    final batch = entry.kind?.isBatch == true;
    final code = _codeOf(batch ? entry.announcementId : entry.bidId);
    return batch ? l.scanOfflineTripCode(code) : l.scanOfflineParcelCode(code);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final l = context.l10n;
    final queue = getIt<HiveService>().offlineQueue;

    // Gestes refusés au rejeu, rangés dans `user_prefs` : absents tant que
    // la boîte n'est pas ouverte.
    final notices = Hive.isBoxOpen(HiveService.userPrefsBox)
        ? BlockedQueueNotices(getIt<HiveService>().userPrefs)
        : null;

    // Rebâti à chaque envoi : une étape partie disparaît de la liste.
    return ValueListenableBuilder(
      valueListenable: queue.listenable(),
      builder: (context, _, _) {
        final entries = queue.values.map(OfflineQueueEntry.fromRaw).toList();
        if (notices == null) {
          return _buildScaffold(context, cs, tt, l, entries, null, const []);
        }
        return ListenableBuilder(
          listenable: notices.changes,
          builder: (context, _) => _buildScaffold(
            context,
            cs,
            tt,
            l,
            entries,
            notices,
            notices.list(),
          ),
        );
      },
    );
  }

  Widget _buildScaffold(
    BuildContext context,
    ColorScheme cs,
    TextTheme tt,
    AppLocalizations l,
    List<OfflineQueueEntry> entries,
    BlockedQueueNotices? notices,
    List<BlockedQueueEntry> blocked,
  ) {
    final count = entries.length;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: DonyAppBar(
        title: l.scanOfflineQueueTitle,
        // La pastille « Hors-ligne » était dans les actions : avec le retour
        // et le scarabée, elle réduisait le titre à « Lectures ho… » à 360 dp
        // (Sentry FLUTTER-KN, Redmi). Elle vit maintenant en tête du contenu.
      ),
      body: Builder(
        builder: (context) {
          final h = DonyLayout.hPadding(context);
          return SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              h,
              DonySpacing.xl,
              h,
              DonySpacing.huge,
            ),
            child: DonyLayout.constrained(
              context,
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _OfflineBadge(),
                  const SizedBox(height: DonySpacing.md),
                  _AlertBanner(count: count),
                  const SizedBox(height: DonySpacing.xl),

                  if (blocked.isNotEmpty && notices != null) ...[
                    Text(
                      l.scanOfflineBlockedTitle,
                      style: tt.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: DonySpacing.sm),
                    for (final (index, entry) in blocked.indexed)
                      Padding(
                        padding: const EdgeInsets.only(bottom: DonySpacing.sm),
                        child: _BlockedCard(
                          index: index,
                          code: entry.kind.isBatch
                              ? l.scanOfflineTripCode(
                                  _codeOf(entry.announcementId),
                                )
                              : l.scanOfflineParcelCode(_codeOf(entry.bidId)),
                          message: _blockedText(l, entry),
                          onVerifyIdentity:
                              entry.reason == BlockedReason.kycRequired
                              ? () => context.push('$kKycVerifyRoute?back=1')
                              : null,
                          onDismiss: () => unawaited(notices.dismiss(entry)),
                        ),
                      ),
                    const SizedBox(height: DonySpacing.xl),
                  ],

                  Text(
                    l.scanOfflineQueueSectionTitle(count),
                    style: tt.labelMedium?.copyWith(
                      color: cs.onSurfaceVariant,
                      letterSpacing: 0.8,
                    ),
                  ),
                  const SizedBox(height: DonySpacing.base),

                  if (entries.isEmpty)
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.all(DonySpacing.xxl),
                        child: Text(
                          l.scanOfflineQueueEmpty,
                          style: tt.bodyMedium?.copyWith(
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                      ),
                    )
                  else
                    ...entries.map(
                      (entry) => Padding(
                        padding: const EdgeInsets.only(bottom: DonySpacing.sm),
                        child: _QueueItemCard(entry: entry),
                      ),
                    ),

                  // L'envoi repart seul (retour du réseau, retour dans l'app,
                  // nouvel essai espacé) ; ce bouton évite d'attendre quand
                  // le réseau est visiblement revenu (FLUTTER-KZ).
                  if (entries.isNotEmpty) ...[
                    const SizedBox(height: DonySpacing.base),
                    DonyButton(
                      key: const Key('offline-queue-retry'),
                      label: l.scanOfflineQueueRetryNow,
                      variant: DonyButtonVariant.secondary,
                      onPressed: () =>
                          unawaited(getIt<OfflineSyncService>().syncAll()),
                    ),
                  ],
                  const SizedBox(height: DonySpacing.xxl),
                  Center(
                    child: Text(
                      l.scanOfflineFooterHint,
                      style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

// ── Alert banner ─────────────────────────────────────────────────────────────

class _AlertBanner extends StatelessWidget {
  const _AlertBanner({required this.count});
  final int count;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final l = context.l10n;
    return Container(
      padding: const EdgeInsets.all(DonySpacing.base),
      decoration: BoxDecoration(
        color: cs.secondaryContainer,
        borderRadius: BorderRadius.circular(DonyRadius.card),
        border: Border.all(color: cs.secondary),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DonyIcon('shield', color: cs.secondary, size: DonySpacing.iconSm),
          const SizedBox(width: DonySpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l.scanQueueSafeTitle,
                  style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: DonySpacing.xs),
                Text(
                  l.scanQueueSafe(count),
                  style: tt.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Queue item card ───────────────────────────────────────────────────────────

class _QueueItemCard extends StatelessWidget {
  const _QueueItemCard({required this.entry});

  final OfflineQueueEntry entry;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final l = context.l10n;
    final (label, description) = OfflineScanQueueScreen._eventTexts(l, entry);
    final relTime = OfflineScanQueueScreen._relativeTime(
      l,
      entry.offlineTimestamp ?? '',
    );

    return Container(
      padding: const EdgeInsets.all(DonySpacing.base),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(DonyRadius.card),
        border: donyCardBorder(context),
        boxShadow: DonyShadow.sm,
      ),
      child: Row(
        children: [
          DonyIcon(
            'qr-code',
            size: DonySpacing.iconSm,
            color: cs.onSurfaceVariant,
          ),
          const SizedBox(width: DonySpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Wrap : une étape longue (« Arrived at the store ») passe
                // sous le code à 360 dp au lieu de déborder.
                Wrap(
                  spacing: DonySpacing.xs,
                  runSpacing: DonySpacing.xxs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      OfflineScanQueueScreen._shortCode(l, entry),
                      style: tt.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    _EventChip(label: label),
                  ],
                ),
                const SizedBox(height: DonySpacing.xxs),
                Text(
                  '$description · $relTime',
                  style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                ),
              ],
            ),
          ),
          DonyIcon('clock', size: 16, color: cs.onSurfaceVariant),
        ],
      ),
    );
  }
}

// ── Blocked card ──────────────────────────────────────────────────────────────

/// Code court (`#AB12`) d'un identifiant de la trace d'un geste refusé.
String _codeOf(String? id) {
  final value = id ?? '';
  return '#${(value.length >= 4 ? value.substring(0, 4) : value).toUpperCase()}';
}

/// Geste retiré de la file parce que le back l'a refusé pour de bon : ce
/// qu'il faut comprendre, et « Compris » pour fermer le message.
class _BlockedCard extends StatelessWidget {
  const _BlockedCard({
    required this.index,
    required this.code,
    required this.message,
    required this.onDismiss,
    this.onVerifyIdentity,
  });

  final int index;
  final String code;
  final String message;
  final VoidCallback onDismiss;

  /// Identité du magasinier à vérifier : bouton principal vers la
  /// vérification, « Compris » dessous.
  final VoidCallback? onVerifyIdentity;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(DonySpacing.base),
      decoration: BoxDecoration(
        color: cs.errorContainer,
        borderRadius: BorderRadius.circular(DonyRadius.card),
        border: Border.all(color: cs.error),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DonyIcon(
                'circle-alert',
                size: DonySpacing.iconSm,
                color: cs.error,
              ),
              const SizedBox(width: DonySpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      message,
                      style: tt.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: cs.onErrorContainer,
                      ),
                    ),
                    const SizedBox(height: DonySpacing.xxs),
                    Text(
                      code,
                      style: tt.bodyMedium?.copyWith(
                        color: cs.onErrorContainer,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: DonySpacing.sm),
          if (onVerifyIdentity != null) ...[
            DonyButton(
              key: Key('offline-queue-blocked-kyc-$index'),
              label: context.l10n.kycRequiredVerifyAction,
              onPressed: onVerifyIdentity,
            ),
            const SizedBox(height: DonySpacing.sm),
          ],
          DonyButton(
            key: Key('offline-queue-blocked-dismiss-$index'),
            label: context.l10n.scanOfflineBlockedDismiss,
            variant: DonyButtonVariant.secondary,
            onPressed: onDismiss,
          ),
        ],
      ),
    );
  }
}

// ── Event chip ────────────────────────────────────────────────────────────────

class _EventChip extends StatelessWidget {
  const _EventChip({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: DonySpacing.xs,
        vertical: DonySpacing.xxs,
      ),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(DonyRadius.full),
      ),
      child: Text(
        label,
        style: tt.labelMedium?.copyWith(color: cs.onSurfaceVariant),
      ),
    );
  }
}

/// Pastille « Hors-ligne », en tête du contenu plutôt que dans l'AppBar.
class _OfflineBadge extends StatelessWidget {
  const _OfflineBadge();

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Container(
      key: const Key('offline-queue-badge'),
      padding: const EdgeInsets.symmetric(
        horizontal: DonySpacing.sm,
        vertical: DonySpacing.xs,
      ),
      decoration: BoxDecoration(
        color: cs.secondaryContainer,
        borderRadius: BorderRadius.circular(DonyRadius.full),
        border: Border.all(color: cs.secondary),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          DonyIcon('wifi-off', size: 12, color: cs.secondary),
          const SizedBox(width: DonySpacing.xs),
          Text(
            context.l10n.scanOfflineBadge,
            style: tt.labelMedium?.copyWith(color: cs.secondary),
          ),
        ],
      ),
    );
  }
}
