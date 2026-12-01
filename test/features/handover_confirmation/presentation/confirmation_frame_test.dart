import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/features/handover_confirmation/presentation/widgets/confirmation_exits.dart';
import 'package:dony/features/handover_confirmation/presentation/widgets/confirmation_frame.dart';
import 'package:dony/features/handover_confirmation/presentation/widgets/counterpart_line.dart';
import 'package:dony/features/handover_confirmation/presentation/widgets/parcel_line.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/gate_harness.dart';

Widget _frame(
  ConfirmationFrameStyle style, {
  AppException? error,
  bool listChanged = false,
  Widget? exits,
}) => ConfirmationFrame(
  style: style,
  badge: 'Réponse attendue',
  error: error,
  listChanged: listChanged,
  exits: exits,
  actions: DonyButton(label: 'Confirmer', onPressed: () {}),
  children: [
    for (var i = 0; i < 30; i++) Text('ligne $i'),
    const ParcelLine(
      tripLabel: 'Paris → Dakar',
      summary: 'Vêtements · 5 kg',
      trackingNumber: 'YD-1',
    ),
    const CounterpartLine(name: 'Moussa D.', subtitle: 'Expéditeur'),
  ],
);

void main() {
  setUpAll(loadAppFonts);

  for (final style in ConfirmationFrameStyle.values) {
    testWidgets('sheet_et_page_gardent_les_boutons_hors_du_defilement '
        '(${style.name})', (tester) async {
      await pumpPendingScreen(tester, _frame(style), bloc: mockPendingBloc());
      final scroll = find.byKey(const ValueKey('confirmation-frame-content'));
      expect(
        find.descendant(of: scroll, matching: find.byType(DonyButton)),
        findsNothing,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('confirmation-frame-sticky')),
          matching: find.byType(DonyButton),
        ),
        findsOneWidget,
      );
      // Le bouton reste visible sans défiler.
      final button = tester.getRect(find.byType(DonyButton));
      expect(button.bottom, lessThanOrEqualTo(780));
      expect(find.byType(PopScope), findsOneWidget);
      expectLabelsFit(tester);
    });
  }

  testWidgets('erreur_affiche_le_message_du_catalogue', (tester) async {
    await pumpPendingScreen(
      tester,
      _frame(ConfirmationFrameStyle.sheet, error: const OfflineException()),
      bloc: mockPendingBloc(),
    );
    expect(find.byType(DonyStatusBanner), findsOneWidget);
    final l = lookupAppLocalizations(AppL10n.fr);
    expect(find.text(l.errorOfflineMessage), findsOneWidget);
  });

  testWidgets('liste_changee_affiche_le_bandeau', (tester) async {
    await pumpPendingScreen(
      tester,
      _frame(ConfirmationFrameStyle.page, listChanged: true),
      bloc: mockPendingBloc(),
    );
    final l = lookupAppLocalizations(AppL10n.fr);
    expect(find.text(l.pendingListUpdated), findsOneWidget);
  });

  for (final locale in [AppL10n.fr, AppL10n.en]) {
    testWidgets('sorties_sur_une_ligne_fr_en_360 (${locale.languageCode})', (
      tester,
    ) async {
      var wrote = 0;
      var support = 0;
      await pumpPendingScreen(
        tester,
        _frame(
          ConfirmationFrameStyle.sheet,
          exits: ConfirmationExits(
            firstName: 'MAXIMILIENNE DIALLO',
            onWrite: () => wrote++,
            onSupport: () => support++,
          ),
        ),
        bloc: mockPendingBloc(),
        locale: locale,
      );
      expectLabelsFit(tester);
      final l = lookupAppLocalizations(locale);
      expect(find.text(l.pendingExitWrite('MAXIMILIEN…')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('pending-exit-write')));
      await tester.tap(find.byKey(const ValueKey('pending-exit-support')));
      expect((wrote, support), (1, 1));
    });
  }

  testWidgets('sorties : repli sans prénom et vers Messages', (tester) async {
    await pumpPendingScreen(
      tester,
      Material(
        child: ConfirmationExits(onWrite: () {}, onSupport: () {}),
      ),
      bloc: mockPendingBloc(),
    );
    final l = lookupAppLocalizations(AppL10n.fr);
    expect(find.text(l.pendingExitWriteFallback), findsOneWidget);
    await pumpPendingScreen(
      tester,
      Material(
        child: ConfirmationExits(
          firstName: 'Awa',
          toMessages: true,
          onWrite: () {},
          onSupport: () {},
        ),
      ),
      bloc: mockPendingBloc(),
    );
    expect(find.text(l.pendingExitMessages), findsOneWidget);
  });
}
