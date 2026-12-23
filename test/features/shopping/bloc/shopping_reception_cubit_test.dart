import 'dart:async';

import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/core/services/media_service.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/shopping/bloc/shopping_reception_cubit.dart';
import 'package:dony/features/shopping/data/models/shopping_view.dart';
import 'package:dony/features/shopping/data/shopping_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/shopping_fiche_test_helpers.dart';

class _MockRepository extends Mock implements ShoppingRepository {}

class _MockMedia extends Mock implements DonyMediaService {}

class _MockAnalytics extends Mock implements AnalyticsService {}

class _FakeInput extends Fake implements ShoppingReceptionInput {}

/// Les trois gestes sauf la photo : contenu coché, colis pesé.
void pass(ShoppingReceptionCubit cubit) {
  if (!cubit.state.itemsDone) cubit.toggle(kShoppingReceptionContent);
  cubit.setWeight(cubit.state.weightKg);
}

void main() {
  late _MockRepository repository;
  late _MockMedia media;
  late ShoppingReceptionCubit cubit;
  var picked = 0;

  setUpAll(() {
    registerFallbackValue(_FakeInput());
    registerFallbackValue(ImageSource.camera);
  });

  setUp(() {
    repository = _MockRepository();
    media = _MockMedia();
    picked = 0;
    when(
      () => media.pick(source: any(named: 'source')),
    ).thenAnswer((_) async => XFile('/tmp/reception-${picked++}.jpg'));
    when(() => repository.uploadReceptionPhoto(any(), any())).thenAnswer(
      (inv) async =>
          'tracking/${inv.positionalArguments[0]}/'
          '${(inv.positionalArguments[1] as String).split('/').last}',
    );
    cubit = ShoppingReceptionCubit(repository, media)
      ..init(2, bidId: 'bid-shop-1');
  });

  tearDown(() => cubit.close());

  Future<void> addPhotos(int count) async {
    for (var i = 0; i < count; i++) {
      await cubit.addPhoto(ImageSource.camera);
    }
  }

  group('poids', () {
    test('part du poids prévu, sans dire que le colis est pesé', () {
      expect(cubit.state.weightKg, 2);
      expect(cubit.state.plannedWeightKg, 2);
      expect(cubit.state.weighed, isFalse);
      cubit.setWeight(2);
      expect(cubit.state.weighed, isTrue);
    });

    test('poids prévu hors pas ou trop petit : arrondi, 0,5 au moins', () {
      final other = ShoppingReceptionCubit(repository, media)
        ..init(0.2, bidId: 'b');
      expect(other.state.weightKg, 0.5);
      other.init(2.3, bidId: 'b');
      expect(other.state.weightKg, 2.5);
      other.init(0, bidId: 'b');
      expect(other.state.weightKg, 0.5);
      unawaited(other.close());
    });

    test('setWeight(0.2) est ramené à 0,5 (minimum)', () {
      cubit.setWeight(0.2);
      expect(cubit.state.weightKg, 0.5);
      cubit.setWeight(-3);
      expect(cubit.state.weightKg, 0.5);
    });

    test('setWeight arrondit au pas de 0,5', () {
      cubit.setWeight(3.2);
      expect(cubit.state.weightKg, 3);
      cubit.setWeight(3.3);
      expect(cubit.state.weightKg, 3.5);
      cubit.setWeight(2.5 + 0.5);
      expect(cubit.state.weightKg, 3);
    });

    test('plafond haut : jamais au-delà de la colonne du back', () {
      cubit.setWeight(5000);
      expect(cubit.state.weightKg, kShoppingReceptionMaxWeightKg);
    });
  });

  group('photos', () {
    test('une photo : clé tracking/{bidId}/… gardée, envoi terminé', () async {
      await cubit.addPhoto(ImageSource.gallery);

      verify(() => media.pick(source: ImageSource.gallery)).called(1);
      verify(
        () => repository.uploadReceptionPhoto(
          'bid-shop-1',
          '/tmp/reception-0.jpg',
        ),
      ).called(1);
      expect(cubit.state.photoKeys, ['tracking/bid-shop-1/reception-0.jpg']);
      expect(cubit.state.photos.single.localPath, '/tmp/reception-0.jpg');
      expect(cubit.state.uploading, isFalse);
    });

    test('envoi en cours : uploading vrai, canSubmit faux', () async {
      final gate = Completer<String>();
      when(
        () => repository.uploadReceptionPhoto(any(), any()),
      ).thenAnswer((_) => gate.future);
      pass(cubit);
      final pending = cubit.addPhoto(ImageSource.camera);
      await Future<void>.delayed(Duration.zero);

      expect(cubit.state.uploading, isTrue);
      expect(cubit.state.uploadingPath, '/tmp/reception-0.jpg');
      expect(cubit.state.canSubmit, isFalse);

      gate.complete('tracking/bid-shop-1/a.jpg');
      await pending;
      expect(cubit.state.uploading, isFalse);
      expect(cubit.state.canSubmit, isTrue);
    });

    test('au-delà de 4 : refusé, sans ouvrir le sélecteur', () async {
      await addPhotos(4);
      expect(cubit.state.photos, hasLength(4));
      expect(cubit.state.canAddPhoto, isFalse);

      await cubit.addPhoto(ImageSource.camera);

      expect(cubit.state.photos, hasLength(4));
      verify(() => media.pick(source: any(named: 'source'))).called(4);
    });

    test('removePhoto retire la photo de ce rang', () async {
      await addPhotos(3);
      cubit.removePhoto(1);
      expect(cubit.state.photoKeys, [
        'tracking/bid-shop-1/reception-0.jpg',
        'tracking/bid-shop-1/reception-2.jpg',
      ]);
      cubit.removePhoto(9);
      expect(cubit.state.photos, hasLength(2));
    });

    test('sélecteur fermé sans photo : rien ne change', () async {
      when(
        () => media.pick(source: any(named: 'source')),
      ).thenAnswer((_) async => null);
      await cubit.addPhoto(ImageSource.camera);
      expect(cubit.state.photos, isEmpty);
      expect(cubit.state.error, isNull);
      verifyNever(() => repository.uploadReceptionPhoto(any(), any()));
    });

    test('image illisible : erreur de lecture, rien d\'envoyé', () async {
      when(
        () => media.pick(source: any(named: 'source')),
      ).thenThrow(const UnsupportedMediaTypeException('video.mp4'));
      await cubit.addPhoto(ImageSource.gallery);

      final error = cubit.state.error;
      expect(error, isA<ShoppingReceptionPhotoError>());
      expect((error! as ShoppingReceptionPhotoError).upload, isFalse);
      expect(cubit.state.photos, isEmpty);
      verifyNever(() => repository.uploadReceptionPhoto(any(), any()));
    });

    test('envoi refusé : erreur d\'envoi, aucune photo gardée', () async {
      when(
        () => repository.uploadReceptionPhoto(any(), any()),
      ).thenThrow(const NetworkException('boom'));
      await cubit.addPhoto(ImageSource.camera);

      final error = cubit.state.error;
      expect(error, isA<ShoppingReceptionPhotoError>());
      expect((error! as ShoppingReceptionPhotoError).upload, isTrue);
      expect(cubit.state.photos, isEmpty);
      expect(cubit.state.uploading, isFalse);
    });
  });

  group('trois gestes', () {
    test('rien n est fait d avance', () {
      expect(cubit.state.itemsDone, isFalse);
      expect(cubit.state.photosDone, isFalse);
      expect(cubit.state.weighed, isFalse);
      expect(cubit.state.canSubmit, isFalse);
    });

    test('« Tout est bon » attend les trois, dans n importe quel '
        'ordre', () async {
      cubit.init(2, bidId: 'bid-shop-1', itemIds: ['robe', 'baskets']);
      cubit.setWeight(2);
      expect(cubit.state.canSubmit, isFalse);
      cubit
        ..toggle('robe')
        ..toggle('baskets');
      expect(cubit.state.canSubmit, isFalse);
      await addPhotos(1);
      expect(cubit.state.canSubmit, isTrue);
      cubit.toggle('robe');
      expect(cubit.state.itemsDone, isFalse);
      expect(cubit.state.canSubmit, isFalse);
    });

    test('problème : un motif et une photo suffisent, ni liste ni '
        'poids', () async {
      await addPhotos(1);
      cubit.setProblem(problem: true);
      expect(cubit.state.canSubmit, isFalse);
      cubit.setReason(ShoppingProblemReason.damaged);
      expect(cubit.state.canSubmit, isTrue);
      // Retour à la vérification : la saisie reste, rien n'est validé.
      cubit.setProblem(problem: false);
      expect(cubit.state.canSubmit, isFalse);
      expect(cubit.state.photos, hasLength(1));
    });
  });

  group('submit', () {
    BidModel answer() => shoppingTestBid(
      status: 'HANDED_OVER',
      shopping: shoppingTestView(state: ShoppingState.received),
    );

    test('conforme : photos, poids, conform envoyés ; fiche gardée', () async {
      when(
        () => repository.confirmReception(any(), any()),
      ).thenAnswer((_) async => answer());
      await addPhotos(2);
      cubit
        ..setWeight(3)
        ..toggle(kShoppingReceptionContent);

      await cubit.submit();

      final input =
          verify(
                () => repository.confirmReception('bid-shop-1', captureAny()),
              ).captured.single
              as ShoppingReceptionInput;
      expect(input.photoKeys, [
        'tracking/bid-shop-1/reception-0.jpg',
        'tracking/bid-shop-1/reception-1.jpg',
      ]);
      expect(input.weightKg, 3);
      expect(input.conform, isTrue);
      expect(input.problemReason, isNull);
      expect(input.problemComment, isNull);
      expect(cubit.state.result?.status, 'HANDED_OVER');
      expect(cubit.state.submitting, isFalse);
      expect(cubit.state.error, isNull);
    });

    test(
      'non conforme : motif et mot (sans espaces de bord) envoyés',
      () async {
        when(
          () => repository.confirmReception(any(), any()),
        ).thenAnswer((_) async => shoppingTestBid());
        await addPhotos(1);
        cubit
          ..setProblem(problem: true)
          ..setReason(ShoppingProblemReason.missingOrDifferent)
          ..setComment('  Les sandales manquent.  ');

        await cubit.submit();

        final input =
            verify(
                  () => repository.confirmReception(any(), captureAny()),
                ).captured.single
                as ShoppingReceptionInput;
        expect(input.conform, isFalse);
        expect(input.problemReason, ShoppingProblemReason.missingOrDifferent);
        expect(input.problemComment, 'Les sandales manquent.');
      },
    );

    test(
      'mot vide ou passé en conforme : aucun commentaire, aucun motif',
      () async {
        when(
          () => repository.confirmReception(any(), any()),
        ).thenAnswer((_) async => answer());
        await addPhotos(1);
        cubit
          ..setProblem(problem: true)
          ..setReason(ShoppingProblemReason.other)
          ..setComment('Abîmé')
          ..setProblem(problem: false);
        pass(cubit);

        await cubit.submit();

        final input =
            verify(
                  () => repository.confirmReception(any(), captureAny()),
                ).captured.single
                as ShoppingReceptionInput;
        expect(input.conform, isTrue);
        expect(input.problemReason, isNull);
        expect(input.problemComment, isNull);
      },
    );

    test('mot de plus de 500 caractères : coupé à 500', () async {
      when(
        () => repository.confirmReception(any(), any()),
      ).thenAnswer((_) async => shoppingTestBid());
      await addPhotos(1);
      cubit
        ..setProblem(problem: true)
        ..setReason(ShoppingProblemReason.other)
        ..setComment('x' * 600);

      await cubit.submit();

      final input =
          verify(
                () => repository.confirmReception(any(), captureAny()),
              ).captured.single
              as ShoppingReceptionInput;
      expect(input.problemComment, hasLength(kShoppingProblemCommentMax));
    });

    test('non conforme sans motif : refusé sans appel', () async {
      await addPhotos(1);
      cubit.setProblem(problem: true);

      await cubit.submit();

      verifyNever(() => repository.confirmReception(any(), any()));
      expect(cubit.state.submitting, isFalse);
    });

    test('sans photo : refusé sans appel', () async {
      pass(cubit);
      await cubit.submit();
      verifyNever(() => repository.confirmReception(any(), any()));
    });

    test('double submit : un seul appel au dépôt', () async {
      final gate = Completer<BidModel>();
      when(
        () => repository.confirmReception(any(), any()),
      ).thenAnswer((_) => gate.future);
      await addPhotos(1);
      pass(cubit);

      final first = cubit.submit();
      final second = cubit.submit();
      expect(cubit.state.submitting, isTrue);
      expect(cubit.state.canSubmit, isFalse);
      gate.complete(answer());
      await Future.wait([first, second]);
      await cubit.submit();

      verify(() => repository.confirmReception(any(), any())).called(1);
    });

    test('pendant l\'envoi, ni photo ni poids ne changent', () async {
      final gate = Completer<BidModel>();
      when(
        () => repository.confirmReception(any(), any()),
      ).thenAnswer((_) => gate.future);
      await addPhotos(1);
      pass(cubit);
      final pending = cubit.submit();

      await cubit.addPhoto(ImageSource.camera);
      cubit
        ..removePhoto(0)
        ..setWeight(9);

      expect(cubit.state.photos, hasLength(1));
      expect(cubit.state.weightKg, 2);
      gate.complete(answer());
      await pending;
    });

    test('refus du back : erreur gardée, nouvel essai possible', () async {
      when(() => repository.confirmReception(any(), any())).thenThrow(
        const ConflictException('x', code: 'shopping-already-received'),
      );
      await addPhotos(1);
      pass(cubit);

      await cubit.submit();

      final error = cubit.state.error;
      expect(error, isA<ConflictException>());
      expect((error! as AppException).code, 'shopping-already-received');
      expect(cubit.state.submitting, isFalse);
      expect(cubit.state.result, isNull);
      expect(cubit.state.canSubmit, isTrue);
    });
  });
  group('mesure', () {
    late _MockAnalytics analytics;
    late ShoppingReceptionCubit measured;

    setUp(() {
      analytics = _MockAnalytics();
      when(
        () => analytics.logEvent(any(), properties: any(named: 'properties')),
      ).thenAnswer((_) async {});
      measured = ShoppingReceptionCubit(repository, media, analytics: analytics)
        ..init(2, bidId: 'bid-shop-1', merchant: 'zara');
    });

    tearDown(() => measured.close());

    Future<void> fill({required bool conform}) async {
      await measured.addPhoto(ImageSource.camera);
      measured
        ..setWeight(3)
        ..toggle(kShoppingReceptionContent);
      if (!conform) {
        measured
          ..setProblem(problem: true)
          ..setReason(ShoppingProblemReason.damaged)
          ..setComment('Le carton est écrasé chez 24 rue des Pyrénées');
      }
    }

    Map<String, Object> captured(String event) =>
        verify(
              () => analytics.logEvent(
                event,
                properties: captureAny(named: 'properties'),
              ),
            ).captured.single
            as Map<String, Object>;

    test('réception conforme : merchant, weight, conform', () async {
      when(
        () => repository.confirmReception(any(), any()),
      ).thenAnswer((_) async => shoppingTestBid(status: 'HANDED_OVER'));
      await fill(conform: true);

      await measured.submit();

      expect(captured(AnalyticsEvents.shoppingReceptionConfirmed), {
        'merchant': 'zara',
        'weight': 3.0,
        'conform': true,
      });
    });

    test('problème : motif en énumération, jamais le mot', () async {
      when(
        () => repository.confirmReception(any(), any()),
      ).thenAnswer((_) async => shoppingTestBid());
      await fill(conform: false);

      await measured.submit();

      final props = captured(AnalyticsEvents.shoppingReceptionProblem);
      expect(props, {
        'merchant': 'zara',
        'weight': 3.0,
        'conform': false,
        'reason': 'damaged',
      });
      verifyNever(
        () => analytics.logEvent(
          AnalyticsEvents.shoppingReceptionConfirmed,
          properties: any(named: 'properties'),
        ),
      );
    });

    test('échec : error_code du back et conform', () async {
      when(() => repository.confirmReception(any(), any())).thenThrow(
        const ConflictException('déjà', code: 'shopping-already-received'),
      );
      await fill(conform: true);

      await measured.submit();

      expect(captured(AnalyticsEvents.shoppingReceptionFailed), {
        'merchant': 'zara',
        'conform': true,
        'error_code': 'shopping-already-received',
      });
    });

    test('échec sans code : unknown', () async {
      when(
        () => repository.confirmReception(any(), any()),
      ).thenThrow(const NetworkException('offline'));
      await fill(conform: false);

      await measured.submit();

      expect(
        captured(AnalyticsEvents.shoppingReceptionFailed)['error_code'],
        'unknown',
      );
    });

    test('envoi refusé en local (aucune photo) : rien n est mesuré', () async {
      pass(measured);
      await measured.submit();
      verifyNever(
        () => analytics.logEvent(any(), properties: any(named: 'properties')),
      );
    });
  });
}
