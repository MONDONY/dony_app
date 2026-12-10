import 'package:dony/features/auth/data/models/user_model.dart';

/// Le compte est une société, au sens du back (`CompanyPolicy.isCompany`) :
/// GP Pro accordé, avec une raison sociale et un pays. Seule une société gère
/// des magasins et une équipe. Lu dans le profil déjà chargé : aucun appel.
bool isCompanyAccount(UserModel? user) =>
    user != null &&
    user.gpPro &&
    (user.businessName?.trim().isNotEmpty ?? false) &&
    (user.businessCountry?.trim().isNotEmpty ?? false);
