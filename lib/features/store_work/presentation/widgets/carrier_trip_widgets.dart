import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/store_work/data/models/carrier_trip_model.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// « Jeudi 4 décembre » / « Thursday, December 4 ».
String carrierTripDate(BuildContext context, DateTime date) {
  final text = DateFormat.MMMMEEEEd(
    Localizations.localeOf(context).toLanguageTag(),
  ).format(date);
  return text.isEmpty ? text : text[0].toUpperCase() + text.substring(1);
}

/// Poids lisible : « 6 », « 18,5 » (virgule en français).
String carrierWeight(BuildContext context, double kg) =>
    NumberFormat.decimalPattern(
      Localizations.localeOf(context).toLanguageTag(),
    ).format(kg);

/// En-tête d'un trajet : « Paris vers Abidjan » et le jour du départ.
class CarrierTripHeading extends StatelessWidget {
  const CarrierTripHeading({super.key, required this.trip, this.subtitle});

  final CarrierTripModel trip;

  /// Remplace la ligne du jour (ex. « Jeudi 4 décembre · Pour ETS KONE »).
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final date = trip.departureDate;
    final line =
        subtitle ?? (date == null ? '' : carrierTripDate(context, date));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l.carrierTripRoute(trip.departureCity, trip.arrivalCity),
          style: tt.titleLarge?.copyWith(fontWeight: FontWeight.w700),
        ),
        if (line.isNotEmpty) ...[
          const SizedBox(height: DonySpacing.xxs),
          Text(
            line,
            style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
          ),
        ],
      ],
    );
  }
}

/// Pastille d'information (« 5 colis », « 52 kg »).
class CarrierChip extends StatelessWidget {
  const CarrierChip({
    super.key,
    required this.label,
    this.background,
    this.color,
  });

  final String label;
  final Color? background;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: DonySpacing.md,
        vertical: DonySpacing.xxs,
      ),
      decoration: BoxDecoration(
        color: background ?? cs.primaryContainer,
        borderRadius: BorderRadius.circular(DonyRadius.full),
      ),
      child: Text(
        label,
        maxLines: 1,
        softWrap: false,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
          color: color ?? cs.primary,
          fontWeight: FontWeight.w700,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}

/// Encadré bleu « Vous ne scannez rien. Le magasin s'en occupe. ».
class CarrierNoScanNote extends StatelessWidget {
  const CarrierNoScanNote({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: DonySpacing.base,
        vertical: DonySpacing.md,
      ),
      decoration: BoxDecoration(
        color: cs.primaryContainer,
        borderRadius: BorderRadius.circular(DonyRadius.lg),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DonyIcon('info', size: 18, color: cs.primary),
          const SizedBox(width: DonySpacing.md),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: cs.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
