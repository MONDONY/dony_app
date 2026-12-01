// Signaler un problème au guichet (maquette 13, spec §9).
import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/core/services/media_service.dart';
import 'package:dony/features/incident_report/data/datasources/incident_report_remote_datasource.dart';
import 'package:dony/features/store_work/bloc/parcel_issue_cubit.dart';
import 'package:dony/features/tracking/data/tracking_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mocktail/mocktail.dart';

class _MockTracking extends Mock implements TrackingRepository {}

class _MockPhotos extends Mock implements IncidentReportRemoteDatasource {}

class _MockMedia extends Mock implements DonyMediaService {}

class _MockAnalytics extends Mock implements AnalyticsService {}

void main() {
  late _MockTracking tracking;
  late _MockPhotos photos;
  late _MockMedia media;
  late _MockAnalytics analytics;

  setUpAll(() => registerFallbackValue(ImageSource.camera));

  setUp(() {
    tracking = _MockTracking();
    photos = _MockPhotos();
    media = _MockMedia();
    analytics = _MockAnalytics();
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((_) async {});
    when(
      () => tracking.parcelIssue(
        bidId: any(named: 'bidId'),
        reason: any(named: 'reason'),
        photoKey: any(named: 'photoKey'),
        side: any(named: 'side'),
      ),
    ).thenAnswer((_) async => true);
  });

  ParcelIssueCubit build({ParcelIssueSide side = ParcelIssueSide.arrival}) =>
      ParcelIssueCubit(
        tracking,
        photos,
        media,
        analytics,
        ParcelIssueArgs(bidId: 'bid-1', side: side),
      );

  blocTest<ParcelIssueCubit, ParcelIssueState>(
    'sans motif : « Envoyer » ne part pas',
    build: build,
    act: (c) => c.submit(),
    verify: (c) {
      expect(c.state.canSubmit, isFalse);
      verifyNever(
        () => tracking.parcelIssue(
          bidId: any(named: 'bidId'),
          reason: any(named: 'reason'),
          photoKey: any(named: 'photoKey'),
          side: any(named: 'side'),
        ),
      );
    },
  );

  blocTest<ParcelIssueCubit, ParcelIssueState>(
    'parcel_issue_sends_reason_side_and_photo_key',
    setUp: () {
      when(
        () => media.pick(source: ImageSource.camera),
      ).thenAnswer((_) async => XFile('/tmp/colis.jpg'));
      when(
        () => photos.uploadPhoto('/tmp/colis.jpg'),
      ).thenAnswer((_) async => 'reports/u/colis.jpg');
    },
    build: build,
    act: (c) async {
      c.selectReason(ParcelIssueReason.damaged);
      await c.takePhoto();
      await c.submit();
    },
    verify: (c) {
      expect(c.state.status, ParcelIssueStatus.sent);
      verify(
        () => tracking.parcelIssue(
          bidId: 'bid-1',
          reason: 'PARCEL_DAMAGED',
          photoKey: 'reports/u/colis.jpg',
          side: 'ARRIVAL',
        ),
      ).called(1);
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.storeParcelIssueReported,
          properties: {
            'reason': 'PARCEL_DAMAGED',
            'side': 'ARRIVAL',
            'has_photo': true,
            'already_reported': false,
          },
        ),
      ).called(1);
    },
  );

  blocTest<ParcelIssueCubit, ParcelIssueState>(
    'sans photo, côté départ : photoKey absente, side DEPARTURE',
    build: () => build(side: ParcelIssueSide.departure),
    act: (c) async {
      c.selectReason(ParcelIssueReason.missing);
      await c.submit();
    },
    verify: (_) {
      verify(
        () => tracking.parcelIssue(
          bidId: 'bid-1',
          reason: 'PARCEL_MISSING',
          side: 'DEPARTURE',
        ),
      ).called(1);
      verifyNever(() => photos.uploadPhoto(any()));
    },
  );

  blocTest<ParcelIssueCubit, ParcelIssueState>(
    'même signalement déjà ouvert (200) : alreadyReported, pas « sent »',
    setUp: () => when(
      () => tracking.parcelIssue(
        bidId: any(named: 'bidId'),
        reason: any(named: 'reason'),
        photoKey: any(named: 'photoKey'),
        side: any(named: 'side'),
      ),
    ).thenAnswer((_) async => false),
    build: build,
    act: (c) async {
      c.selectReason(ParcelIssueReason.opened);
      await c.submit();
    },
    verify: (c) => expect(c.state.status, ParcelIssueStatus.alreadyReported),
  );

  blocTest<ParcelIssueCubit, ParcelIssueState>(
    'refus du back : failure, événement d’échec avec error_code',
    setUp: () => when(
      () => tracking.parcelIssue(
        bidId: any(named: 'bidId'),
        reason: any(named: 'reason'),
        photoKey: any(named: 'photoKey'),
        side: any(named: 'side'),
      ),
    ).thenThrow(const ForbiddenException('x', 'wrong-store')),
    build: build,
    act: (c) async {
      c.selectReason(ParcelIssueReason.wrongParcel);
      await c.submit();
    },
    verify: (c) {
      expect(c.state.status, ParcelIssueStatus.failure);
      expect(c.state.canSubmit, isTrue);
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.storeParcelIssueFailed,
          properties: {'reason': 'WRONG_PARCEL', 'error_code': 'wrong-store'},
        ),
      ).called(1);
    },
  );

  blocTest<ParcelIssueCubit, ParcelIssueState>(
    'photo illisible : photoFailed, le signalement reste possible',
    setUp: () => when(
      () => media.pick(source: ImageSource.camera),
    ).thenThrow(Exception('camera')),
    build: build,
    act: (c) async {
      c.selectReason(ParcelIssueReason.damaged);
      await c.takePhoto();
    },
    verify: (c) {
      expect(c.state.photoFailed, isTrue);
      expect(c.state.canSubmit, isTrue);
    },
  );
}
