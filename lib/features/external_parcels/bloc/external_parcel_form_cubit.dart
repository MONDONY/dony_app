import 'dart:async';

import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/phone/phone_country.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/core/services/media_service.dart';
import 'package:dony/features/external_parcels/data/models/external_parcel.dart';
import 'package:dony/features/external_parcels/data/models/external_parcel_draft.dart';
import 'package:dony/features/external_parcels/data/repositories/external_parcel_repository.dart';
import 'package:dony/features/recipients/data/phone_validation.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

part 'external_parcel_form_state.dart';

/// Plus petit poids accepté par le serveur (`@DecimalMin("0.1")`).
const kExternalParcelMinKg = 0.1;

/// Poids au-delà duquel le serveur refuse (quatre chiffres avant la virgule).
const kExternalParcelMaxKg = 10000.0;

/// Longueur maximale de la nature du colis (`@Size(max = 40)` côté serveur).
const kExternalParcelMaxCategoryLength = 40;

/// Paramètres de [ExternalParcelFormCubit] pour l'injection (`getIt(param1:)`).
class ExternalParcelFormArgs {
  const ExternalParcelFormArgs(this.announcementId, {this.defaultCountry});

  final String announcementId;

  /// Pays d'indicatif proposé aux deux téléphones : celui du compte.
  final PhoneCountry? defaultCountry;
}

/// Formulaire « Nouveau colis » du voyageur : photo (envoyée dès le choix),
/// poids, nature, expéditeur et destinataire. Tous les champs sont
/// obligatoires, aucun prix.
///
/// Le bouton d'enregistrement reste actif : à l'appui, un champ manquant donne
/// une erreur sous ce champ ([ExternalParcelFormState.fieldErrors]) et aucun
/// appel n'est fait. Un refus du serveur garde toute la saisie.
class ExternalParcelFormCubit extends Cubit<ExternalParcelFormState> {
  ExternalParcelFormCubit(
    this._repository,
    this._media,
    this._analytics, {
    required this.announcementId,
    PhoneCountry? defaultCountry,
  }) : super(
         ExternalParcelFormState(
           senderCountry: defaultCountry ?? kDefaultPhoneCountry,
           recipientCountry: defaultCountry ?? kDefaultPhoneCountry,
         ),
       );

  final ExternalParcelRepository _repository;
  final DonyMediaService _media;
  final AnalyticsService _analytics;
  final String announcementId;

  /// Numéro de la dernière photo choisie : la réponse d'un envoi plus ancien
  /// est ignorée.
  int _photoTicket = 0;

  /// Choisit la photo ([source] : appareil ou galerie) puis l'envoie aussitôt.
  /// Un choix annulé ne change rien.
  Future<void> pickPhoto(ImageSource source) async {
    final XFile? file;
    try {
      file = await _media.pick(source: source);
    } on MediaFileTooLargeException {
      _photoError(ExternalParcelFieldError.tooLarge);
      return;
    } catch (_) {
      // Fichier qui n'est pas une image, ou sélecteur du système en échec.
      _photoError(ExternalParcelFieldError.invalid);
      return;
    }
    if (file == null || isClosed) return;

    final ticket = ++_photoTicket;
    emit(
      state.copyWith(
        photo: ExternalParcelPhoto(path: file.path, uploading: true),
        fieldErrors: _without(ExternalParcelField.photo),
      ),
    );
    try {
      final key = await _repository.uploadPhoto(announcementId, file.path);
      if (isClosed || ticket != _photoTicket) return;
      emit(
        state.copyWith(
          photo: ExternalParcelPhoto(path: file.path, key: key),
        ),
      );
    } on AppException catch (e) {
      _logFailure(e, stage: 'photo');
      if (isClosed || ticket != _photoTicket) return;
      emit(
        state.copyWith(
          clearPhoto: true,
          fieldErrors: {
            ...state.fieldErrors,
            ExternalParcelField.photo: ExternalParcelFieldError.uploadFailed,
          },
        ),
      );
    }
  }

  void weightChanged(String value) => emit(
    state.copyWith(
      weight: value,
      fieldErrors: _without(ExternalParcelField.weight),
    ),
  );

  void categoryChanged(String? value) {
    final category = value?.trim() ?? '';
    emit(
      category.isEmpty
          ? state.copyWith(
              clearCategory: true,
              fieldErrors: _without(ExternalParcelField.category),
            )
          : state.copyWith(
              category: category,
              fieldErrors: _without(ExternalParcelField.category),
            ),
    );
  }

