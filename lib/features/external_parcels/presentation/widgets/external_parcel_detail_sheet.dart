import 'package:cached_network_image/cached_network_image.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/services/external_url_launcher.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/external_parcels/bloc/my_external_parcels_cubit.dart';
import 'package:dony/features/external_parcels/data/models/my_external_parcel.dart';
import 'package:dony/features/external_parcels/presentation/widgets/external_shipment_card.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Libellé d'une étape de la frise : celui de l'app pour les types connus,
/// dans la langue de l'écran, sinon [ExternalParcelStep.label] tel que le
/// serveur l'a rédigé.
String externalShipmentStepText(AppLocalizations l, ExternalParcelStep step) =>
    switch (step.type) {
      'CREATED' => l.externalParcelStepAtDeparture,
      'HANDED_TO_TRAVELER' => l.externalParcelStepWithTraveler,
      'ARRIVED' => l.externalParcelStepArrived,
      'DELIVERED' => l.externalParcelStepDelivered,
      'RETURNED' => l.externalParcelStepReturned,
      'CANCELLED' => l.externalParcelStepCancelled,
      _ => step.label,
    };

/// Feuille de détail d'un colis hors Yadony, ouverte depuis sa carte dans
/// Mes colis : photo, nature et poids, trajet, parties, étapes datées (heure
/// locale) et, dans le pied collant, « Ouvrir le suivi » (la page de suivi
/// s'ouvre dans le navigateur). Pas une route : une feuille du bas.
///
/// [cubit] ne sert qu'à la mesure ; [launcher] est injecté en test, sinon
/// celui de GetIt. Rend quand la feuille est refermée.
Future<void> openExternalParcelDetail(
  BuildContext context,
  MyExternalParcel parcel, {
  required MyExternalParcelsCubit cubit,
  ExternalUrlLauncher? launcher,
}) {
  final urlLauncher = launcher ?? getIt<ExternalUrlLauncher>();
  cubit.trackDetailOpened(parcel);
  final trackingUrl = parcel.trackingUrl == null
      ? null
      : Uri.tryParse(parcel.trackingUrl!);
  return DonyBottomSheet.show<void>(
    context,
    title: context.l10n.externalShipmentDetailTitle,
    analyticsName: 'external-parcel/detail',
    child: _DetailContent(parcel: parcel),
    stickyBottom: trackingUrl == null
        ? null
        : _OpenTrackingButton(
            parcel: parcel,
            url: trackingUrl,
            cubit: cubit,
            launcher: urlLauncher,
          ),
  );
}

class _OpenTrackingButton extends StatelessWidget {
  const _OpenTrackingButton({
    required this.parcel,
    required this.url,
    required this.cubit,
    required this.launcher,
  });

  final MyExternalParcel parcel;
  final Uri url;
  final MyExternalParcelsCubit cubit;
  final ExternalUrlLauncher launcher;

  Future<void> _open(BuildContext context) async {
    final failed = context.l10n.externalShipmentTrackingOpenFailed;
    final opened = await launcher.open(url);
    cubit.trackTrackingOpened(parcel, opened: opened);
    if (opened || !context.mounted) return;
    DonySnackbar.show(context, message: failed, type: DonySnackbarType.error);
  }

  @override
  Widget build(BuildContext context) => DonyButton(
    key: const Key('external-shipment-open-tracking'),
    label: context.l10n.externalShipmentOpenTracking,
    iconAsset: 'external-link',
    onPressed: () => _open(context),
  );
}

class _DetailContent extends StatelessWidget {
  const _DetailContent({required this.parcel});

  final MyExternalParcel parcel;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final counterpart = externalShipmentCounterpartLine(l, parcel);
    final traveler = parcel.travelerFirstName?.trim();
    final departure = parcel.departureAt?.toLocal();
    final detail = tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (parcel.photoUrl != null) ...[
          _Photo(url: parcel.photoUrl!),
          const SizedBox(height: DonySpacing.base),
        ],
        Text(
          externalShipmentTitle(l, parcel),
          style: tt.titleMedium?.copyWith(
            color: cs.onSurface,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: DonySpacing.xs),
        Text(
          l.externalShipmentRoute(parcel.departureCity, parcel.arrivalCity),
          style: tt.bodyLarge?.copyWith(
            color: cs.onSurface,
            fontWeight: FontWeight.w600,
          ),
        ),
        if (departure != null) ...[
          const SizedBox(height: DonySpacing.xxs),
          Text(
            DateFormat.yMMMEd(l.localeName).format(departure),
            style: detail,
          ),
        ],
        const SizedBox(height: DonySpacing.xxs),
        Text(l.externalParcelNumber(parcel.trackingNumber), style: detail),
        if (counterpart != null) ...[
          const SizedBox(height: DonySpacing.xxs),
          Text(counterpart, style: detail),
        ],
        if (traveler != null && traveler.isNotEmpty) ...[
          const SizedBox(height: DonySpacing.xxs),
          Text(l.externalShipmentCarriedBy(traveler), style: detail),
        ],
        const SizedBox(height: DonySpacing.lg),
        Text(
          l.externalShipmentStepsTitle,
          style: tt.titleSmall?.copyWith(
            color: cs.onSurface,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: DonySpacing.sm),
        if (parcel.steps.isEmpty)
          Text(l.externalShipmentNoSteps, style: detail)
        else
          for (var i = 0; i < parcel.steps.length; i++)
            _StepRow(
              step: parcel.steps[i],
              isLast: i == parcel.steps.length - 1,
            ),
      ],
    );
  }
}

class _Photo extends StatelessWidget {
  const _Photo({required this.url});

  final String url;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final placeholder = ColoredBox(
      color: cs.surfaceContainerHighest,
      child: Center(child: DonyIcon('inbox', size: 28, color: cs.outline)),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(DonyRadius.card),
      child: SizedBox(
        height: 180,
        child: CachedNetworkImage(
          imageUrl: url,
          cacheKey: DonyImage.stableCacheKey(url),
          fit: BoxFit.cover,
          placeholder: (_, _) => ColoredBox(color: cs.surfaceContainerHighest),
          errorWidget: (_, _, _) => placeholder,
        ),
      ),
    );
  }
}

/// Une étape de la frise : point relié au suivant, libellé et heure locale.
class _StepRow extends StatelessWidget {
  const _StepRow({required this.step, required this.isLast});

  final ExternalParcelStep step;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final when = DateFormat.yMMMd(
      l.localeName,
    ).add_Hm().format(step.occurredAt.toLocal());
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 20,
            child: Column(
              children: [
                const SizedBox(height: 5),
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: cs.primary,
                    shape: BoxShape.circle,
                  ),
                ),
                if (!isLast)
                  Expanded(child: Container(width: 2, color: cs.outline)),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : DonySpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    externalShipmentStepText(l, step),
                    style: tt.bodyMedium?.copyWith(
                      color: cs.onSurface,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    when,
                    style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
