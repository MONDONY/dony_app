import 'package:dony/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:dony/features/auth/data/models/phone_code_channel.dart';
import 'package:dony/features/auth/data/models/user_model.dart';

class AuthRepository {
  final AuthRemoteDatasource _datasource;

  AuthRepository(this._datasource);

  Future<UserModel> register({required String phoneNumber}) =>
      _datasource.register(phoneNumber: phoneNumber);

  /// Rattache les données du visiteur au compte appelant. À appeler APRÈS la
  /// création du compte serveur : sans la ligne de l'appelant, l'endpoint
  /// répond 404.
  Future<void> claimGuestData(String guestIdToken) =>
      _datasource.claimGuestData(guestIdToken);

  Future<UserModel> getProfile() => _datasource.getProfile();

  Future<void> deleteAccount() => _datasource.deleteAccount();

  Future<UserModel> updateProfile({
    String? firstName,
    String? lastName,
    String? city,
    String? phoneNumber,
    String? bio,
    List<String>? languages,
  }) => _datasource.updateProfile(
    firstName: firstName,
    lastName: lastName,
    city: city,
    phoneNumber: phoneNumber,
    bio: bio,
    languages: languages,
  );

  Future<UserModel> uploadAvatar(String filePath) =>
      _datasource.uploadAvatar(filePath);

  Future<void> sendEmailOtp(String email) => _datasource.sendEmailOtp(email);

  Future<String> verifyEmailOtp(String email, String code) =>
      _datasource.verifyEmailOtp(email, code);

  Future<AttachResult> attachEmail({
    required String email,
    required String code,
  }) => _datasource.attachEmail(email: email, code: code);

  Future<UserModel> registerWithEmail({required String email}) =>
      _datasource.registerWithEmail(email: email);

  Future<PhoneCodeChannel> sendPhoneOtp(String phoneNumber) =>
      _datasource.sendPhoneOtp(phoneNumber);

  Future<String> verifyPhoneOtp(String phoneNumber, String code) =>
      _datasource.verifyPhoneOtp(phoneNumber, code);

  Future<AttachResult> attachPhone({
    required String phoneNumber,
    required String code,
  }) => _datasource.attachPhone(phoneNumber: phoneNumber, code: code);

  Future<UserModel> declarePhone(String e164) => _datasource.declarePhone(e164);

  Future<void> markOnboardingSeen() => _datasource.markOnboardingSeen();
}
