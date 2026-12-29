import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/package_request/data/models/trip_city_gap.dart';
import 'package:dony/features/package_request/presentation/package_request_labels.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// Encart « ce trajet arrive à Dakar, pas à Thiès » : montré dans la
/// discussion, avant d'accepter et avant de payer, pour que personne ne
/// découvre la ville de remise ou de livraison après coup.
class TripGapNotice extends StatelessWidget {
  const TripGapNotice({required this.gap, required this.isTraveler, super.key});

  final TripCityGap gap;
  final bool isTraveler;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(DonySpacing.md),
      decoration: BoxDecoration(
        color: cs.warningLight,
        borderRadius: BorderRadius.circular(DonyRadius.md),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DonyIcon('map-pin', color: cs.warning, size: 20),
          const SizedBox(width: DonySpacing.sm),
          Expanded(
            child: Text(
              gap.noticeLabel(context.l10n, isTraveler: isTraveler),
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: cs.onSurface,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
