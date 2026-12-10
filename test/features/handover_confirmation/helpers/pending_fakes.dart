import 'dart:async';

import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/core/services/media_service.dart';
import 'package:dony/features/external_parcels/data/models/external_parcel.dart';
import 'package:dony/features/external_parcels/data/repositories/external_parcel_repository.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_bloc.dart';
import 'package:dony/features/handover_confirmation/data/models/declaration_actions.dart';
import 'package:dony/features/handover_confirmation/data/models/declaration_result.dart';
import 'package:dony/features/handover_confirmation/data/models/pending_confirmation.dart';
import 'package:dony/features/handover_confirmation/data/repositories/handover_declaration_repository.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mocktail/mocktail.dart';

class MockHandoverDeclarationRepository extends Mock
    implements HandoverDeclarationRepository {}

class MockExternalParcelRepository extends Mock
    implements ExternalParcelRepository {}

class MockDonyMediaService extends Mock implements DonyMediaService {}

class MockAnalyticsService extends Mock implements AnalyticsService {}

/// Instant fixe des tests.
final kPendingNow = DateTime.utc(2026, 11, 28, 12);

/// Ligne de la liste « à confirmer » pour un test.
PendingConfirmation fakePending({
  String id = 'd1',
  PendingConfirmationKind kind = PendingConfirmationKind.confirmHandover,
  String? bidId,
  String announcementId = 'a1',
  String tripLabel = 'Paris → Dakar, 28 nov.',
  String counterpartName = 'Moussa D.',
  String parcelSummary = 'Vêtements · 5 kg',
  String? trackingNumber = 'YD-4F2K9',
  DateTime? declaredAt,
  DateTime? autoConfirmAt,
  String? declarationPhotoUrl,
  DateTime? snoozedUntil,
  DateTime? handoverDeadline,
  double? weightKg,
  String? contentCategory,
  String? counterpartAvatarUrl,
  String? arrivalCity,
  DateTime? arrivalDate,
  String? recipientName,
  String? deliveryPlace,
  String? paymentMethod,
}) => PendingConfirmation(
  declarationId: id,
  kind: kind,
  bidId: bidId ?? 'b-$id',
  announcementId: announcementId,
  tripLabel: tripLabel,
  counterpartName: counterpartName,
  parcelSummary: parcelSummary,
  trackingNumber: trackingNumber,
  declaredAt: declaredAt ?? DateTime.utc(2026, 11, 28, 9, 30),
  autoConfirmAt: autoConfirmAt,
  declarationPhotoUrl: declarationPhotoUrl,
  snoozedUntil: snoozedUntil,
  handoverDeadline: handoverDeadline,
  weightKg: weightKg,
  contentCategory: contentCategory,
  counterpartAvatarUrl: counterpartAvatarUrl,
  arrivalCity: arrivalCity,
  arrivalDate: arrivalDate,
  recipientName: recipientName,
  deliveryPlace: deliveryPlace,
  paymentMethod: paymentMethod,
);

/// Ligne « Avez-vous livré ce colis ? » d'un colis hors Yadony : ni
/// déclaration ni offre, un `externalParcelId`.
PendingConfirmation fakeExternalPending({
  String parcelId = 'e1',
  String announcementId = 'a1',
  String tripLabel = 'Paris → Dakar, 28 nov.',
  String counterpartName = 'Awa S.',
  String? recipientName = 'Fatou N.',
  String parcelSummary = 'Vêtements · 12 kg',
  String? trackingNumber = 'DON-HY-4F2K9',
  DateTime? snoozedUntil,
}) => PendingConfirmation(
  kind: PendingConfirmationKind.askExternalDelivery,
  externalParcelId: parcelId,
  announcementId: announcementId,
  tripLabel: tripLabel,
  counterpartName: counterpartName,
  recipientName: recipientName,
  parcelSummary: parcelSummary,
  trackingNumber: trackingNumber,
  snoozedUntil: snoozedUntil,
);

/// Colis hors Yadony rendu par `answerDelivery` des doubles.
final kExternalParcelOk = ExternalParcel(
  id: 'e1',
  announcementId: 'a1',
  trackingNumber: 'DON-HY-4F2K9',
  status: ExternalParcelStatus.delivered,
  weightKg: 12,
  contentCategory: 'VETEMENTS',
  photoUrl: null,
  senderName: 'Awa Sow',
  senderPhone: '+33612345678',
  recipientName: 'Fatou Ndiaye',
  recipientPhone: '+221771234567',
  createdAt: DateTime.utc(2026, 12, 6),
);

/// Réglages communs des doubles (`registerFallbackValue`, analytics muet).
void setUpPendingFakes() {
  registerFallbackValue(DeclareAction.handedOver);
  registerFallbackValue(RespondAction.confirm);
  registerFallbackValue(ImageSource.camera);
  registerFallbackValue(ExternalDeliveryAnswer.delivered);
}

void stubAnalytics(MockAnalyticsService analytics) {
  when(
    () => analytics.logEvent(any(), properties: any(named: 'properties')),
  ).thenAnswer((_) async {});
  when(
    () => analytics.logScreen(any(), properties: any(named: 'properties')),
  ).thenAnswer((_) async {});
}

/// Résultat d'une déclaration renvoyé par les doubles.
const kDeclarationOk = DeclarationResult(id: 'd1', status: 'CONFIRMED');

/// Bloc branché sur les doubles, interrupteur allumé.
PendingConfirmationBloc buildPendingBloc({
  required MockHandoverDeclarationRepository repository,
  required MockAnalyticsService analytics,
  MockDonyMediaService? media,
  MockExternalParcelRepository? externalRepository,
  Stream<Map<String, dynamic>>? pushes,
  bool live = true,
  Set<PendingConfirmationKind> supported = const {
    ...PendingConfirmationKind.values,
  },
  DateTime Function()? now,
}) => PendingConfirmationBloc(
  repository,
  media ?? MockDonyMediaService(),
  analytics,
  externalRepository ?? MockExternalParcelRepository(),
  foregroundPushes: pushes ?? const Stream.empty(),
  live: live,
  supported: supported,
  now: now ?? () => kPendingNow,
);

/// Programme la liste rendue par le dépôt.
void stubPending(
  MockHandoverDeclarationRepository repository,
  List<PendingConfirmation> items,
) => when(
  repository.fetchPending,
).thenAnswer((_) async => PendingFetchLoaded(items));

/// Programme des listes successives (une par lecture).
void stubPendingSequence(
  MockHandoverDeclarationRepository repository,
  List<List<PendingConfirmation>> lists,
) {
  var index = 0;
  when(repository.fetchPending).thenAnswer((_) async {
    final list = lists[index < lists.length ? index : lists.length - 1];
    index++;
    return PendingFetchLoaded(list);
  });
}

/// Laisse passer les tâches en attente (lectures, analytics).
Future<void> settle() => Future<void>.delayed(Duration.zero);

typedef PendingCompleter = Completer<PendingFetch>;
