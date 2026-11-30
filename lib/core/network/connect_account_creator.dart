import 'package:dio/dio.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/network/api_client.dart';

/// Code du 422 que le back rend quand le pays du voyageur (États-Unis,
/// Canada) exige un account token Stripe que l'appel n'a pas fourni. Un 422
/// n'est jamais rapporté à Sentry : ce signal attendu ne fait pas de bruit.
const kAccountTokenRequiredCode = 'account-token-required';

/// Code synthétique d'un échec de création du token chez Stripe. Jamais de
/// détail Stripe dans l'erreur : le corps de la réponse peut contenir des
/// données personnelles.
const kStripeAccountTokenFailedCode = 'stripe-account-token-failed';

const _kDraftPath = '/payments/connect/account-token-draft';
const _kAccountPath = '/payments/connect/account';
const _kStripeApiBaseUrl = 'https://api.stripe.com';
const _kStripeAccountTokensPath = '/v2/core/account_tokens';

const _kStripePublishableKey = String.fromEnvironment('STRIPE_PUBLISHABLE_KEY');

/// Ce que le back demande de mettre dans le token : l'e-mail de contact, le
/// type d'entité et, pour un particulier, le nom vérifié. Le back reste seul
/// juge de ces valeurs (garde KYC, e-mail frais, nom d'identité vérifiée) ;
/// l'app ne fait que les transmettre à Stripe.
class ConnectAccountDraft {
  const ConnectAccountDraft({
    required this.tokenRequired,
    this.stripeApiVersion,
    this.contactEmail,
    this.entityType,
    this.givenName,
    this.surname,
  });

  factory ConnectAccountDraft.fromJson(Map<String, dynamic> json) {
    String? text(String key) {
      final value = json[key];
      return value is String && value.trim().isNotEmpty ? value.trim() : null;
    }

    return ConnectAccountDraft(
      tokenRequired: json['tokenRequired'] == true,
      stripeApiVersion: text('stripeApiVersion'),
      contactEmail: text('contactEmail'),
      entityType: text('entityType'),
      givenName: text('givenName'),
      surname: text('surname'),
    );
  }

  final bool tokenRequired;
  final String? stripeApiVersion;
  final String? contactEmail;
  final String? entityType;
  final String? givenName;
  final String? surname;

  /// Corps JSON de `POST /v2/core/account_tokens`. Les champs absents sont
  /// omis : un `individual` vide serait refusé par Stripe, et un compte pro
  /// n'est jamais prérempli (l'identité vérifiée est celle de la personne,
  /// pas de la société).
  Map<String, Object?> toTokenBody() {
    final identity = <String, Object?>{};
    if (entityType != null) identity['entity_type'] = entityType;
    if (entityType != 'company' && (givenName != null || surname != null)) {
      identity['individual'] = <String, Object?>{
        'given_name': ?givenName,
        'surname': ?surname,
      };
    }
    return <String, Object?>{
      'contact_email': ?contactEmail,
      if (identity.isNotEmpty) 'identity': identity,
    };
  }
}

/// Crée un account token Stripe v2 directement depuis l'appareil.
///
/// En production Stripe refuse un token créé avec la clé secrète
/// (`token_must_be_created_with_publishable_key`) : l'identité du voyageur doit
/// aller de son téléphone à Stripe sans passer par nos serveurs.
///
/// Le client Dio est volontairement nu, sans l'intercepteur d'authentification
/// Yadony ni ceux de Sentry, de journal ou de métriques : le corps de la
/// requête (e-mail, nom), la clé et le token n'ont aucune raison d'être
/// journalisés, ni rapportés.
class StripeAccountTokenClient {
  StripeAccountTokenClient({Dio? dio, String? publishableKey})
    : _dio = dio ?? _bareDio(),
      _publishableKey = publishableKey ?? _kStripePublishableKey;

  final Dio _dio;
  final String _publishableKey;

  static Dio _bareDio() => Dio(
    BaseOptions(
      baseUrl: _kStripeApiBaseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 30),
      contentType: Headers.jsonContentType,
    ),
  );

  /// Rend l'identifiant du token. Toute erreur sort en [AppException] sans
  /// détail de Stripe.
  Future<String> create(ConnectAccountDraft draft) async {
    if (!_publishableKey.startsWith('pk_')) {
      throw const NetworkException(
        'Stripe publishable key missing', // i18n-ignore : code synthétique, jamais affiché tel quel (ErrorCatalog)
        code: kStripeAccountTokenFailedCode,
      );
    }
    try {
      final response = await _dio.post<Object?>(
        _kStripeAccountTokensPath,
        data: draft.toTokenBody(),
        options: Options(
          headers: {
            'Authorization': 'Bearer $_publishableKey',
            'Stripe-Version': ?draft.stripeApiVersion,
          },
        ),
      );
      final data = response.data;
      final id = data is Map ? data['id'] : null;
      if (id is String && id.isNotEmpty) return id;
    } on DioException catch (e, stack) {
      Error.throwWithStackTrace(_mapFailure(e), stack);
    }
    throw const NetworkException(
      'Stripe account token response unreadable', // i18n-ignore : code synthétique, jamais affiché tel quel (ErrorCatalog)
      code: kStripeAccountTokenFailedCode,
    );
  }

  static AppException _mapFailure(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return const TimeoutException();
      case DioExceptionType.connectionError:
        return const OfflineException();
      default:
        return const NetworkException(
          'Stripe account token request failed', // i18n-ignore : code synthétique, jamais affiché tel quel (ErrorCatalog)
          code: kStripeAccountTokenFailedCode,
        );
    }
  }
}

/// Création du compte Stripe Connect du voyageur, point unique des deux
/// parcours d'onboarding (écran Connect et écran de versements).
///
/// Le premier appel se fait sans token, comme avant : un compte déjà créé,
/// ou un pays où le compte n'en exige pas, ne coûte aucun aller-retour de
/// plus. Seul le 422 `account-token-required` (États-Unis, Canada) déclenche
/// le chemin du token : brouillon du back, token chez Stripe avec la clé
/// publiable, puis nouvel appel portant `accountToken`.
class ConnectAccountCreator {
  ConnectAccountCreator(this._client, {StripeAccountTokenClient? tokens})
    : _tokens = tokens ?? StripeAccountTokenClient();

  final ApiClient _client;
  final StripeAccountTokenClient _tokens;

  Future<Map<String, dynamic>> create() async {
    try {
      return await _post();
    } on DioException catch (e, stack) {
      if (unwrapDioError(e).code != kAccountTokenRequiredCode) rethrow;
      final draft = await _fetchDraft();
      if (draft == null || !draft.tokenRequired) {
        Error.throwWithStackTrace(e, stack);
      }
      final token = await _tokens.create(draft);
      return _post(accountToken: token);
    }
  }

  Future<Map<String, dynamic>> _post({String? accountToken}) async {
    final response = accountToken == null
        ? await _client.dio.post(_kAccountPath)
        : await _client.dio.post(
            _kAccountPath,
            data: {'accountToken': accountToken},
          );
    return response.data as Map<String, dynamic>;
  }

  /// `null` quand le back ne connaît pas encore la route (404/405) : l'échec
  /// d'origine est alors rendu tel quel.
  Future<ConnectAccountDraft?> _fetchDraft() async {
    try {
      final response = await _client.dio.get(
        _kDraftPath,
        options: Options(extra: {ApiClient.skipErrorReportKey: true}),
      );
      return ConnectAccountDraft.fromJson(
        response.data as Map<String, dynamic>,
      );
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      if (status == 404 || status == 405) return null;
      rethrow;
    }
  }
}
