import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_bloc.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_state.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_screen.dart';
import 'package:dony/features/handover_confirmation/data/models/pending_confirmation.dart';
import 'package:dony/features/handover_confirmation/presentation/pending_confirmation_host.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/gate_harness.dart';
import '../helpers/pending_fakes.dart' show fakeExternalPending;

void main() {
  test('chaque_kind_a_son_ecran', () {
    for (final kind in PendingConfirmationKind.values) {
      expect(kSupportedPendingKinds, contains(kind), reason: kind.wire);
      final item = kind == PendingConfirmationKind.askExternalDelivery
          ? fakeExternalPending()
          : fakePending(kind: kind);
      final screen = kind == PendingConfirmationKind.confirmHandover
          ? HandoverGroupScreen('a1', [item])
          : SinglePendingScreen(item);
      final widget = pendingScreenFor(
        PendingConfirmationState(
          availability: PendingAvailability.available,
          items: [item],
          screen: screen,
        ),
      );
      expect(widget, isNot(isA<SizedBox>()), reason: kind.wire);
    }
  });

  test('chaque étape a son écran', () {
    final group = HandoverGroupScreen('a1', [
      fakePending(),
      fakePending(id: 'd2'),
    ]);
    for (final step in <PendingStep>[
      const PendingConfirmOne('d1'),
      const PendingDenyOne('d2'),
      const PendingCertifyAll(),
      PendingPhotos([PhotoTarget.of(fakePending())]),
    ]) {
      final widget = pendingScreenFor(
        PendingConfirmationState(
          availability: PendingAvailability.available,
          items: group.items,
          screen: group,
          step: step,
        ),
      );
      expect(widget, isNot(isA<SizedBox>()), reason: '$step');
    }
  });

  test('étape dont la ligne a disparu : écran principal', () {
    final group = HandoverGroupScreen('a1', [fakePending()]);
    final widget = pendingScreenFor(
      PendingConfirmationState(
        availability: PendingAvailability.available,
        items: group.items,
        screen: group,
        step: const PendingDenyOne('absent'),
      ),
    );
    expect(widget, isNot(isA<SizedBox>()));
  });

  // Allumage reporté : l'interrupteur reste éteint tant que le propriétaire ne
  // l'a pas décidé (back #809 à fusionner et déployer d'abord).
  test('interrupteur_eteint_par_defaut', () {
    expect(kHandoverConfirmationsLive, isFalse);
  });
}
