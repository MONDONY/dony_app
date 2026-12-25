import 'package:dony/core/design/widgets/dony_button.dart';
import 'package:dony/core/widgets/customs_notice_card.dart';
import 'package:dony/features/matching/bloc/bid_photo_upload.dart';
import 'package:dony/features/matching/bloc/bid_photos_cubit.dart';
import 'package:dony/features/matching/bloc/create_bid_missing_fields.dart';
import 'package:dony/features/matching/presentation/widgets/create_bid/wizard/create_bid_nav_bar.dart';
import 'package:dony/features/matching/presentation/widgets/create_bid/wizard/parcel_step.dart';
import 'package:dony/features/matching/presentation/widgets/create_bid/wizard/recipient_step.dart';
import 'package:dony/features/matching/presentation/widgets/create_bid/wizard/summary_step.dart';
import 'package:dony/features/matching/presentation/widgets/create_bid/wizard/weight_step.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

/// Outils communs aux tests de `CreateBidScreen` en quatre écrans (poids,
/// colis, destinataire, récapitulatif). Chaque fichier garde son propre
/// harnais (mocks, GetIt) ; ces fonctions ne font qu'avancer dans le parcours.
///
/// L'écran 2 exige une photo prête : le `BidPhotosCubit` simulé du test doit
/// l'annoncer ([stubReadyPhoto]) avant d'ouvrir l'écran.

const wizardReadyPhoto = BidPhotoUpload(
  localId: 'p0',
  localPath: '/tmp/none.jpg',
  status: BidPhotoUploadStatus.ready,
  remoteKey: 'bids/photo-1.jpg',
);

/// Le cubit simulé annonce une photo prête (`bids/photo-1.jpg`).
void stubReadyPhoto(BidPhotosCubit cubit) {
  when(() => cubit.state).thenReturn(const [wizardReadyPhoto]);
  when(() => cubit.readyKeys).thenReturn(const ['bids/photo-1.jpg']);
  when(() => cubit.canAddMore).thenReturn(true);
}

