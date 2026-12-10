import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/payments/cash/data/models/commission_method.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

class CommissionCardExpirationBanner extends StatelessWidget {
  final ExpirationStatus status;
  final String formattedExpiry;

  const CommissionCardExpirationBanner({
    super.key,
    required this.status,
    required this.formattedExpiry,
  });

  @override
  Widget build(BuildContext context) {
    if (status == ExpirationStatus.valid) return const SizedBox.shrink();
    final isExpired = status == ExpirationStatus.expired;
    final cs = Theme.of(context).colorScheme;
    // Le texte suit le thème (clair en sombre) : en sombre, le fond pastel
    // passe au conteneur d'état sombre, sinon texte clair sur fond clair.
    final isLight = cs.brightness == Brightness.light;
    final background = isExpired
        ? (isLight ? Colors.red.shade50 : cs.errorLight)
        : (isLight ? Colors.amber.shade50 : cs.warningLight);
    return Container(
      padding: const EdgeInsets.all(12),
      margin: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: background,
        border: Border.all(color: isExpired ? Colors.red : Colors.amber),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          DonyIcon(
            isExpired ? 'circle-alert' : 'triangle-alert',
            color: isExpired ? Colors.red : Colors.amber.shade700,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              isExpired
                  ? context.l10n.commissionCardExpiredMessage
                  : context.l10n.commissionCardExpiringMessage(formattedExpiry),
              style: const TextStyle(
                fontFamily: DonyTypography.fontBody,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
