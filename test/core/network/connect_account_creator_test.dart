import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/network/api_client.dart';
import 'package:dony/core/network/connect_account_creator.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockApiClient extends Mock implements ApiClient {}

class _MockDio extends Mock implements Dio {}

/// Adaptateur qui enregistre la requête faite à Stripe et rend une réponse
/// préparée, sans réseau.
class _StripeAdapter implements HttpClientAdapter {
  _StripeAdapter(this.respond);

  final Future<ResponseBody> Function(RequestOptions options) respond;
  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    requests.add(options);
    return respond(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _json(int status, Object body) => ResponseBody.fromString(
  jsonEncode(body),
  status,
  headers: {
    Headers.contentTypeHeader: [Headers.jsonContentType],
  },
);

Response<dynamic> _ok(Object data, String path) => Response(
  data: data,
  statusCode: 200,
  requestOptions: RequestOptions(path: path),
);

DioException _apiError(
  String path,
  int status,
  AppException error, {
  String method = 'POST',
}) => DioException(
  requestOptions: RequestOptions(path: path, method: method),
  response: Response(
    requestOptions: RequestOptions(path: path),
    statusCode: status,
  ),
  type: DioExceptionType.badResponse,
  error: error,
);

const _accountPath = '/payments/connect/account';
const _draftPath = '/payments/connect/account-token-draft';

const _tokenRequired = ValidationException(
  'x', // i18n-ignore : texte de test
  code: kAccountTokenRequiredCode,
);

const _draftJson = {
  'tokenRequired': true,
  'stripeApiVersion': '2026-09-30.preview',
  'contactEmail': 'ada@example.com',
  'entityType': 'individual',
  'givenName': 'Ada',
  'surname': 'Lovelace',
};

void main() {
  late _MockApiClient api;
  late _MockDio dio;
  late _StripeAdapter stripe;
  late ConnectAccountCreator creator;

  void stubDraft(Object response) {
    when(() => dio.get(_draftPath, options: any(named: 'options'))).thenAnswer((
      _,
    ) async {
      if (response is DioException) throw response;
      return _ok(response, _draftPath);
    });
  }

  ConnectAccountCreator buildCreator({
    Future<ResponseBody> Function(RequestOptions)? stripeResponse,
    String key = 'pk_live_abc',
  }) {
    stripe = _StripeAdapter(
      stripeResponse ?? (_) async => _json(200, {'id': 'acct_tok_123'}),
    );
    final stripeDio = Dio(BaseOptions(baseUrl: 'https://api.stripe.com'))
      ..httpClientAdapter = stripe;
    return ConnectAccountCreator(
      api,
      tokens: StripeAccountTokenClient(dio: stripeDio, publishableKey: key),
    );
  }

  setUp(() {
    api = _MockApiClient();
    dio = _MockDio();
    when(() => api.dio).thenReturn(dio);
    creator = buildCreator();
  });

  group('sans token (France, compte existant)', () {
    test('un seul POST sans corps, ni brouillon ni appel à Stripe', () async {
      when(() => dio.post(_accountPath)).thenAnswer(
        (_) async => _ok({'stripeAccountId': 'acct_1'}, _accountPath),
      );

      final json = await creator.create();

      expect(json['stripeAccountId'], 'acct_1');
      verify(() => dio.post(_accountPath)).called(1);
      verifyNever(() => dio.get(any(), options: any(named: 'options')));
      expect(stripe.requests, isEmpty);
    });

    test('une autre erreur du POST est rendue sans brouillon', () async {
      final error = _apiError(
        _accountPath,
        500,
        const ServerException('boom', 'stripe-account-creation-failed'),
      );
      when(() => dio.post(_accountPath)).thenThrow(error);

      await expectLater(creator.create(), throwsA(same(error)));

      verifyNever(() => dio.get(any(), options: any(named: 'options')));
      expect(stripe.requests, isEmpty);
    });
  });

  group('États-Unis et Canada : account-token-required', () {
    late DioException first;

    setUp(() {
      first = _apiError(_accountPath, 422, _tokenRequired);
      when(() => dio.post(_accountPath)).thenThrow(first);
    });

    test(
      'brouillon, token chez Stripe avec la clé publiable, POST avec le token',
      () async {
        stubDraft(_draftJson);
        when(
          () => dio.post(_accountPath, data: {'accountToken': 'acct_tok_123'}),
        ).thenAnswer(
          (_) async => _ok({'stripeAccountId': 'acct_us_1'}, _accountPath),
        );

        final json = await creator.create();

        expect(json['stripeAccountId'], 'acct_us_1');
        verify(
          () => dio.post(_accountPath, data: {'accountToken': 'acct_tok_123'}),
        ).called(1);

        final request = stripe.requests.single;
        expect(request.method, 'POST');
        expect(
          request.uri.toString(),
          'https://api.stripe.com/v2/core/account_tokens',
        );
        expect(request.headers['Authorization'], 'Bearer pk_live_abc');
        expect(request.headers['Stripe-Version'], '2026-09-30.preview');
        expect(request.contentType, startsWith(Headers.jsonContentType));
        expect(request.data, {
          'contact_email': 'ada@example.com',
          'identity': {
            'entity_type': 'individual',
            'individual': {'given_name': 'Ada', 'surname': 'Lovelace'},
          },
        });
      },
    );

    test(
      'le brouillon n\'est pas rapporté à Sentry s\'il échoue en 404',
      () async {
        stubDraft(
          _apiError(_draftPath, 404, const NotFoundException(), method: 'GET'),
        );

        await expectLater(creator.create(), throwsA(same(first)));

        final options =
            verify(
                  () => dio.get(
                    _draftPath,
                    options: captureAny(named: 'options'),
                  ),
                ).captured.single
                as Options;
        expect(options.extra?[ApiClient.skipErrorReportKey], isTrue);
        expect(stripe.requests, isEmpty);
      },
    );

    test(
      'brouillon en 405 (route absente) : l\'échec d\'origine est rendu',
      () async {
        stubDraft(
          _apiError(
            _draftPath,
            405,
            const NetworkException('x', code: '405'), // i18n-ignore
            method: 'GET',
          ),
        );

        await expectLater(creator.create(), throwsA(same(first)));

        expect(stripe.requests, isEmpty);
      },
    );

    test('brouillon refusé en 422 contact-email-required : cette erreur, '
        'plus précise, est rendue', () async {
      final draftError = _apiError(
        _draftPath,
        422,
        const ValidationException(
          'x', // i18n-ignore
          code: 'contact-email-required',
        ),
        method: 'GET',
      );
      stubDraft(draftError);

      await expectLater(creator.create(), throwsA(same(draftError)));

      expect(stripe.requests, isEmpty);
    });

    test(
      'tokenRequired faux : l\'échec d\'origine est rendu, pas de token',
      () async {
        stubDraft({'tokenRequired': false});

        await expectLater(creator.create(), throwsA(same(first)));

        expect(stripe.requests, isEmpty);
      },
    );

    test('compte pro : jamais de nom dans le token', () async {
      stubDraft({..._draftJson, 'entityType': 'company'});
      when(
        () => dio.post(_accountPath, data: {'accountToken': 'acct_tok_123'}),
      ).thenAnswer((_) async => _ok({'stripeAccountId': 'a'}, _accountPath));

      await creator.create();

      expect(stripe.requests.single.data, {
        'contact_email': 'ada@example.com',
        'identity': {'entity_type': 'company'},
      });
    });

    test(
      'sans version d\'API dans le brouillon : pas d\'en-tête Stripe-Version',
      () async {
        stubDraft({..._draftJson, 'stripeApiVersion': null});
        when(
          () => dio.post(_accountPath, data: {'accountToken': 'acct_tok_123'}),
        ).thenAnswer((_) async => _ok({'stripeAccountId': 'a'}, _accountPath));

        await creator.create();

        expect(
          stripe.requests.single.headers.containsKey('Stripe-Version'),
          isFalse,
        );
      },
    );

    test('Stripe refuse le token : erreur générique sans donnée personnelle, '
        'aucun second POST', () async {
      creator = buildCreator(
        stripeResponse: (_) async => _json(400, {
          'error': {
            'message': 'Invalid email ada@example.com for Ada Lovelace',
          },
        }),
      );
      stubDraft(_draftJson);

      final error = await creator.create().then<Object>(
        (_) => fail('devait échouer'),
        onError: (Object e) => e,
      );

      expect(error, isA<NetworkException>());
      final app = error as AppException;
      expect(app.code, kStripeAccountTokenFailedCode);
      expect(app.toString(), isNot(contains('ada@example.com')));
      expect(app.toString(), isNot(contains('Lovelace')));
      verify(() => dio.post(_accountPath)).called(1);
      verifyNever(
        () => dio.post(_accountPath, data: {'accountToken': 'acct_tok_123'}),
      );
    });

    test('Stripe ne répond pas à temps : TimeoutException', () async {
      creator = buildCreator(
        stripeResponse: (o) => Future.error(
          DioException(
            requestOptions: o,
            type: DioExceptionType.receiveTimeout,
          ),
        ),
      );
      stubDraft(_draftJson);

      await expectLater(creator.create(), throwsA(isA<TimeoutException>()));
    });

    test('pas de connexion vers Stripe : OfflineException', () async {
      creator = buildCreator(
        stripeResponse: (o) => Future.error(
          DioException(
            requestOptions: o,
            type: DioExceptionType.connectionError,
          ),
        ),
      );
      stubDraft(_draftJson);

      await expectLater(creator.create(), throwsA(isA<OfflineException>()));
    });

    test('réponse Stripe sans identifiant : erreur générique', () async {
      creator = buildCreator(stripeResponse: (_) async => _json(200, {}));
      stubDraft(_draftJson);

      await expectLater(
        creator.create(),
        throwsA(
          isA<NetworkException>().having(
            (e) => e.code,
            'code',
            kStripeAccountTokenFailedCode,
          ),
        ),
      );
    });

    test(
      'clé publiable absente ou mal formée : aucun appel à Stripe',
      () async {
        creator = buildCreator(key: '');
        stubDraft(_draftJson);

        await expectLater(
          creator.create(),
          throwsA(
            isA<NetworkException>().having(
              (e) => e.code,
              'code',
              kStripeAccountTokenFailedCode,
            ),
          ),
        );
        expect(stripe.requests, isEmpty);
      },
    );

    test(
      'le serveur redemande un token après le token : pas de boucle',
      () async {
        stubDraft(_draftJson);
        final second = _apiError(_accountPath, 422, _tokenRequired);
        when(
          () => dio.post(_accountPath, data: {'accountToken': 'acct_tok_123'}),
        ).thenThrow(second);

        await expectLater(creator.create(), throwsA(same(second)));

        verify(
          () => dio.post(_accountPath, data: {'accountToken': 'acct_tok_123'}),
        ).called(1);
        expect(stripe.requests, hasLength(1));
      },
    );

    test(
      'le serveur refuse le compte après le token : 422 rendu tel quel',
      () async {
        stubDraft(_draftJson);
        final rejected = _apiError(
          _accountPath,
          422,
          const ValidationException(
            'x', // i18n-ignore
            code: 'stripe-account-creation-rejected',
          ),
        );
        when(
          () => dio.post(_accountPath, data: {'accountToken': 'acct_tok_123'}),
        ).thenThrow(rejected);

        await expectLater(creator.create(), throwsA(same(rejected)));
      },
    );
  });

  group('ConnectAccountDraft', () {
    test('fromJson : valeurs vides ou absentes deviennent null', () {
      final draft = ConnectAccountDraft.fromJson({
        'tokenRequired': true,
        'contactEmail': '  ',
        'givenName': 3,
      });

      expect(draft.tokenRequired, isTrue);
      expect(draft.contactEmail, isNull);
      expect(draft.givenName, isNull);
      expect(draft.stripeApiVersion, isNull);
    });

    test('fromJson : tokenRequired absent vaut faux', () {
      expect(ConnectAccountDraft.fromJson({}).tokenRequired, isFalse);
    });

    test('toTokenBody : un nom seul suffit, rien d\'autre n\'est inventé', () {
      final draft = ConnectAccountDraft.fromJson({
        'tokenRequired': true,
        'entityType': 'individual',
        'surname': 'Lovelace',
      });

      expect(draft.toTokenBody(), {
        'identity': {
          'entity_type': 'individual',
          'individual': {'surname': 'Lovelace'},
        },
      });
    });

    test('toTokenBody : brouillon vide, corps vide', () {
      expect(ConnectAccountDraft.fromJson({}).toTokenBody(), isEmpty);
    });
  });
}