/// Défile jusqu'à [finder], le touche et laisse les animations finir.
Future<void> wizardTap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Bouton « Suivant » de la barre du bas (indépendant de la langue et de la
/// place des boutons : côte à côte, ou l'un sous l'autre).
Finder get wizardNextButton => _navButton(DonyButtonVariant.primary);

Finder _navButton(DonyButtonVariant variant) => find.descendant(
  of: find.byType(CreateBidNavBar),
  matching: find.byWidgetPredicate(
    (w) => w is DonyButton && w.variant == variant,
  ),
);

/// Bouton « Précédent » de la barre du bas des écrans 2 et 3.
Finder get wizardPreviousButton => _navButton(DonyButtonVariant.secondary);

Future<void> wizardNext(WidgetTester tester) =>
    wizardTap(tester, wizardNextButton);

/// Saisit [kg] dans le gros champ du poids (écran 1).
Future<void> enterWeight(WidgetTester tester, num kg) async {
  final text = kg == kg.roundToDouble() ? '${kg.toInt()}' : '$kg';
  await tester.enterText(find.byKey(const Key('weight-field')), text);
  await tester.pumpAndSettle();
}

/// Coche le contenu [label] à l'écran 2, ou la première puce de contenu
/// proposée si [label] est nul.
Future<void> pickContent(WidgetTester tester, {String? label}) async {
  final Finder chip;
  if (label != null) {
    chip = find.byKey(Key('parcel-content-chip-$label'));
  } else {
    chip = find.byWidgetPredicate((w) {
      final key = w.key;
      return key is ValueKey<String> &&
          key.value.startsWith('parcel-content-chip-') &&
          key.value != 'parcel-content-chip-other';
    }).first;
  }
  await wizardTap(tester, chip);
}

/// Remplit l'écran 3 : nom, téléphone (si non nuls), valeur estimée et case
/// de la douane.
Future<void> fillRecipientStep(
  WidgetTester tester, {
  String? name = 'Awa Diop',
  String? phone = '+221771234567',
  String? parcelValue = '120',
  bool acceptCustoms = true,
}) async {
  if (name != null) {
    await tester.enterText(
      find.byKey(const Key('recipient-step-name-field')),
      name,
    );
  }
  if (phone != null) {
    await tester.enterText(
      find.byKey(const Key('recipient-step-phone-field')),
      phone,
    );
  }
  if (parcelValue != null) {
    await tester.enterText(
      find.byKey(const Key('recipient-step-value-field')),
      parcelValue,
    );
  }
  await tester.pumpAndSettle();
  if (acceptCustoms) await acceptCustomsNotice(tester);
}

/// Coche la case « J'ai compris » de la carte douane, si elle ne l'est pas.
Future<void> acceptCustomsNotice(WidgetTester tester) async {
  final box = find.descendant(
    of: find.byType(CustomsNoticeCard),
    matching: find.byType(Checkbox),
  );
  if (tester.widget<Checkbox>(box).value ?? false) return;
  await wizardTap(tester, box);
}

/// Avance de l'écran 1 jusqu'à [target], en remplissant chaque écran traversé.
///
/// - Écran 1 : [fillWeight] s'il est donné (grille, négociation…), sinon
///   [weightKg] saisi dans le champ du poids (rien si `null`).
/// - Écran 2 : [fillParcel] s'il est donné, sinon le contenu [content] (ou la
///   première puce). La photo vient du cubit simulé ([stubReadyPhoto]).
/// - Écran 3 : [fillRecipient] s'il est donné, sinon [fillRecipientStep] avec
///   [recipientName], [recipientPhone], [parcelValue].
///
/// Vérifie à chaque « Suivant » que l'écran a bien changé.
Future<void> goToStep(
  WidgetTester tester,
  CreateBidStep target, {
  num? weightKg = 5,
  Future<void> Function(WidgetTester)? fillWeight,
  String? content,
  Future<void> Function(WidgetTester)? fillParcel,
  String? recipientName = 'Awa Diop',
  String? recipientPhone = '+221771234567',
  String? parcelValue = '120',
  Future<void> Function(WidgetTester)? fillRecipient,
}) async {
  Future<void> advance(CreateBidStep expected) async {
    await wizardNext(tester);
    expect(
      find.byType(wizardStepWidgetType(expected)),
      findsOneWidget,
      reason: 'goToStep : « Suivant » refusé avant ${expected.name}',
    );
  }

  if (target == CreateBidStep.weight) return;

  if (fillWeight != null) {
    await fillWeight(tester);
  } else if (weightKg != null) {
    await enterWeight(tester, weightKg);
  }
  await advance(CreateBidStep.parcel);
  if (target == CreateBidStep.parcel) return;

  if (fillParcel != null) {
    await fillParcel(tester);
  } else {
    await pickContent(tester, label: content);
  }
  await advance(CreateBidStep.recipient);
  if (target == CreateBidStep.recipient) return;

  if (fillRecipient != null) {
    await fillRecipient(tester);
  } else {
    await fillRecipientStep(
      tester,
      name: recipientName,
      phone: recipientPhone,
      parcelValue: parcelValue,
    );
  }
  await advance(CreateBidStep.summary);
}

/// Widget de l'écran [step], pour vérifier l'écran affiché.
Type wizardStepWidgetType(CreateBidStep step) => switch (step) {
  CreateBidStep.weight => WeightStep,
  CreateBidStep.parcel => ParcelStep,
  CreateBidStep.recipient => RecipientStep,
  CreateBidStep.summary => SummaryStep,
};

/// Bouton de paiement de l'écran 4. Il passe en chargement (animation sans
/// fin) : pas de pumpAndSettle après le tap.
Future<void> wizardPay(WidgetTester tester) async {
  final button = find.byKey(const Key('summary-pay-button'));
  await tester.ensureVisible(button);
  await tester.pumpAndSettle();
  await tester.tap(button);
  await tester.pump();
  await tester.pump();
}

/// Choisit le moyen de paiement [name] (`stripe`, `cash`, `mobileMoney`) à
/// l'écran 4.
Future<void> wizardChoosePayment(WidgetTester tester, String name) =>
    wizardTap(tester, find.byKey(Key('summary-pay-$name')));
