import 'package:dony/core/config/shopping_flag.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/handover_confirmation/presentation/declaration_labels.dart'
    show firstNameOf;
import 'package:dony/features/shopping/domain/shopping_trip_choice.dart';
import 'package:dony/features/shopping/presentation/shopping_parcel_labels.dart'
    show shoppingEstimatedDayLabel;
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// « Avec Moussa, à commander avant le 27 déc. », sous les étapes du site d'un
/// marchand : le voyageur choisi sur l'accueil Shopping
/// ([ShoppingTripChoiceStore]) et le dernier jour de cette boutique. Boutique
/// trop lente, ou dernier jour passé depuis : la ligne le dit en orange, et
/// « Réserver » montrera les autres voyageurs. Rien sans voyageur choisi, ni
/// quand le Shopping n'est pas visible pour ce compte.
class ShoppingTravelerStrip extends StatelessWidget {
  const ShoppingTravelerStrip({
    super.key,
    required this.merchantCode,
    required this.merchantName,
    this.clock,
  });

  /// Boutique de la vitrine, nuls pour un autre site.
  final String? merchantCode;
  final String? merchantName;

  /// Heure courante (tests).
  final DateTime Function()? clock;

  static final Listenable _changes = Listenable.merge([
    ShoppingTripChoiceStore.listenable,
    shoppingVisibilityListenable,
  ]);

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _changes,
    builder: (context, _) {
      final choice = ShoppingTripChoiceStore.value;
      if (choice == null || !shoppingVisible()) return const SizedBox.shrink();
      final l = context.l10n;
      final cs = Theme.of(context).colorScheme;
      final first = firstNameOf(choice.travelerName);
      final traveler = first.isEmpty ? l.shoppingTravelerFallbackMid : first;
      final timing = choice.timingOf(
        merchantCode,
        today: (clock ?? DateTime.now)().toUtc(),
      );
      final late = timing is ShoppingShopLate;
      return DonyReplayMask(
        child: ColoredBox(
          key: const Key('shopping-traveler-strip'),
          color: late ? cs.warningLight : cs.infoLight,
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: DonyLayout.hPadding(context),
              vertical: DonySpacing.sm,
            ),
            child: Row(
              children: [
                ExcludeSemantics(
                  child: DonyIcon(
                    late ? 'clock' : 'plane',
                    size: 16,
                    color: late ? cs.warning : cs.primary,
                  ),
                ),
                const SizedBox(width: DonySpacing.sm),
                Expanded(
                  child: Text(
                    switch (timing) {
                      ShoppingShopOnTime(:final day) =>
                        l.shoppingWithTravelerBefore(
                          traveler,
                          shoppingEstimatedDayLabel(l, day),
                        ),
                      ShoppingShopLate() => l.shoppingShopLateFor(
                        merchantName ?? l.shoppingThisSite,
                        traveler,
                      ),
                      null => l.shoppingWithTraveler(traveler),
                    },
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: cs.onSurface,
                      fontWeight: FontWeight.w600,
                      height: 1.3,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}
