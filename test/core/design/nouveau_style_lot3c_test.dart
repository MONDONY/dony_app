import 'dart:io';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/features/profile/presentation/widgets/profile_sections.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Nouveau style, lot 3c : profil, profil public et billet du trajet adouci.
void main() {
  final light = AppTheme.light();

  Widget app(Widget child) => MaterialApp(
    theme: light,
    home: Scaffold(body: Center(child: child)),
  );

  /// Arrondi du fond de l'icône : la moitié du côté quand il est rond.
  Future<void> expectRoundIcon(WidgetTester tester) async {
    final box = tester.widget<Container>(
      find
          .descendant(
            of: find.byType(DonyIconContainer),
            matching: find.byType(Container),
          )
          .first,
    );
    final side = tester.getSize(find.byType(DonyIconContainer)).width;
    final decoration = box.decoration! as BoxDecoration;
    expect(decoration.borderRadius, BorderRadius.circular(side / 2));
  }

  testWidgets('DonyListTile : icône ronde', (tester) async {
    await tester.pumpWidget(
      app(DonyListTile(label: 'Préférences', iconAsset: 'star', onTap: () {})),
    );
    await expectRoundIcon(tester);
  });

  testWidgets('DonyActionTile : icône ronde', (tester) async {
    await tester.pumpWidget(
      app(
        SizedBox(
          width: 180,
          child: DonyActionTile(
            iconName: 'star',
            label: 'Affiche',
            color: light.colorScheme.primary,
            onTap: () {},
          ),
        ),
      ),
    );
    await expectRoundIcon(tester);
  });

  testWidgets('titre de section du profil : plus grand, sans interlettrage', (
    tester,
  ) async {
    await tester.pumpWidget(
      app(ProfileSectionLabel(label: 'Argent', cs: light.colorScheme)),
    );
    final style = tester.widget<Text>(find.text('Argent')).style!;
    expect(style.fontWeight, FontWeight.w800);
    expect(style.color, light.colorScheme.onSurface);
    expect(style.fontSize, light.textTheme.titleMedium!.fontSize);
  });

  // Décision du propriétaire (11/12/2026) : le billet reste, adouci comme les
  // autres cartes. Les cartes de la liste des trajets ne changent pas.
  test('billet du trajet : arrondi et ombre des cartes', () {
    final source = File(
      'lib/features/matching/presentation/widgets/billet/trip_billet_card.dart',
    ).readAsStringSync();
    expect(source, contains('DonyRadius.card'));
    expect(source, isNot(contains('DonyRadius.tripCard')));
    expect(source, contains('DonyShadow.sm'));
    expect(source, isNot(contains('DonyShadow.md')));
  });
}
