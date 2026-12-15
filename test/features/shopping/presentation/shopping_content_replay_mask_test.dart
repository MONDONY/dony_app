import 'package:dony/core/design/design_system.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/data/models/bid_negotiation.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/colis_destinataire_card.dart';
import 'package:dony/features/matching/presentation/widgets/bid_list/bid_card.dart';
import 'package:dony/features/matching/presentation/widgets/bid_negotiation_parcel_sheet.dart';
import 'package:dony/features/matching/presentation/widgets/trip_owner/trip_direct_request_card.dart';
import 'package:dony/features/matching/presentation/widgets/trip_parcel_rows.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// Une commande en ligne envoie le nom des articles comme contenu et
// description du colis. Le replay ne masque aucun texte par défaut : partout
// où ces deux champs s'affichent, ils passent sous DonyReplayMask. Un colis
// ordinaire garde son affichage, non masqué.

const _category = 'Robe midi satinée';
const _description = '2 × Robe midi satinée';

BidModel _bid({required bool shopping, String? category = _category}) =>
    BidModel(
      id: 'bid-1',
      announcementId: 'a1',
      senderId: 's1',
      senderName: 'Awa Traoré',
      weightKg: 2,
      status: 'PENDING',
      contentCategory: category,
      description: _description,
      parcelKind: shopping ? 'SHOPPING' : 'STANDARD',
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
    );

void main() {
  Future<void> pump(WidgetTester tester, Widget child) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        locale: AppL10n.fr,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: SingleChildScrollView(child: child)),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
  }

  /// Chaque texte qui porte le nom d'un article est masqué ([masked]) ou non.
  void expectNames(WidgetTester tester, {required bool masked, int? count}) {
    final texts = find.textContaining(_category, findRichText: true);
    expect(texts, count == null ? findsWidgets : findsNWidgets(count));
    for (final element in texts.evaluate()) {
      expect(
        find.ancestor(
          of: find.byWidget(element.widget),
          matching: find.byWidgetPredicate(
            (w) => w is DonyReplayMask && w.enabled,
          ),
        ),
        masked ? findsWidgets : findsNothing,
        reason: '${element.widget}',
      );
    }
  }

  final surfaces = <String, Widget Function(BidModel)>{
    'carte de la liste des demandes': (b) =>
        BidCard(bid: b, isProcessing: false),
    'ligne du sheet « Colis »': (b) => TripParcelRow(bid: b, onTap: () {}),
    'réponse directe': (b) => TripRequestIdentity(bid: b),
    'fiche « Colis et destinataire »': (b) => ColisDestinataireCard(bid: b),
  };
  for (final MapEntry(key: name, value: build) in surfaces.entries) {
    testWidgets('$name : masqué pour un achat en ligne seulement', (
      tester,
    ) async {
      await pump(tester, build(_bid(shopping: true)));
      expectNames(tester, masked: true);
      await pump(tester, build(_bid(shopping: false)));
      expectNames(tester, masked: false);
    });
  }

  testWidgets('carte sans catégorie : la description est masquée', (
    tester,
  ) async {
    await pump(
      tester,
      BidCard(bid: _bid(shopping: true, category: null), isProcessing: false),
    );
    expectNames(tester, masked: true, count: 1);
  });

  testWidgets('feuille « Votre colis » du fil : contenu et description '
      'masqués', (tester) async {
    await pump(
      tester,
      Builder(
        builder: (context) => TextButton(
          onPressed: () => BidNegotiationParcelSheet.show(
            context,
            negotiation: const BidNegotiation(
              bidId: 'b',
              announcementId: 'a',
              status: 'NEGOTIATING',
              parcelKind: 'SHOPPING',
              contentCategory: _category,
              description: _description,
            ),
          ),
          child: const Text('ouvrir'),
        ),
      ),
    );
    await tester.tap(find.text('ouvrir'));
    await tester.pumpAndSettle();
    expectNames(tester, masked: true, count: 2);
  });
}
