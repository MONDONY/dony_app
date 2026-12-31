import 'package:dony/core/error/app_exception.dart';
import 'package:dony/features/auth/data/models/phone_code_channel.dart';
import 'package:dony/features/auth/data/models/user_model.dart';
import 'package:equatable/equatable.dart';

abstract class AuthState extends Equatable {
  const AuthState();

  @override
  List<Object?> get props => [];
}

/// Aucun parcours d'authentification en cours.
///
/// N'a volontairement plus de champ : l'indicatif téléphonique y vivait, or cet
/// état est réémis nu à chaque échec, déconnexion ou changement de compte, ce
/// qui ramenait le pays choisi à la France sans geste de l'utilisateur. Il est
/// désormais porté par `DialCodeCubit`.
class AuthInitial extends AuthState {
  const AuthInitial();
}

class AuthLoading extends AuthState {
  const AuthLoading();
}

class AuthOtpSent extends AuthState {
  final String verificationId;
  final String phoneNumber;
  final int secondsLeft;

  /// Où l'utilisateur doit chercher son code.
  final PhoneCodeChannel channel;

  const AuthOtpSent({
    required this.verificationId,
    required this.phoneNumber,
    this.secondsLeft = 60,
    this.channel = PhoneCodeChannel.sms,
  });

  AuthOtpSent copyWith({int? secondsLeft}) => AuthOtpSent(
    verificationId: verificationId,
    phoneNumber: phoneNumber,
    secondsLeft: secondsLeft ?? this.secondsLeft,
    channel: channel,
  );

  @override
  List<Object?> get props => [
    verificationId,
    phoneNumber,
    secondsLeft,
    channel,
  ];
}

class AuthOtpVerified extends AuthState {
  final String phoneNumber;

  const AuthOtpVerified({required this.phoneNumber});

  @override
  List<Object?> get props => [phoneNumber];
}

class AuthAuthenticated extends AuthState {
  final UserModel user;

  const AuthAuthenticated(this.user);

  @override
  List<Object?> get props => [user];
}

class AuthNewAccountAuthenticated extends AuthAuthenticated {
  const AuthNewAccountAuthenticated(super.user);
}

class AuthError extends AuthState {
  final AppException error;

  const AuthError(this.error);

  @override
  List<Object?> get props => [error];
}

class AuthAccountDeleted extends AuthState {
  const AuthAccountDeleted();
}

/// L'utilisateur est toujours connecté Firebase mais l'app est verrouillée.
/// L'écran PIN doit s'afficher pour déverrouiller.
class AuthLocked extends AuthState {
  const AuthLocked();
}

/// Émis après une mise à jour de profil réussie.
/// Remplace temporairement AuthAuthenticated jusqu'au prochain check.
class AuthProfileUpdated extends AuthState {
  final UserModel user;

  const AuthProfileUpdated(this.user);

  @override
  List<Object?> get props => [user];
}

class AuthEmailOtpSent extends AuthState {
  final String email;
  final int secondsLeft;
  const AuthEmailOtpSent(this.email, {this.secondsLeft = 60});
  AuthEmailOtpSent copyWith({int? secondsLeft}) =>
      AuthEmailOtpSent(email, secondsLeft: secondsLeft ?? this.secondsLeft);
  @override
  List<Object?> get props => [email, secondsLeft];
}

class AuthEmailOtpVerified extends AuthState {
  final String email;
  const AuthEmailOtpVerified(this.email);
  @override
  List<Object?> get props => [email];
}

class AuthOAuthNewUser extends AuthState {
  final String email;
  const AuthOAuthNewUser(this.email);
  @override
  List<Object?> get props => [email];
}

/// Session Firebase anonyme ouverte avec succès.
///
/// Émis uniquement après un choix explicite de navigation sans compte (CTA
/// "Parcourir sans compte"), jamais au démarrage de l'application. Aucun
/// profil backend n'existe pour cette session : la navigation se limite à
/// l'accès public (recherche).
class AuthGuestSessionReady extends AuthState {
  const AuthGuestSessionReady();
}

/// Accès uniforme à l'utilisateur courant quel que soit l'état "connecté".
///
/// IMPORTANT : tester `state is AuthAuthenticated` rate [AuthProfileUpdated],
/// émis après une édition de profil / upload d'avatar. Tout code qui a besoin
/// de l'ID utilisateur (ex: détection « c'est mon trajet ») DOIT passer par
/// [currentUser]/[currentUserId] pour ne pas casser après une maj de profil.
extension AuthStateUser on AuthState {
  UserModel? get currentUser => switch (this) {
    AuthAuthenticated(:final user) => user,
    AuthProfileUpdated(:final user) => user,
    _ => null,
  };

  String? get currentUserId => currentUser?.id;
}
