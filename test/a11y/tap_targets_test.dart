import 'package:dony/core/design/design_system.dart';
import 'package:dony/features/favorites/presentation/widgets/favorite_heart_button.dart';
import 'package:dony/features/profile/presentation/widgets/pending_deletion_banner.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Mesure la zone réellement tappable et non le visuel : c'est la zone qui
/// reçoit le doigt, et c'est elle seule qui doit atteindre le minimum. Un
/// composant peut rester fin à l'écran tout en étant facile à viser.
Future<void> expectTapTarget(
  WidgetTester tester,
  String label,
  Widget child, {
  required Finder tappable,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      home: Scaffold(
        body: Align(alignment: Alignment.topLeft, child: child),
      ),
    ),
  );
  final size = tester.getSize(tappable.first);
  expect(
    size.height,
    greaterThanOrEqualTo(kDonyMinTapTarget),
    reason: '$label : hauteur ${size.height}, minimum $kDonyMinTapTarget',
  );
  expect(
    size.width,
    greaterThanOrEqualTo(kDonyMinTapTarget),
    reason: '$label : largeur ${size.width}, minimum $kDonyMinTapTarget',
  );
}

void main() {
  testWidgets('DonyChip est visable au pouce', (tester) async {
    await expectTapTarget(
      tester,
      'DonyChip',
      DonyChip(label: 'Paris', selected: false, onTap: () {}),
      tappable: find.byType(GestureDetector),
    );
  });

  testWidgets('la pastille du DonyChip garde sa taille visuelle', (
    tester,
  ) async {
    // Nouveau style (lot 3a) : la pastille dessinée fait 44, la taille de la
    // zone tappable. Si elle grossissait au-delà, tous les filtres de
    // recherche grandiraient avec elle.
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: DonyChip(label: 'Paris', selected: false, onTap: () {}),
          ),
        ),
      ),
    );
    final pastille = tester.getSize(find.byType(AnimatedContainer).first);
    expect(
      pastille.height,
      44,
      reason: 'la pastille fait 44, pas plus que sa zone tappable',
    );
    expect(
      tester.getSize(find.byType(GestureDetector).first).height,
      kDonyMinTapTarget,
    );
  });

  testWidgets('DonyChip reste cliquable dans sa marge transparente', (
    tester,
  ) async {
    // `HitTestBehavior.opaque` est le cœur de la correction : sans lui, la
    // marge ajoutée serait visuellement là mais ne recevrait aucun tap.
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: DonyChip(
              label: 'Paris',
              selected: false,
              onTap: () => taps++,
            ),
          ),
        ),
      ),
    );
    final zone = tester.getRect(find.byType(GestureDetector).first);
    // Un point dans la marge haute, au-dessus de la pastille dessinée.
    await tester.tapAt(Offset(zone.center.dx, zone.top + 2));
    await tester.pump();
    expect(taps, 1);
  });

  testWidgets('FavoriteHeartButton est visable au pouce', (tester) async {
    await expectTapTarget(
      tester,
      'FavoriteHeartButton',
      FavoriteHeartButton(isFavorite: false, onToggle: () {}),
      tappable: find.byType(IconButton),
    );
  });

  testWidgets('une option de DonyRadioGroup est visable au pouce', (
    tester,
  ) async {
    await expectTapTarget(
      tester,
      'DonyRadioGroup',
      SizedBox(
        width: 360,
        child: DonyRadioGroup<int>(
          value: 1,
          onChanged: (_) {},
          options: const [
            DonyRadioOption(value: 1, label: 'Un'),
            DonyRadioOption(value: 2, label: 'Deux'),
          ],
        ),
      ),
      tappable: find.byType(InkWell),
    );
  });

  testWidgets('une ligne de DonyListTile est visable au pouce', (tester) async {
    await expectTapTarget(
      tester,
      'DonyListTile',
      SizedBox(
        width: 360,
        child: DonyListTile(label: 'Réglages', onTap: () {}),
      ),
      tappable: find.byType(InkWell),
    );
  });

  testWidgets('une ligne de DonyCheckbox est visable au pouce', (tester) async {
    // Sans sous-titre la ligne ne faisait que 40 px (8 + case de 24 + 8).
    await expectTapTarget(
      tester,
      'DonyCheckbox',
      // Dans un `Column` : la hauteur est libre comme dans une vraie liste,
      // sinon la colonne interne s'étire à tout l'écran et masque la mesure.
      Column(
        children: [
          SizedBox(
            width: 360,
            child: DonyCheckbox(label: 'Oui', value: false, onChanged: (_) {}),
          ),
        ],
      ),
      tappable: find.byType(InkWell),
    );
  });

  testWidgets('« Annuler la suppression » est visable au pouce', (
    tester,
  ) async {
    // Seul moyen de réactiver un compte en cours de suppression : la zone
    // tappable faisait la hauteur du texte, une quinzaine de pixels.
    await expectTapTarget(
      tester,
      'PendingDeletionBanner',
      SizedBox(
        width: 360,
        child: PendingDeletionBanner(
          deletionRequestedAt: DateTime(2026, 10),
          onReactivate: () {},
        ),
      ),
      tappable: find.byType(TextButton),
    );
  });

  testWidgets('DonyBackCircle est visable au pouce', (tester) async {
    await expectTapTarget(
      tester,
      'DonyBackCircle',
      DonyBackCircle(onTap: () {}),
      tappable: find.byType(InkWell),
    );
  });
}
