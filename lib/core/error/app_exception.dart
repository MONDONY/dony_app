import 'package:dio/dio.dart' show DioException, DioExceptionType;
import 'package:equatable/equatable.dart';

/// Extracts an [AppException] stored inside a [DioException.error] by the
/// auth interceptor, or wraps any other error in the most accurate subtype.
AppException unwrapDioError(Object e) {
  if (e is AppException) return e;
  if (e is DioException) {
    final inner = e.error;
    if (inner is AppException) return inner;
    // Erreurs qui n'ont pas traversé la conversion de l'intercepteur : rejet
    // en onRequest (OfflineFastFailInterceptor, sans interface réseau) ou
    // DioException construite à la main. Le reste arrive déjà converti.
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return const TimeoutException();
      case DioExceptionType.connectionError:
        return const OfflineException();
      case DioExceptionType.cancel:
        // Jamais affiché PAR ErrorCatalog : ErrorCatalog.lookup résout
        // 'CANCELLED' via son propre texte localisé (errorCancelledMessage),
        // sans jamais lire AppException.message. Un écran qui affiche
        // directement `e.toString()`/`e.message` sans passer par
        // ErrorPresenter/ErrorCatalog reste hors de cette garantie (suivi
        // distinct, cf. relecture finale du lot J).
        return const NetworkException(
          'Requête annulée', // i18n-ignore
          code: 'CANCELLED',
        );
      default:
        // Jamais affiché PAR ErrorCatalog : NetworkException tombe sur
        // _networkGeneric dans ErrorCatalog (_byType), qui ignore
        // error.message. Voir la remarque ci-dessus pour un écran qui
        // contournerait ErrorCatalog.
        return NetworkException(e.message ?? 'Erreur réseau'); // i18n-ignore
    }
  }
  return NetworkException(e.toString());
}

/// Base type for all errors raised inside the app. Always carries:
/// - [message] : raw detail (often the back-end's `detail` field, in EN/FR).
/// - [code]    : business code from the back-end ProblemDetail (`deletion-impossible`,
///               `code-expired`, …) OR a synthetic code for transport errors
///               (`OFFLINE`, `TIMEOUT`, `SERVER_ERROR`, …).
///
/// UI must NEVER display [message] directly — use `ErrorPresenter.show()`,
/// which resolves the code through `ErrorCatalog` and falls back gracefully.
abstract class AppException extends Equatable implements Exception {
  const AppException(this.message, {this.code});

  final String message;
  final String? code;

  @override
  List<Object?> get props => [message, code];

  @override
  String toString() => 'AppException($code): $message';
}

class NetworkException extends AppException {
  const NetworkException(super.message, {super.code});
}

class TimeoutException extends AppException {
  // Jamais affiché PAR ErrorCatalog : ErrorCatalog.lookup résout 'TIMEOUT'
  // via errorTimeoutMessage, sans jamais lire AppException.message. Un écran
  // qui affiche directement `e.toString()`/`e.message` reste hors de cette
  // garantie (suivi distinct, cf. relecture finale du lot J).
  const TimeoutException([super.message = 'Délai dépassé']) // i18n-ignore
    : super(code: 'TIMEOUT');
}

class OfflineException extends AppException {
  // Jamais affiché PAR ErrorCatalog : ErrorCatalog.lookup résout 'OFFLINE'
  // via errorOfflineMessage, sans jamais lire AppException.message. Même
  // remarque que TimeoutException pour un écran qui contournerait
  // ErrorCatalog.
  const OfflineException([super.message = 'Pas de connexion']) // i18n-ignore
    : super(code: 'OFFLINE');
}

class UnauthorizedException extends AppException {
  const UnauthorizedException([super.message = 'Unauthorized', String? apiCode])
    : super(code: apiCode ?? 'UNAUTHORIZED');
}

class ForbiddenException extends AppException {
  const ForbiddenException([
    super.message = 'Forbidden',
    String? apiCode,
    this.extensions,
  ]) : super(code: apiCode ?? 'FORBIDDEN');

  /// Corps ProblemDetail complet (propriétés posées par le back à côté de
  /// `code`, comme `expectedStoreName` de `wrong-store`). Hors de [props] :
  /// deux refus de même code restent égaux.
  final Map<String, Object?>? extensions;
}

