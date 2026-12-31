import 'package:dony/core/currency/supported_currency.dart';
import 'package:dony/features/matching/data/models/transport_mode.dart';
import 'package:dony/features/package_request/data/models/package_request.dart';
import 'package:dony/features/package_request/data/models/parcel_size.dart';
import 'package:dony/features/package_request/data/models/payment_method.dart';
import 'package:dony/features/package_request/data/models/trip_city_gap.dart';
import 'package:equatable/equatable.dart';

enum FormSubmissionStatus { idle, submitting, success, error }

/// Erreur de soumission connue de l'app elle-même (pas du serveur) — l'état
/// ne porte alors aucun texte, seule cette valeur, dans le champ dédié
/// [PackageRequestFormState.formError] : l'écran choisit sa traduction
/// (`l10n.requestBudgetRequired`). Distinct de [PackageRequestFormState
/// .error], réservé à l'exception serveur typée.
enum PackageRequestFormError { budgetRequired }

/// Moyens de paiement d'une nouvelle demande d'envoi : espèces et carte
/// cochées au départ. Plus l'expéditeur en accepte, plus de voyageurs peuvent
/// lui répondre. La devise filtre ensuite ce qu'elle ne permet pas.
const Set<PaymentMethod> kDefaultPackageRequestPaymentMethods = {
  PaymentMethod.stripe,
  PaymentMethod.cash,
};

class PackageRequestFormState extends Equatable {
  const PackageRequestFormState({
    this.currentStep = 0,
    this.departureCity,
    this.arrivalCity,
    this.countries = kNoCityCountries,
    this.desiredDate,
    this.dateToleranceDays,
    this.transportMode,
    this.weightKg,
    this.parcelSize,
    this.categories = const [],
    this.description,
    this.targetPriceEur,
    this.photoUrl,
    this.pickupNeighborhood,
    this.deliveryNeighborhood,
    this.negotiable = true,
    this.acceptedPaymentMethods = kDefaultPackageRequestPaymentMethods,
    this.totalBudgetEur,
    this.promoCode,
    this.submissionStatus = FormSubmissionStatus.idle,
    this.errorMessage,
    this.error,
    this.formError,
    this.draftLimitMessage,
    this.createdRequest,
    this.editingRequestId,
    this.currency,
    this.commissionGridId,
    this.draftRevision = 0,
    this.parcelValue,
    this.parcelValueCurrency,
    this.customsRiskAcknowledged = false,
  });

  final int currentStep;
  final String? departureCity;
  final String? arrivalCity;

  /// Pays choisis avec les deux villes, remplacés ensemble à l'étape 1.
  final CityCountries countries;
  final DateTime? desiredDate;
  final int? dateToleranceDays;
  final TransportMode? transportMode;
  final double? weightKg;
  final ParcelSize? parcelSize;

  /// Catégories de colis sélectionnées (libellés libres, comme une annonce).
  final List<String> categories;

  final String? description;
  final double? targetPriceEur;
  final String? photoUrl;
  final String? pickupNeighborhood;
  final String? deliveryNeighborhood;
  final bool negotiable;

  /// Espèces et carte cochées au départ ([kDefaultPackageRequestPaymentMethods]).
  final Set<PaymentMethod> acceptedPaymentMethods;
  final double? totalBudgetEur;

  /// Code promo saisi à la publication (brut) — appliqué automatiquement au
  /// paiement, jamais resaisi plus tard (cf. AcceptOfferBottomSheet).
  final String? promoCode;
  final FormSubmissionStatus submissionStatus;
  final String? errorMessage;

  /// L'exception typée de la dernière soumission échouée. C'est elle, et non
  /// [errorMessage], qu'il faut donner au présenteur d'erreurs : un texte nu
  /// y est reclassé en erreur réseau, et un 422 du serveur (budget hors
  /// bornes, données invalides) s'affichait « Erreur réseau ».
  final Object? error;

  /// Erreur de soumission connue de l'app elle-même (pas du serveur) — voir
  /// [PackageRequestFormError]. Jamais mêlée à [error] (réservé au serveur).
  final PackageRequestFormError? formError;
  final String? draftLimitMessage;
  final PackageRequest? createdRequest;

  /// Non-null en mode édition : id de la demande modifiée (sinon création).
  final String? editingRequestId;

  /// Devise choisie pour cette demande. `null` tant que l'écran ne l'a pas
  /// encore initialisée (repli sur la devise du portefeuille côté serveur).
  final SupportedCurrency? currency;

  /// Grille de commission figée de la demande éditée
  /// ([PackageRequest.commissionGridId]) : le back recalcule le net d'un
  /// nouveau budget sur elle. `null` en création (grille en vigueur).
  final String? commissionGridId;

  /// Incrémenté à chaque reprise d'un brouillon local : l'écran recrée alors
  /// les étapes, qui ne relisent l'état du bloc qu'à leur `initState`.
  final int draftRevision;

  /// Valeur estimée du colis saisie à l'étape 2 (yadony-back #810), dans
  /// [parcelValueCurrency]. `null` tant qu'elle n'est pas saisie.
  final double? parcelValue;

  /// Devise de [parcelValue], fixée à l'étape 2 : elle ne suit pas un
  /// changement de devise du budget ([currency]) à l'étape 3, le back stocke
  /// les deux séparément.
  final SupportedCurrency? parcelValueCurrency;

  /// Case « risque de saisie douanière » cochée, pour un colis de plus de
  /// 500 € (équivalent). `false` sous le seuil.
  final bool customsRiskAcknowledged;

  bool get isEditing => editingRequestId != null;

