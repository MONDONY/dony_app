import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/phone/phone_country.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/media_service.dart';
import 'package:dony/features/external_parcels/bloc/external_parcel_form_cubit.dart';
import 'package:dony/features/external_parcels/data/models/external_parcel.dart';
import 'package:dony/features/external_parcels/data/models/external_parcel_draft.dart';
import 'package:dony/features/external_parcels/data/repositories/external_parcel_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/mock_analytics_backend.dart';

class _MockRepository extends Mock implements ExternalParcelRepository {}

class _MockMedia extends Mock implements DonyMediaService {}

const _tripId = 'trip-1';

ExternalParcel _created() => ExternalParcel(
  id: 'p1',
  announcementId: _tripId,
  trackingNumber: 'DON-HY-1',
  status: ExternalParcelStatus.atDepartureStore,
  weightKg: 12.5,
  contentCategory: 'Vêtements',
  photoUrl: null,
  senderName: 'Awa Diop',
  senderPhone: '+33612345678',
  recipientName: 'Moussa Ba',
  recipientPhone: '+221771234567',
  createdAt: DateTime.utc(2026, 12, 6),
);

void main() {
  late _MockRepository repository;
  late _MockMedia media;
  late MockAnalyticsBackend backend;

  setUpAll(() {
    registerFallbackValue(ImageSource.gallery);
    registerFallbackValue(
      const ExternalParcelDraft(
        photoKey: 'k',
        weightKg: 1,
        contentCategory: 'c',
        senderName: 's',
        senderPhone: '+33612345678',
        recipientName: 'r',
        recipientPhone: '+221771234567',
      ),
    );
  });

  setUp(() {
    repository = _MockRepository();
    media = _MockMedia();
    backend = MockAnalyticsBackend();
  });

  ExternalParcelFormCubit build({PhoneCountry? defaultCountry}) {
    final analytics = makeEnabledAnalytics(backend)..onConfigured();
    return ExternalParcelFormCubit(
      repository,
      media,
      analytics,
      announcementId: _tripId,
      defaultCountry: defaultCountry,
    );
  }

  void stubUpload([String key = 'photo-key']) {
    when(
      () => media.pick(source: any(named: 'source')),
    ).thenAnswer((_) async => XFile('/tmp/colis.jpg'));
    when(
      () => repository.uploadPhoto(_tripId, '/tmp/colis.jpg'),
    ).thenAnswer((_) async => key);
  }

  /// Formulaire entièrement rempli, photo envoyée comprise.
  Future<ExternalParcelFormCubit> filled({
    String weight = '12,5',
    String senderLocal = '0612345678',
    String recipientLocal = '771234567',
  }) async {
    stubUpload();
    final c = build();
    await c.pickPhoto(ImageSource.gallery);
    c
      ..weightChanged(weight)
      ..categoryChanged('Vêtements')
      ..senderNameChanged('Awa Diop')
      ..senderPhoneChanged('+33', senderLocal)
      ..recipientNameChanged('Moussa Ba')
      ..recipientPhoneChanged('+221', recipientLocal);
    return c;
  }

  group('photo', () {
    test('la photo s envoie dès qu elle est choisie', () async {
      stubUpload();
      final c = build();

      final pending = c.pickPhoto(ImageSource.camera);
      await pending;

      verify(() => media.pick(source: ImageSource.camera)).called(1);
      verify(() => repository.uploadPhoto(_tripId, '/tmp/colis.jpg')).called(1);
      expect(c.state.photo?.path, '/tmp/colis.jpg');
      expect(c.state.photo?.key, 'photo-key');
      expect(c.state.photo?.uploading, isFalse);
      expect(c.state.fieldErrors, isEmpty);
    });

    blocTest<ExternalParcelFormCubit, ExternalParcelFormState>(
      'émet uploading puis la clé',
      build: () {
        stubUpload();
        return build();
      },
      act: (c) => c.pickPhoto(ImageSource.gallery),
      expect: () => [
        isA<ExternalParcelFormState>().having(
          (s) => s.photo,
          'photo',
          const ExternalParcelPhoto(path: '/tmp/colis.jpg', uploading: true),
        ),
        isA<ExternalParcelFormState>().having(
          (s) => s.photo,
          'photo',
          const ExternalParcelPhoto(path: '/tmp/colis.jpg', key: 'photo-key'),
        ),
      ],
    );

    test('choix annulé : rien ne change, rien n est envoyé', () async {
      when(
        () => media.pick(source: any(named: 'source')),
      ).thenAnswer((_) async => null);
      final c = build();

      await c.pickPhoto(ImageSource.gallery);

      expect(c.state.photo, isNull);
      verifyNever(() => repository.uploadPhoto(any(), any()));
    });

    test('fichier trop lourd : erreur sur la photo', () async {
      when(
        () => media.pick(source: any(named: 'source')),
      ).thenThrow(const MediaFileTooLargeException(60000000, 50000000));
      final c = build();

      await c.pickPhoto(ImageSource.gallery);

      expect(
        c.state.fieldErrors[ExternalParcelField.photo],
        ExternalParcelFieldError.tooLarge,
      );
      expect(c.state.photo, isNull);
    });

    test('fichier qui n est pas une image : erreur sur la photo', () async {
      when(
        () => media.pick(source: any(named: 'source')),
      ).thenThrow(const UnsupportedMediaTypeException('film.mp4'));
      final c = build();

      await c.pickPhoto(ImageSource.gallery);

      expect(
        c.state.fieldErrors[ExternalParcelField.photo],
        ExternalParcelFieldError.invalid,
      );
    });

    test('envoi refusé : photo retirée, erreur et événement d échec', () async {
      when(
        () => media.pick(source: any(named: 'source')),
      ).thenAnswer((_) async => XFile('/tmp/colis.jpg'));
      when(
        () => repository.uploadPhoto(any(), any()),
      ).thenThrow(const OfflineException());
      final c = build();

      await c.pickPhoto(ImageSource.gallery);

      expect(c.state.photo, isNull);
      expect(
        c.state.fieldErrors[ExternalParcelField.photo],
        ExternalParcelFieldError.uploadFailed,
      );
      verify(
        () => backend.capture(AnalyticsEvents.externalParcelCreateFailed, {
          'error_code': 'OFFLINE',
          'stage': 'photo',
        }),
      ).called(1);
    });

    test('une photo choisie efface son erreur', () async {
      final c = build();
      await c.submit();
      expect(c.state.fieldErrors[ExternalParcelField.photo], isNotNull);

      stubUpload();
      await c.pickPhoto(ImageSource.gallery);

      expect(c.state.fieldErrors.containsKey(ExternalParcelField.photo), false);
    });

    test('la réponse d une photo remplacée entre-temps est ignorée', () async {
      final first = Completer<String>();
      var calls = 0;
      when(() => media.pick(source: any(named: 'source'))).thenAnswer((
        _,
      ) async {
        calls++;
        return XFile(calls == 1 ? '/tmp/a.jpg' : '/tmp/b.jpg');
      });
      when(
        () => repository.uploadPhoto(_tripId, '/tmp/a.jpg'),
      ).thenAnswer((_) => first.future);
      when(
        () => repository.uploadPhoto(_tripId, '/tmp/b.jpg'),
      ).thenAnswer((_) async => 'key-b');
      final c = build();

      final a = c.pickPhoto(ImageSource.gallery);
      await Future<void>.delayed(Duration.zero);
      await c.pickPhoto(ImageSource.gallery);
      first.complete('key-a');
      await a;

      expect(c.state.photo?.path, '/tmp/b.jpg');
      expect(c.state.photo?.key, 'key-b');
    });
  });

  group('hasInput (garde de sortie)', () {
    test('formulaire neuf : aucune saisie', () {
      expect(build().state.hasInput, isFalse);
    });

    test('un indicatif choisi seul, ou des espaces, ne comptent pas', () {
      final c = build()
        ..senderCountrySelected(phoneCountryForCode('SN')!)
        ..weightChanged('  ')
        ..senderNameChanged(' ');
      expect(c.state.hasInput, isFalse);
    });

    test('chaque champ, même seul, compte comme une saisie', () async {
      stubUpload();
      final photo = build();
      await photo.pickPhoto(ImageSource.gallery);
      expect(photo.state.hasInput, isTrue);

      void check(void Function(ExternalParcelFormCubit c) fill) {
        final c = build();
        fill(c);
        expect(c.state.hasInput, isTrue);
      }

      check((c) => c.weightChanged('3'));
      check((c) => c.categoryChanged('Vêtements'));
      check((c) => c.senderNameChanged('Awa'));
      check((c) => c.senderPhoneChanged('+33', '6'));
      check((c) => c.recipientNameChanged('Moussa'));
      check((c) => c.recipientPhoneChanged('+221', '7'));
    });
  });

  group('saisie', () {
    test(
      'le poids avec une virgule vaut le même poids avec un point',
      () async {
        when(
          () => repository.create(any(), any()),
        ).thenAnswer((_) async => _created());
        final c = await filled();

        await c.submit();

        final draft =
            verify(
                  () => repository.create(_tripId, captureAny()),
                ).captured.single
                as ExternalParcelDraft;
        expect(draft.weightKg, 12.5);
      },
    );

    test('le téléphone local est composé en E.164 avec l indicatif', () async {
      when(
        () => repository.create(any(), any()),
      ).thenAnswer((_) async => _created());
      final c = await filled(senderLocal: '06 12 34 56 78');

      await c.submit();

      final draft =
          verify(() => repository.create(_tripId, captureAny())).captured.single
              as ExternalParcelDraft;
      expect(draft.senderPhone, '+33612345678');
      expect(draft.recipientPhone, '+221771234567');
      expect(draft.photoKey, 'photo-key');
      expect(draft.contentCategory, 'Vêtements');
      expect(draft.senderName, 'Awa Diop');
      expect(draft.recipientName, 'Moussa Ba');
    });

    test('le poids est arrondi à deux décimales', () async {
      when(
        () => repository.create(any(), any()),
      ).thenAnswer((_) async => _created());
      final c = await filled(weight: '3.456');

      await c.submit();

      final draft =
          verify(() => repository.create(_tripId, captureAny())).captured.single
              as ExternalParcelDraft;
      expect(draft.weightKg, 3.46);
    });

    test('corriger un champ efface son erreur seulement', () async {
      final c = build();
      await c.submit();
      expect(c.state.fieldErrors.length, 7);

      c.weightChanged('5');
      c.senderPhoneChanged('+33', '0612345678');

      expect(
        c.state.fieldErrors.containsKey(ExternalParcelField.weight),
        false,
      );
      expect(
        c.state.fieldErrors.containsKey(ExternalParcelField.senderPhone),
        false,
      );
      expect(c.state.fieldErrors.length, 5);
    });

    test('le pays par défaut est celui du compte', () {
      final c = build(defaultCountry: phoneCountryForCode('SN'));

      expect(c.state.senderCountry.code, 'SN');
      expect(c.state.recipientCountry.code, 'SN');
    });

    test('sans pays par défaut : la France', () {
      final c = build();

      expect(c.state.senderCountry.code, kDefaultPhoneCountry.code);
    });

    test('changer de pays garde le numéro saisi et efface l erreur', () async {
      final c = build();
      await c.submit();

      c.senderPhoneChanged('+33', '0612345678');
      c.senderCountrySelected(phoneCountryForCode('CI')!);

      expect(c.state.senderCountry.code, 'CI');
      expect(c.state.senderLocal, '0612345678');
      expect(c.state.recipientCountry.code, kDefaultPhoneCountry.code);
    });

    test('un indicatif partagé garde le pays choisi (Canada, +1)', () {
      final c = build();
      c.senderCountrySelected(phoneCountryForCode('CA')!);

      c.senderPhoneChanged('+1', '5145550123');

      expect(c.state.senderCountry.code, 'CA');
    });
  });

  group('validation locale', () {
    test('rien de saisi : une erreur par champ, aucun appel', () async {
      final c = build();

      await c.submit();

      expect(
        c.state.fieldErrors.keys.toSet(),
        ExternalParcelField.values.toSet(),
      );
      expect(c.state.fieldErrors.values.toSet(), {
        ExternalParcelFieldError.required,
      });
      expect(c.state.submitting, isFalse);
      verifyNever(() => repository.create(any(), any()));
    });

    test('sans photo seulement : erreur sur la photo', () async {
      final c = build();
      c
        ..weightChanged('5')
        ..categoryChanged('Vêtements')
        ..senderNameChanged('Awa')
        ..senderPhoneChanged('+33', '0612345678')
        ..recipientNameChanged('Moussa')
        ..recipientPhoneChanged('+221', '771234567');

      await c.submit();

      expect(c.state.fieldErrors.keys, [ExternalParcelField.photo]);
      verifyNever(() => repository.create(any(), any()));
    });

    test('chaque soumission refusée fait avancer errorVersion', () async {
      final c = build();

      await c.submit();
      final first = c.state.errorVersion;
      await c.submit();

      expect(c.state.errorVersion, first + 1);
    });

    for (final bad in ['0', '-1', 'abc', '0,05', '', '  ', '10000', 'NaN']) {
      test('poids "$bad" refusé', () async {
        final c = await filled(weight: bad);

        await c.submit();

        expect(c.state.fieldErrors.keys, [ExternalParcelField.weight]);
        verifyNever(() => repository.create(any(), any()));
      });
    }

    test('poids vide : « obligatoire », poids faux : « invalide »', () async {
      var c = await filled(weight: '');
      await c.submit();
      expect(
        c.state.fieldErrors[ExternalParcelField.weight],
        ExternalParcelFieldError.required,
      );

      c = await filled(weight: 'abc');
      await c.submit();
      expect(
        c.state.fieldErrors[ExternalParcelField.weight],
        ExternalParcelFieldError.invalid,
      );
    });

    test('numéro invalide : erreur sur le champ concerné', () async {
      final c = await filled(senderLocal: '12');

      await c.submit();

      expect(c.state.fieldErrors.keys, [ExternalParcelField.senderPhone]);
      expect(
        c.state.fieldErrors[ExternalParcelField.senderPhone],
        ExternalParcelFieldError.invalid,
      );
    });

    test('nom ou nature d espaces seuls : obligatoires', () async {
      final c = await filled();
      c
        ..senderNameChanged('   ')
        ..categoryChanged('  ')
        ..recipientNameChanged('');

      await c.submit();

      expect(c.state.fieldErrors.keys.toSet(), {
        ExternalParcelField.category,
        ExternalParcelField.senderName,
        ExternalParcelField.recipientName,
      });
    });

    test(
      'nature de plus de 40 caractères : erreur sous la nature, aucun appel',
      () async {
        final c = await filled();
        c.categoryChanged('N' * (kExternalParcelMaxCategoryLength + 1));

        await c.submit();

        expect(c.state.fieldErrors, {
          ExternalParcelField.category: ExternalParcelFieldError.invalid,
        });
        verifyNever(() => repository.create(any(), any()));
      },
    );

    test('nature de exactement 40 caractères : acceptée', () async {
      when(
        () => repository.create(any(), any()),
      ).thenAnswer((_) async => _created());
      final c = await filled();
      c.categoryChanged('N' * kExternalParcelMaxCategoryLength);

      await c.submit();

      expect(c.state.fieldErrors, isEmpty);
      verify(() => repository.create(any(), any())).called(1);
    });

    test('photo encore en envoi : erreur « en cours », aucun appel', () async {
      final upload = Completer<String>();
      when(
        () => media.pick(source: any(named: 'source')),
      ).thenAnswer((_) async => XFile('/tmp/colis.jpg'));
      when(
        () => repository.uploadPhoto(any(), any()),
      ).thenAnswer((_) => upload.future);
      final c = build();
      final picking = c.pickPhoto(ImageSource.gallery);
      await Future<void>.delayed(Duration.zero);
      c
        ..weightChanged('5')
        ..categoryChanged('Vêtements')
        ..senderNameChanged('Awa')
        ..senderPhoneChanged('+33', '0612345678')
        ..recipientNameChanged('Moussa')
        ..recipientPhoneChanged('+221', '771234567');

      await c.submit();

      expect(
        c.state.fieldErrors[ExternalParcelField.photo],
        ExternalParcelFieldError.uploading,
      );
      verifyNever(() => repository.create(any(), any()));
      upload.complete('k');
      await picking;
    });
  });

  group('création', () {
    test(
      'succès : created rempli, événement avec la tranche de poids',
      () async {
        when(
          () => repository.create(any(), any()),
        ).thenAnswer((_) async => _created());
        final c = await filled();

        await c.submit();

        expect(c.state.created, _created());
        expect(c.state.submitting, isFalse);
        expect(c.state.error, isNull);
        verify(
          () => backend.capture(AnalyticsEvents.externalParcelCreated, {
            'weight_bucket': '10-20',
          }),
        ).called(1);
      },
    );

    for (final (kg, bucket) in [
      ('0,5', '<5'),
      ('4,99', '<5'),
      ('5', '5-10'),
      ('9,9', '5-10'),
      ('10', '10-20'),
      ('19,9', '10-20'),
      ('20', '20+'),
      ('70', '20+'),
    ]) {
      test('poids $kg : tranche $bucket', () async {
        when(
          () => repository.create(any(), any()),
        ).thenAnswer((_) async => _created());
        final c = await filled(weight: kg);

        await c.submit();

        verify(
          () => backend.capture(AnalyticsEvents.externalParcelCreated, {
            'weight_bucket': bucket,
          }),
        ).called(1);
      });
    }

    test('l événement ne porte ni nom ni téléphone ni poids exact', () async {
      when(
        () => repository.create(any(), any()),
      ).thenAnswer((_) async => _created());
      final c = await filled();

      await c.submit();

      final props =
          verify(
                () => backend.capture(
                  AnalyticsEvents.externalParcelCreated,
                  captureAny(),
                ),
              ).captured.single
              as Map<String, Object?>;
      expect(props.keys, ['weight_bucket']);
    });

    test('émet submitting puis created', () async {
      when(
        () => repository.create(any(), any()),
      ).thenAnswer((_) async => _created());
      final c = await filled();
      final emitted = <ExternalParcelFormState>[];
      final sub = c.stream.listen(emitted.add);

      await c.submit();
      await Future<void>.delayed(Duration.zero);
      await sub.cancel();

      expect(emitted.length, 2);
      expect(emitted[0].submitting, isTrue);
      expect(emitted[0].created, isNull);
      expect(emitted[1].submitting, isFalse);
      expect(emitted[1].created, _created());
    });

    test('un second appui pendant l envoi n envoie rien de plus', () async {
      final gate = Completer<ExternalParcel>();
      when(
        () => repository.create(any(), any()),
      ).thenAnswer((_) => gate.future);
      final c = await filled();

      final first = c.submit();
      await Future<void>.delayed(Duration.zero);
      await c.submit();
      gate.complete(_created());
      await first;

      verify(() => repository.create(any(), any())).called(1);
    });

    test(
      'un appui après l enregistrement ne crée pas un second colis',
      () async {
        when(
          () => repository.create(any(), any()),
        ).thenAnswer((_) async => _created());
        final c = await filled();

        await c.submit();
        expect(c.state.created, isNotNull);
        await c.submit();
        await c.submit();

        verify(() => repository.create(any(), any())).called(1);
      },
    );

    test(
      '422 weight-exceeds-capacity : place restante, saisies gardées',
      () async {
        when(() => repository.create(any(), any())).thenThrow(
          const ValidationException(
            'Trop lourd',
            code: 'weight-exceeds-capacity',
            extensions: {'remainingKg': 4.5, 'code': 'weight-exceeds-capacity'},
          ),
        );
        final c = await filled();

        await c.submit();

        expect(
          c.state.fieldErrors[ExternalParcelField.weight],
          ExternalParcelFieldError.exceedsCapacity,
        );
        expect(c.state.fieldErrors.length, 1);
        expect(c.state.remainingKg, 4.5);
        expect(c.state.weight, '12,5');
        expect(c.state.senderName, 'Awa Diop');
        expect(c.state.senderLocal, '0612345678');
        expect(c.state.photo?.key, 'photo-key');
        expect(c.state.submitting, isFalse);
        expect(c.state.created, isNull);
        expect(c.state.error, isNull);
        verify(
          () => backend.capture(AnalyticsEvents.externalParcelCreateFailed, {
            'error_code': 'weight-exceeds-capacity',
            'stage': 'create',
          }),
        ).called(1);
      },
    );

    test('remainingKg lu même quand le back l envoie en texte', () async {
      when(() => repository.create(any(), any())).thenThrow(
        const ValidationException(
          'Trop lourd',
          code: 'weight-exceeds-capacity',
          extensions: {'remainingKg': '3.25'},
        ),
      );
      final c = await filled();

      await c.submit();

      expect(c.state.remainingKg, 3.25);
    });

    test(
      'weight-exceeds-capacity sans extension : erreur de poids seule',
      () async {
        when(() => repository.create(any(), any())).thenThrow(
          const ValidationException(
            'Trop lourd',
            code: 'weight-exceeds-capacity',
          ),
        );
        final c = await filled();

        await c.submit();

        expect(
          c.state.fieldErrors[ExternalParcelField.weight],
          ExternalParcelFieldError.exceedsCapacity,
        );
        expect(c.state.remainingKg, isNull);
      },
    );

    test('une nouvelle tentative efface la place restante affichée', () async {
      when(() => repository.create(any(), any())).thenThrow(
        const ValidationException(
          'Trop lourd',
          code: 'weight-exceeds-capacity',
          extensions: {'remainingKg': 4.5},
        ),
      );
      final c = await filled();
      await c.submit();

      when(
        () => repository.create(any(), any()),
      ).thenAnswer((_) async => _created());
      c.weightChanged('4');
      await c.submit();

      expect(c.state.remainingKg, isNull);
      expect(c.state.created, isNotNull);
    });

    test('422 invalid-phone : erreur sur les deux téléphones', () async {
      when(
        () => repository.create(any(), any()),
      ).thenThrow(const ValidationException('Numéro', code: 'invalid-phone'));
      final c = await filled();

      await c.submit();

      expect(c.state.fieldErrors, {
        ExternalParcelField.senderPhone: ExternalParcelFieldError.invalid,
        ExternalParcelField.recipientPhone: ExternalParcelFieldError.invalid,
      });
      expect(c.state.error, isNull);
    });

    test('422 invalid-content-category : erreur sur la nature', () async {
      when(() => repository.create(any(), any())).thenThrow(
        const ValidationException('Nature', code: 'invalid-content-category'),
      );
      final c = await filled();

      await c.submit();

      expect(c.state.fieldErrors, {
        ExternalParcelField.category: ExternalParcelFieldError.invalid,
      });
    });

    test('422 invalid-photo-key : la photo est à renvoyer', () async {
      when(() => repository.create(any(), any())).thenThrow(
        const ValidationException('Photo', code: 'invalid-photo-key'),
      );
      final c = await filled();

      await c.submit();

      expect(c.state.photo, isNull);
      expect(
        c.state.fieldErrors[ExternalParcelField.photo],
        ExternalParcelFieldError.invalid,
      );
    });

    for (final code in [
      'external-parcel-trip-not-eligible',
      'external-parcel-trip-limit',
    ]) {
      test('422 $code : erreur globale, saisies gardées', () async {
        final error = ValidationException('Refus', code: code);
        when(() => repository.create(any(), any())).thenThrow(error);
        final c = await filled();

        await c.submit();

        expect(c.state.error, error);
        expect(c.state.fieldErrors, isEmpty);
        expect(c.state.weight, '12,5');
        expect(c.state.photo?.key, 'photo-key');
        verify(
          () => backend.capture(AnalyticsEvents.externalParcelCreateFailed, {
            'error_code': code,
            'stage': 'create',
          }),
        ).called(1);
      });
    }

    test('404 feature-disabled : erreur globale', () async {
      const error = NotFoundException(apiCode: 'feature-disabled');
      when(() => repository.create(any(), any())).thenThrow(error);
      final c = await filled();

      await c.submit();

      expect(c.state.error, error);
      expect(c.state.submitting, isFalse);
    });

    test('réponse illisible : erreur globale, code invalid_payload', () async {
      const error = ServerException(
        'Unexpected server response',
        ExternalParcelRepository.invalidPayloadCode,
      );
      when(() => repository.create(any(), any())).thenThrow(error);
      final c = await filled();

      await c.submit();

      expect(c.state.error, error);
      verify(
        () => backend.capture(AnalyticsEvents.externalParcelCreateFailed, {
          'error_code': 'invalid_payload',
          'stage': 'create',
        }),
      ).called(1);
    });

    test('erreur sans code : unknown', () async {
      when(
        () => repository.create(any(), any()),
      ).thenThrow(const NetworkException('boom'));
      final c = await filled();

      await c.submit();

      verify(
        () => backend.capture(AnalyticsEvents.externalParcelCreateFailed, {
          'error_code': 'unknown',
          'stage': 'create',
        }),
      ).called(1);
    });

    test('l erreur globale s efface à la tentative suivante', () async {
      when(
        () => repository.create(any(), any()),
      ).thenThrow(const OfflineException());
      final c = await filled();
      await c.submit();
      expect(c.state.error, isNotNull);

      when(
        () => repository.create(any(), any()),
      ).thenAnswer((_) async => _created());
      await c.submit();

      expect(c.state.error, isNull);
      expect(c.state.created, isNotNull);
    });

    test('cubit fermé pendant l envoi : rien n est émis', () async {
      final gate = Completer<ExternalParcel>();
      when(
        () => repository.create(any(), any()),
      ).thenAnswer((_) => gate.future);
      final c = await filled();

      final pending = c.submit();
      await Future<void>.delayed(Duration.zero);
      await c.close();
      gate.complete(_created());

      await expectLater(pending, completes);
    });
  });
}