class NotFoundException extends AppException {
  // Jamais affiché PAR ErrorCatalog : ErrorCatalog._byType retombe sur
  // _notFoundGeneric (errorNotFoundMessage), sans jamais lire ce champ. Un
  // écran qui contournerait ErrorCatalog reste hors de cette garantie.
  const NotFoundException({
    String message = 'Ressource introuvable', // i18n-ignore
    String? apiCode,
    this.resourceType,
    this.extensions,
  }) : super(message, code: apiCode ?? 'NOT_FOUND');

  final String? resourceType;

  /// Corps ProblemDetail complet (`type` surtout : `user-not-found` d'un
  /// identifiant inconnu se distingue d'une route absente). `null` sans corps.
  final Map<String, Object?>? extensions;

  @override
  List<Object?> get props => [message, code, resourceType, extensions];
}

class ValidationException extends AppException {
  const ValidationException(
    super.message, {
    super.code,
    this.errors,
    this.extensions,
  });

  final Map<String, List<String>>? errors;

  /// Membres d'extension du ProblemDetail RFC 7807 (propriétés posées par le
  /// back à côté de `code`), par exemple `minPricePerKg` et `currency` de
  /// `bid-below-min-price`. `null` quand la réponse n'en porte pas.
  final Map<String, Object?>? extensions;

  @override
  List<Object?> get props => [message, code, errors, extensions];
}

class ConflictException extends AppException {
  const ConflictException(super.message, {super.code, this.extensions});

  /// Corps ProblemDetail complet (`type`, propriétés posées par le back comme
  /// `suggestions` ou `nextChangeAt`). `null` quand la réponse n'en porte pas.
  final Map<String, Object?>? extensions;

  @override
  List<Object?> get props => [message, code, extensions];
}

class RateLimitException extends AppException {
  // Jamais affiché PAR ErrorCatalog : ErrorCatalog.lookup résout
  // 'RATE_LIMITED' via errorRateLimitedMessage, sans jamais lire ce champ. Un
  // écran qui contournerait ErrorCatalog reste hors de cette garantie.
  //
  // [apiCode] garde le code métier du back (`photo-upload-quota-exceeded`,
  // `tracking-photo-limit-reached`...) ; [code] reste 'RATE_LIMITED'.
  const RateLimitException([
    super.message = 'Trop de tentatives', // i18n-ignore
    this.apiCode,
    this.retryAfterSeconds,
  ]) : super(code: 'RATE_LIMITED');

  final String? apiCode;

  /// Délai avant de pouvoir réessayer (`retryAfterSeconds` du ProblemDetail,
  /// sinon en-tête `Retry-After`). `null` quand le serveur ne le donne pas.
  final int? retryAfterSeconds;

  @override
  List<Object?> get props => [message, code, apiCode, retryAfterSeconds];
}

class ServerException extends AppException {
  const ServerException([super.message = 'Server error', String? apiCode])
    : super(code: apiCode ?? 'SERVER_ERROR');
}

/// 502, 503, 504 ou API injoignable alors que l'appareil a du réseau :
/// redémarrage ou déploiement en cours (FLUTTER-J1). Rejouable plus tard,
/// jamais un refus définitif pour la file hors-ligne.
class ServiceUnavailableException extends ServerException {
  const ServiceUnavailableException([
    String message = 'Service unavailable', // i18n-ignore
    String? apiCode,
    this.extensions,
  ]) : super(message, apiCode ?? 'SERVICE_UNAVAILABLE');

  /// Membres d'extension du ProblemDetail RFC 7807 (propriétés posées par le
  /// back à côté de `code`), par exemple `reason` et `callingCode` de
  /// `sms-otp-disabled`. `null` quand la réponse n'en porte pas.
  final Map<String, Object?>? extensions;

  @override
  List<Object?> get props => [message, code, extensions];
}

/// Code du 503 du back quand le code SMS ne peut pas partir.
const smsOtpDisabledErrorCode = 'sms-otp-disabled';

/// Vrai quand l'envoi du code SMS a été refusé parce que le pays du numéro est
/// bloqué (les SMS n'y arrivent pas) : le signal pour proposer d'enregistrer le
/// numéro sans le vérifier. Faux pour toute autre cause (SMS coupés, numéro
/// réservé aux inscrits), et avec un back qui ne précise pas la raison.
bool isSmsCountryBlocked(Object? error) =>
    error is ServiceUnavailableException &&
    error.code == smsOtpDisabledErrorCode &&
    error.extensions?['reason'] == 'country-blocked';

class StorageException extends AppException {
  const StorageException(super.message, {super.code});
}