  void senderNameChanged(String value) => emit(
    state.copyWith(
      senderName: value,
      fieldErrors: _without(ExternalParcelField.senderName),
    ),
  );

  void recipientNameChanged(String value) => emit(
    state.copyWith(
      recipientName: value,
      fieldErrors: _without(ExternalParcelField.recipientName),
    ),
  );

  /// Numéro de l'expéditeur : [dialCode] est l'indicatif choisi, [local] la
  /// saisie sans l'indicatif.
  void senderPhoneChanged(String dialCode, String local) => emit(
    state.copyWith(
      senderCountry: _countryFor(dialCode, state.senderCountry),
      senderLocal: local,
      fieldErrors: _without(ExternalParcelField.senderPhone),
    ),
  );

  void recipientPhoneChanged(String dialCode, String local) => emit(
    state.copyWith(
      recipientCountry: _countryFor(dialCode, state.recipientCountry),
      recipientLocal: local,
      fieldErrors: _without(ExternalParcelField.recipientPhone),
    ),
  );

  /// Pays de l'indicatif de l'expéditeur choisi dans le sélecteur.
  void senderCountrySelected(PhoneCountry country) => emit(
    state.copyWith(
      senderCountry: country,
      fieldErrors: _without(ExternalParcelField.senderPhone),
    ),
  );

  void recipientCountrySelected(PhoneCountry country) => emit(
    state.copyWith(
      recipientCountry: country,
      fieldErrors: _without(ExternalParcelField.recipientPhone),
    ),
  );

  /// Enregistre le colis. Champs manquants ou faux : erreurs sous chaque champ,
  /// aucun appel. Un seul envoi à la fois, et un seul colis par formulaire :
  /// un appui pendant l'envoi, ou après l'enregistrement (la feuille de
  /// partage est ouverte), n'en crée pas un second.
  Future<void> submit() async {
    if (state.submitting || state.created != null || isClosed) return;
    final errors = _validate();
    if (errors.isNotEmpty) {
      emit(
        state.copyWith(
          fieldErrors: errors,
          errorVersion: state.errorVersion + 1,
          clearError: true,
        ),
      );
      return;
    }

    emit(
      state.copyWith(
        submitting: true,
        fieldErrors: const {},
        clearRemainingKg: true,
        clearError: true,
      ),
    );
    final weightKg = _parseWeight(state.weight)!;
    try {
      final parcel = await _repository.create(
        announcementId,
        ExternalParcelDraft(
          photoKey: state.photo!.key!,
          weightKg: weightKg,
          contentCategory: state.category!.trim(),
          senderName: state.senderName.trim(),
          senderPhone: _e164(state.senderCountry, state.senderLocal),
          recipientName: state.recipientName.trim(),
          recipientPhone: _e164(state.recipientCountry, state.recipientLocal),
        ),
      );
      unawaited(
        _analytics.logEvent(
          AnalyticsEvents.externalParcelCreated,
          properties: {'weight_bucket': _weightBucket(weightKg)},
        ),
      );
      if (isClosed) return;
      emit(state.copyWith(submitting: false, created: parcel));
    } on AppException catch (e) {
      _logFailure(e, stage: 'create');
      if (isClosed) return;
      emit(_refused(e));
    }
  }

  /// État après un refus du serveur : un champ désigné quand le code le dit,
  /// sinon une erreur globale. La saisie et la photo sont toujours gardées
  /// (sauf une clé de photo refusée, à renvoyer).
  ExternalParcelFormState _refused(AppException e) {
    // Chaque refus par champ fait avancer `errorVersion` : l'écran défile vers
    // le champ concerné.
    final base = state.copyWith(
      submitting: false,
      errorVersion: state.errorVersion + 1,
    );
    if (e is ValidationException) {
      switch (e.code) {
        case 'weight-exceeds-capacity':
          return base.copyWith(
            fieldErrors: {
              ExternalParcelField.weight:
                  ExternalParcelFieldError.exceedsCapacity,
            },
            remainingKg: _remainingKg(e.extensions),
          );
        case 'invalid-phone':
          return base.copyWith(
            fieldErrors: {
              ExternalParcelField.senderPhone: ExternalParcelFieldError.invalid,
              ExternalParcelField.recipientPhone:
                  ExternalParcelFieldError.invalid,
            },
          );
        case 'invalid-content-category':
          return base.copyWith(
            fieldErrors: {
              ExternalParcelField.category: ExternalParcelFieldError.invalid,
            },
          );
        case 'invalid-photo-key':
          return base.copyWith(
            clearPhoto: true,
            fieldErrors: {
              ExternalParcelField.photo: ExternalParcelFieldError.invalid,
            },
          );
      }
    }
    return state.copyWith(submitting: false, error: e);
  }