  static bool _keeps(String? next, String? current) =>
      next == null || next == current;

  PackageRequestFormState copyWith({
    int? currentStep,
    String? departureCity,
    String? arrivalCity,
    CityCountries? countries,
    DateTime? desiredDate,
    int? dateToleranceDays,
    // Même pattern que clearTotalBudgetEur : la date est facultative et doit
    // pouvoir être retirée. Efface aussi la souplesse, qui n'a pas de sens
    // sans date.
    bool clearDesiredDate = false,
    TransportMode? transportMode,
    double? weightKg,
    ParcelSize? parcelSize,
    List<String>? categories,
    String? description,
    double? targetPriceEur,
    String? photoUrl,
    String? pickupNeighborhood,
    String? deliveryNeighborhood,
    bool? negotiable,
    Set<PaymentMethod>? acceptedPaymentMethods,
    double? totalBudgetEur,
    // Le pattern `champ ?? this.champ` ne peut pas ramener un nullable à
    // null (un budget effacé retomberait sur l'ancien) — ce flag porte
    // l'intention explicite d'effacement pour ce seul champ.
    bool clearTotalBudgetEur = false,
    String? promoCode,
    bool clearPromoCode = false,
    FormSubmissionStatus? submissionStatus,
    String? errorMessage,
    Object? error,
    PackageRequestFormError? formError,
    // Même pattern que clearTotalBudgetEur : une erreur affichée une fois
    // doit pouvoir être effacée avant une nouvelle tentative de soumission,
    // pas seulement remplacée par une autre valeur non nulle.
    bool clearFormError = false,
    String? draftLimitMessage,
    // Même pattern que clearTotalBudgetEur : un message de limite affiché
    // une fois doit pouvoir être effacé, pas seulement remplacé.
    bool clearDraftLimitMessage = false,
    PackageRequest? createdRequest,
    String? editingRequestId,
    SupportedCurrency? currency,
    String? commissionGridId,
    int? draftRevision,
    double? parcelValue,
    // Même pattern que clearTotalBudgetEur : une valeur effacée doit pouvoir
    // revenir à null, pas retomber sur l'ancienne.
    bool clearParcelValue = false,
    SupportedCurrency? parcelValueCurrency,
    bool? customsRiskAcknowledged,
  }) => PackageRequestFormState(
    currentStep: currentStep ?? this.currentStep,
    departureCity: departureCity ?? this.departureCity,
    arrivalCity: arrivalCity ?? this.arrivalCity,
    // Un pays va avec sa ville : une ville changée sans lui (assistant IA)
    // l'efface, le serveur le déduira.
    countries:
        countries ??
        (
          departure: _keeps(departureCity, this.departureCity)
              ? this.countries.departure
              : null,
          arrival: _keeps(arrivalCity, this.arrivalCity)
              ? this.countries.arrival
              : null,
        ),
    desiredDate: clearDesiredDate ? null : desiredDate ?? this.desiredDate,
    dateToleranceDays: clearDesiredDate
        ? null
        : dateToleranceDays ?? this.dateToleranceDays,
    transportMode: transportMode ?? this.transportMode,
    weightKg: weightKg ?? this.weightKg,
    parcelSize: parcelSize ?? this.parcelSize,
    categories: categories ?? this.categories,
    description: description ?? this.description,
    targetPriceEur: targetPriceEur ?? this.targetPriceEur,
    photoUrl: photoUrl ?? this.photoUrl,
    pickupNeighborhood: pickupNeighborhood ?? this.pickupNeighborhood,
    deliveryNeighborhood: deliveryNeighborhood ?? this.deliveryNeighborhood,
    negotiable: negotiable ?? this.negotiable,
    acceptedPaymentMethods:
        acceptedPaymentMethods ?? this.acceptedPaymentMethods,
    totalBudgetEur: clearTotalBudgetEur
        ? null
        : (totalBudgetEur ?? this.totalBudgetEur),
    promoCode: clearPromoCode ? null : (promoCode ?? this.promoCode),
    submissionStatus: submissionStatus ?? this.submissionStatus,
    errorMessage: errorMessage ?? this.errorMessage,
    error: error ?? this.error,
    formError: clearFormError ? null : (formError ?? this.formError),
    draftLimitMessage: clearDraftLimitMessage
        ? null
        : (draftLimitMessage ?? this.draftLimitMessage),
    createdRequest: createdRequest ?? this.createdRequest,
    editingRequestId: editingRequestId ?? this.editingRequestId,
    currency: currency ?? this.currency,
    commissionGridId: commissionGridId ?? this.commissionGridId,
    draftRevision: draftRevision ?? this.draftRevision,
    parcelValue: clearParcelValue ? null : (parcelValue ?? this.parcelValue),
    parcelValueCurrency: parcelValueCurrency ?? this.parcelValueCurrency,
    customsRiskAcknowledged:
        customsRiskAcknowledged ?? this.customsRiskAcknowledged,
  );

  @override
  List<Object?> get props => [
    currentStep,
    departureCity,
    arrivalCity,
    countries,
    desiredDate,
    dateToleranceDays,
    transportMode,
    weightKg,
    parcelSize,
    categories,
    description,
    targetPriceEur,
    photoUrl,
    pickupNeighborhood,
    deliveryNeighborhood,
    negotiable,
    acceptedPaymentMethods,
    totalBudgetEur,
    promoCode,
    submissionStatus,
    errorMessage,
    error,
    formError,
    draftLimitMessage,
    createdRequest,
    editingRequestId,
    currency,
    commissionGridId,
    draftRevision,
    parcelValue,
    parcelValueCurrency,
    customsRiskAcknowledged,
  ];
}
