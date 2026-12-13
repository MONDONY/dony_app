import 'dart:async';

import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/core/services/media_service.dart';
import 'package:dony/features/shopping/bloc/stray_arrival_cubit.dart';
import 'package:dony/features/shopping/data/shopping_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/shopping_fiche_test_helpers.dart';

class _MockRepository extends Mock implements ShoppingRepository {}

class _MockMedia extends Mock implements DonyMediaService {}

class _MockAnalytics extends Mock implements AnalyticsService {}

void main() {
  late _MockRepository repository;
  late _MockMedia media;
  late _MockAnalytics analytics;
  late StrayArrivalCubit cubit;
  var picked = 0;

  setUpAll(() => registerFallbackValue(ImageSource.camera));

  setUp(() {
    repository = _MockRepository();
    media = _MockMedia();
    analytics = _MockAnalytics();
    picked = 0;
    when(
      () => media.pick(source: any(named: 'source')),
    ).thenAnswer((_) async => XFile('/tmp/carton-${picked++}.jpg'));
    when(() => repository.uploadReceptionPhoto(any(), any())).thenAnswer(
      (inv) async =>
          'tracking/${inv.positionalArguments[0]}/'
          '${(inv.positionalArguments[1] as String).split('/').last}',
    );
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((_) async {});
    cubit = StrayArrivalCubit(repository, media, analytics: analytics)
      ..init('bid-shop-1', merchant: 'zara');
  });

  tearDown(() => cubit.close());

  Future<void> addPhotos(int count) async {
    for (var i = 0; i < count; i++) {
      await cubit.addPhoto(ImageSource.camera);
    }
  }

  test('départ : idle, aucune photo, aucun commentaire, envoi possible', () {
    expect(cubit.state.phase, StrayArrivalPhase.idle);
    expect(cubit.state.photos, isEmpty);
    expect(cubit.state.comment, '');
    expect(cubit.state.canSubmit, isTrue);
    expect(cubit.state.canAddPhoto, isTrue);
  });

  test('jamais plus de 4 photos : la 5e est ignorée sans appel', () async {
    await addPhotos(6);
    expect(cubit.state.photos, hasLength(4));
    expect(cubit.state.canAddPhoto, isFalse);
    verify(() => media.pick(source: any(named: 'source'))).called(4);
    verify(() => repository.uploadReceptionPhoto(any(), any())).called(4);
  });

  test('retirer une photo libère une place', () async {
    await addPhotos(4);
    cubit.removePhoto(1);
    expect(cubit.state.photos, hasLength(3));
    expect(cubit.state.canAddPhoto, isTrue);
    cubit.removePhoto(9);
    cubit.removePhoto(-1);
    expect(cubit.state.photos, hasLength(3));
  });

  test(
    'photo refusée à la lecture (vidéo) : erreur de photo, rien envoyé',
    () async {
      when(
        () => media.pick(source: any(named: 'source')),
      ).thenThrow(const UnsupportedMediaTypeException('video'));
      await cubit.addPhoto(ImageSource.gallery);
      expect(cubit.state.photoError?.upload, isFalse);
      expect(cubit.state.photos, isEmpty);
      verifyNever(() => repository.uploadReceptionPhoto(any(), any()));
    },
  );

  test(
    'envoi de photo en échec : erreur d envoi, la photo n est pas gardée',
    () async {
      when(
        () => repository.uploadReceptionPhoto(any(), any()),
      ).thenThrow(const NetworkException('offline'));
      await cubit.addPhoto(ImageSource.camera);
      expect(cubit.state.photoError?.upload, isTrue);
      expect(cubit.state.photos, isEmpty);
      expect(cubit.state.uploadingPath, isNull);
    },
  );

  test(
    'submit vide l\'erreur de photo : elle ne survit pas à la déclaration',
    () async {
      when(
        () => repository.uploadReceptionPhoto(any(), any()),
      ).thenThrow(const NetworkException('offline'));
      await cubit.addPhoto(ImageSource.camera);
      expect(cubit.state.photoError, isNotNull);

      when(
        () => repository.declareStray(any(), any(), any()),
      ).thenAnswer((_) async => shoppingTestBid());
      final seen = <StrayArrivalState>[];
      final sub = cubit.stream.listen(seen.add);
      await cubit.submit();
      await Future<void>.delayed(Duration.zero);

      expect(seen.first.phase, StrayArrivalPhase.submitting);
      expect(seen.first.photoError, isNull);
      expect(seen.last.phase, StrayArrivalPhase.done);
      expect(seen.last.photoError, isNull);
      await sub.cancel();
    },
  );

  test(
    'l\'erreur de photo ne passe pas dans un échec de déclaration',
    () async {
      when(
        () => repository.uploadReceptionPhoto(any(), any()),
      ).thenThrow(const NetworkException('offline'));
      await cubit.addPhoto(ImageSource.camera);
      when(() => repository.declareStray(any(), any(), any())).thenThrow(
        const ConflictException(
          'déjà',
          code: 'shopping-stray-already-declared',
        ),
      );

      await cubit.submit();

      expect(cubit.state.phase, StrayArrivalPhase.failure);
      expect(cubit.state.photoError, isNull);
    },
  );

  test('sélecteur fermé sans photo : rien ne change', () async {
    when(
      () => media.pick(source: any(named: 'source')),
    ).thenAnswer((_) async => null);
    await cubit.addPhoto(ImageSource.camera);
    expect(cubit.state.photos, isEmpty);
    expect(cubit.state.photoError, isNull);
  });

  test(
    'envoi : photos et commentaire rognés, puis done avec la fiche',
    () async {
      final bid = shoppingTestBid();
      when(
        () => repository.declareStray(any(), any(), any()),
      ).thenAnswer((_) async => bid);
      await addPhotos(2);
      cubit.setComment('  Le carton est fermé.  ');
      final phases = <StrayArrivalPhase>[];
      final sub = cubit.stream.listen((s) => phases.add(s.phase));
      await cubit.submit();
      await Future<void>.delayed(Duration.zero);
      expect(phases, [StrayArrivalPhase.submitting, StrayArrivalPhase.done]);
      expect(cubit.state.bid, bid);
      verify(
        () => repository.declareStray('bid-shop-1', [
          'tracking/bid-shop-1/carton-0.jpg',
          'tracking/bid-shop-1/carton-1.jpg',
        ], 'Le carton est fermé.'),
      ).called(1);
      await sub.cancel();
    },
  );

  test(
    'sans photo ni commentaire : envoi valide, commentaire absent',
    () async {
      when(
        () => repository.declareStray(any(), any(), any()),
      ).thenAnswer((_) async => shoppingTestBid());
      await cubit.submit();
      verify(
        () => repository.declareStray('bid-shop-1', <String>[], null),
      ).called(1);
    },
  );

  test('commentaire de plus de 500 caractères : rogné à 500', () async {
    when(
      () => repository.declareStray(any(), any(), any()),
    ).thenAnswer((_) async => shoppingTestBid());
    cubit.setComment('a' * 700);
    await cubit.submit();
    final sent =
        verify(
              () => repository.declareStray(any(), any(), captureAny()),
            ).captured.single
            as String;
    expect(sent.length, kStrayCommentMax);
  });

  test('double tap pendant l envoi : un seul appel au back', () async {
    final pending = Completer<dynamic>();
    when(
      () => repository.declareStray(any(), any(), any()),
    ).thenAnswer((_) async => await pending.future);
    unawaited(cubit.submit());
    await cubit.submit();
    verify(() => repository.declareStray(any(), any(), any())).called(1);
    pending.complete(shoppingTestBid());
  });

  test('photo en cours d envoi : « Déclarer » attend', () async {
    final pending = Completer<String>();
    when(
      () => repository.uploadReceptionPhoto(any(), any()),
    ).thenAnswer((_) => pending.future);
    unawaited(cubit.addPhoto(ImageSource.camera));
    await Future<void>.delayed(Duration.zero);
    expect(cubit.state.uploading, isTrue);
    expect(cubit.state.canSubmit, isFalse);
    await cubit.submit();
    verifyNever(() => repository.declareStray(any(), any(), any()));
    pending.complete('tracking/bid-shop-1/x.jpg');
  });

  test(
    '409 shopping-stray-already-declared : failure avec le code, marqué périmé',
    () async {
      when(() => repository.declareStray(any(), any(), any())).thenThrow(
        const ConflictException(
          'déjà',
          code: 'shopping-stray-already-declared',
        ),
      );
      await cubit.submit();
      expect(cubit.state.phase, StrayArrivalPhase.failure);
      expect(cubit.state.error?.code, 'shopping-stray-already-declared');
      expect(cubit.state.isStale, isTrue);
      expect(cubit.state.canSubmit, isFalse);
    },
  );

  test('409 shopping-stray-not-allowed : périmé aussi', () async {
    when(() => repository.declareStray(any(), any(), any())).thenThrow(
      const ConflictException('non', code: 'shopping-stray-not-allowed'),
    );
    await cubit.submit();
    expect(cubit.state.isStale, isTrue);
  });

  test('autre échec : failure, nouvel essai possible', () async {
    when(
      () => repository.declareStray(any(), any(), any()),
    ).thenThrow(const NetworkException('offline'));
    await cubit.submit();
    expect(cubit.state.phase, StrayArrivalPhase.failure);
    expect(cubit.state.isStale, isFalse);
    expect(cubit.state.canSubmit, isTrue);
    when(
      () => repository.declareStray(any(), any(), any()),
    ).thenAnswer((_) async => shoppingTestBid());
    await cubit.submit();
    expect(cubit.state.phase, StrayArrivalPhase.done);
  });

  group('mesure', () {
    test(
      'carton déclaré : merchant seulement, aucune photo ni commentaire',
      () async {
        when(
          () => repository.declareStray(any(), any(), any()),
        ).thenAnswer((_) async => shoppingTestBid());
        await addPhotos(1);
        cubit.setComment('Mon adresse est 24 rue des Pyrénées');
        await cubit.submit();
        final captured = verify(
          () => analytics.logEvent(
            AnalyticsEvents.shoppingStrayDeclared,
            properties: captureAny(named: 'properties'),
          ),
        ).captured;
        expect(captured, hasLength(1));
        expect(captured.single, {'merchant': 'zara'});
      },
    );

    test('échec mesuré : error_code unknown sans code, jamais le message, '
        'le commentaire ni les photos', () async {
      when(
        () => repository.declareStray(any(), any(), any()),
      ).thenThrow(const NetworkException('offline'));
      await addPhotos(1);
      cubit.setComment('Mon adresse est 24 rue des Pyrénées');
      await cubit.submit();
      final captured = verify(
        () => analytics.logEvent(
          AnalyticsEvents.shoppingStrayFailed,
          properties: captureAny(named: 'properties'),
        ),
      ).captured;
      expect(captured, [
        {'merchant': 'zara', 'error_code': 'unknown'},
      ]);
      verifyNever(
        () => analytics.logEvent(
          AnalyticsEvents.shoppingStrayDeclared,
          properties: any(named: 'properties'),
        ),
      );
    });

    test('refus du back : son code est mesuré', () async {
      when(() => repository.declareStray(any(), any(), any())).thenThrow(
        const ConflictException(
          'déjà',
          code: 'shopping-stray-already-declared',
        ),
      );
      await cubit.submit();
      final captured = verify(
        () => analytics.logEvent(
          AnalyticsEvents.shoppingStrayFailed,
          properties: captureAny(named: 'properties'),
        ),
      ).captured;
      expect(captured, [
        {'merchant': 'zara', 'error_code': 'shopping-stray-already-declared'},
      ]);
    });

    test('sans service de mesure : tout fonctionne', () async {
      final bare = StrayArrivalCubit(repository, media)..init('bid-shop-1');
      when(
        () => repository.declareStray(any(), any(), any()),
      ).thenAnswer((_) async => shoppingTestBid());
      await bare.submit();
      expect(bare.state.phase, StrayArrivalPhase.done);
      await bare.close();
    });
  });
}