  static double? _remainingKg(Map<String, Object?>? extensions) {
    final raw = extensions?['remainingKg'];
    final value = raw is num ? raw.toDouble() : double.tryParse('$raw');
    return value != null && value.isFinite ? value : null;
  }

  Map<ExternalParcelField, String> _validate() {
    final errors = <ExternalParcelField, String>{};
    final photo = state.photo;
    if (photo == null) {
      errors[ExternalParcelField.photo] = ExternalParcelFieldError.required;
    } else if (photo.uploading || photo.key == null) {
      errors[ExternalParcelField.photo] = ExternalParcelFieldError.uploading;
    }
    final weight = state.weight.trim();
    if (weight.isEmpty) {
      errors[ExternalParcelField.weight] = ExternalParcelFieldError.required;
    } else if (_parseWeight(weight) == null) {
      errors[ExternalParcelField.weight] = ExternalParcelFieldError.invalid;
    }
    final category = (state.category ?? '').trim();
    if (category.isEmpty) {
      errors[ExternalParcelField.category] = ExternalParcelFieldError.required;
    } else if (category.length > kExternalParcelMaxCategoryLength) {
      errors[ExternalParcelField.category] = ExternalParcelFieldError.invalid;
    }
    if (state.senderName.trim().isEmpty) {
      errors[ExternalParcelField.senderName] =
          ExternalParcelFieldError.required;
    }
    final senderPhone = _phoneError(state.senderCountry, state.senderLocal);
    if (senderPhone != null) {
      errors[ExternalParcelField.senderPhone] = senderPhone;
    }
    if (state.recipientName.trim().isEmpty) {
      errors[ExternalParcelField.recipientName] =
          ExternalParcelFieldError.required;
    }
    final recipientPhone = _phoneError(
      state.recipientCountry,
      state.recipientLocal,
    );
    if (recipientPhone != null) {
      errors[ExternalParcelField.recipientPhone] = recipientPhone;
    }
    return errors;
  }

  static String? _phoneError(PhoneCountry country, String local) {
    if (local.replaceAll(RegExp(r'[\s\-().+]'), '').isEmpty) {
      return ExternalParcelFieldError.required;
    }
    return kRecipientPhoneE164.hasMatch(_e164(country, local))
        ? null
        : ExternalParcelFieldError.invalid;
  }

  static String _e164(PhoneCountry country, String local) =>
      toE164(country.dialCode, local);

  /// Poids saisi (virgule ou point), arrondi au centième comme le serveur ;
  /// `null` quand il n'est pas un nombre accepté.
  static double? _parseWeight(String raw) {
    final value = double.tryParse(raw.trim().replaceAll(',', '.'));
    if (value == null || !value.isFinite) return null;
    final rounded = (value * 100).round() / 100;
    if (rounded < kExternalParcelMinKg || rounded >= kExternalParcelMaxKg) {
      return null;
    }
    return rounded;
  }

  static String _weightBucket(double kg) {
    if (kg < 5) return '<5';
    if (kg < 10) return '5-10';
    if (kg < 20) return '10-20';
    return '20+';
  }

  /// Pays d'un indicatif donné : le pays déjà choisi s'il porte cet indicatif
  /// (le Canada et les États-Unis partagent `+1`), sinon le premier qui le
  /// porte.
  static PhoneCountry _countryFor(String dialCode, PhoneCountry current) {
    if (current.dialCode == dialCode) return current;
    return phoneCountryFor(dialCode) ?? current;
  }

  Map<ExternalParcelField, String> _without(ExternalParcelField field) =>
      {...state.fieldErrors}..remove(field);

  void _photoError(String reason) {
    if (isClosed) return;
    emit(
      state.copyWith(
        fieldErrors: {...state.fieldErrors, ExternalParcelField.photo: reason},
      ),
    );
  }

  void _logFailure(AppException e, {required String stage}) {
    unawaited(
      _analytics.logEvent(
        AnalyticsEvents.externalParcelCreateFailed,
        properties: {'error_code': e.code ?? 'unknown', 'stage': stage},
      ),
    );
  }
}
