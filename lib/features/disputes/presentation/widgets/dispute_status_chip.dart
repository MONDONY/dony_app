import 'package:dony/core/design/design_system.dart';
// DonyStatusColors extension
import 'package:dony/features/disputes/presentation/utils/dispute_labels.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

class DisputeStatusChip extends StatelessWidget {
  const DisputeStatusChip({super.key, required this.status});
  final String status;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final resolved = status == 'RESOLVED';
    final fg = resolved ? cs.success : cs.warning;
    final bg = resolved ? cs.successLight : cs.warningLight;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(DonyRadius.xl),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: fg, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            disputeStatusLabel(context.l10n, status),
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}
