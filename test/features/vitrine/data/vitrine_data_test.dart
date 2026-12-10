import 'package:dio/dio.dart';
import 'package:dony/core/network/api_client.dart';
import 'package:dony/features/vitrine/data/models/my_vitrine.dart';
import 'package:dony/features/vitrine/data/repositories/vitrine_repository.dart';
import 'package:dony/features/vitrine/data/tagline_rules.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockApiClient extends Mock implements ApiClient {}

class _MockDio extends Mock implements Dio {}

Response<dynamic> _ok(dynamic data) => Response(
  data: data,
  statusCode: 200,
  requestOptions: RequestOptions(path: '/me/vitrine'),
);

DioException _status(int code) => DioException(
  requestOptions: RequestOptions(path: '/me/vitrine'),
  response: Response(
    statusCode: code,
    requestOptions: RequestOptions(path: '/me/vitrine'),
  ),
);

void main() {
  group('MyVitrine.fromJson', () {
    test('lit la phrase et les trois états de l affiche', () {
      final v = MyVitrine.fromJson(const {
        'tagline': 'Un départ chaque jeudi',
        'livePoster': {'url': 'https://x/live.jpg', 'focalY': 0.3},
        'pendingPoster': {
          'url': 'https://x/new.jpg',
          'focalY': 0.6,
          'submittedAt': '2026-12-09T10:00:00Z',
        },
        'rejectedPoster': null,
      });
      expect(v.tagline, 'Un départ chaque jeudi');
      expect(v.livePoster!.focalY, 0.3);
      expect(v.pendingPoster!.url, 'https://x/new.jpg');
      expect(v.rejectedPoster, isNull);
      expect(v.posterState, PosterState.pending);
    });

    test('refus : motif lu, motif inconnu = autre', () {
      final v = MyVitrine.fromJson(const {
        'rejectedPoster': {
          'reason': 'PHONE_NUMBER',
          'reviewedAt': '2026-12-09T10:00:00Z',
        },
      });
      expect(v.posterState, PosterState.rejected);
      expect(v.rejectedPoster!.reason, PosterRejectReason.phoneNumber);
      expect(
        PosterRejectReason.parse('NOUVEAU_MOTIF'),
        PosterRejectReason.other,
      );
    });

    test('rien : aucune affiche ; en ligne seule : online', () {
      expect(MyVitrine.fromJson(const {}).posterState, PosterState.none);
      expect(
        MyVitrine.fromJson(const {
          'livePoster': {'url': 'u', 'focalY': 0.5},
        }).posterState,
        PosterState.online,
      );
    });
  });

  group('TaglineRules', () {
    test('accepte une phrase simple, refuse numéros, liens, trop long', () {
      expect(TaglineRules.check('Un départ chaque jeudi'), TaglineIssue.none);
      expect(
        TaglineRules.check('Appelez le 06 12 34 56 78'),
        TaglineIssue.contact,
      );
      expect(TaglineRules.check('Voir www.baobab.sn'), TaglineIssue.contact);
      expect(TaglineRules.check('baobab-express.com'), TaglineIssue.contact);
      expect(TaglineRules.check('moi@mail'), TaglineIssue.contact);
      expect(TaglineRules.check('x' * 41), TaglineIssue.tooLong);
      expect(TaglineRules.check('Départ le 17/12'), TaglineIssue.none);
      expect(TaglineRules.check('06/12/34/56/78'), TaglineIssue.contact);
      expect(TaglineRules.check('(06) 12 34 56 78'), TaglineIssue.contact);
      // Compté en points de code, comme le serveur : un drapeau en vaut 2.
      expect(TaglineRules.check('${'a' * 38}🇸🇳'), TaglineIssue.none);
      expect(TaglineRules.check('${'a' * 39}🇸🇳'), TaglineIssue.tooLong);
    });
  });

  group('VitrineRepository', () {
    late _MockDio dio;
    late VitrineRepository repo;

    setUp(() {
      dio = _MockDio();
      final client = _MockApiClient();
      when(() => client.dio).thenReturn(dio);
      repo = VitrineRepository(client);
    });

    test('get : lit la vitrine', () async {
      when(
        () => dio.get<dynamic>('/me/vitrine'),
      ).thenAnswer((_) async => _ok({'tagline': 'Bonjour'}));
      expect((await repo.get()).tagline, 'Bonjour');
    });

    test('get : 404 ou 405 = fonction absente du serveur', () async {
      for (final code in [404, 405]) {
        when(() => dio.get<dynamic>('/me/vitrine')).thenThrow(_status(code));
        expect(repo.get(), throwsA(isA<VitrineUnavailableException>()));
      }
    });

    test('setTagline : envoie la phrase, vide = null', () async {
      when(
        () => dio.put<dynamic>('/me/vitrine/tagline', data: any(named: 'data')),
      ).thenAnswer((_) async => _ok({'tagline': null}));
      await repo.setTagline('   ');
      verify(
        () => dio.put<dynamic>('/me/vitrine/tagline', data: {'tagline': null}),
      ).called(1);
    });
  });
}
