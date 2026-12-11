import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/data/models/trip_form_draft.dart';
import 'package:dony/features/matching/presentation/screens/create_trip_screen.dart';
import 'package:dony/features/matching/presentation/screens/create_trip_wizard/trip_wizard_route.dart';
import 'package:dony/features/package_request/bloc/negotiation_bloc.dart';
import 'package:dony/features/package_request/data/models/locked_trip_context.dart';
import 'package:dony/features/trip_templates/data/models/trip_template.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _FakeAnnouncement extends Mock implements AnnouncementModel {}

class _FakeLockContext extends Mock implements LockedTripContext {}

class _FakeNegotiationBloc extends Mock implements NegotiationBloc {}

class _FakeTemplate extends Mock implements TripTemplate {}

class _FakeDraft extends Mock implements TripFormDraft {}

void main() {
  test('sans arguments, le parcours en étapes suit le drapeau', () {
    expect(shouldUseTripWizard(null, useWizard: true), isTrue);
    expect(shouldUseTripWizard(null, useWizard: false), isFalse);
    expect(
      shouldUseTripWizard(const CreateTripArgs(), useWizard: true),
      isTrue,
    );
  });

  test('control : jamais le parcours en étapes', () {
    expect(
      shouldUseTripWizard(const CreateTripArgs(), useWizard: false),
      isFalse,
    );
  });

  test('edit, locked and negotiation args never use wizard', () {
    expect(
      shouldUseTripWizard(
        CreateTripArgs(announcement: _FakeAnnouncement()),
        useWizard: true,
      ),
      isFalse,
    );
    expect(
      shouldUseTripWizard(
        CreateTripArgs(lockContext: _FakeLockContext()),
        useWizard: true,
      ),
      isFalse,
    );
    expect(
      shouldUseTripWizard(
        const CreateTripArgs(lockCorridorAndDate: true),
        useWizard: true,
      ),
      isFalse,
    );
    expect(
      shouldUseTripWizard(
        CreateTripArgs(negotiationBloc: _FakeNegotiationBloc()),
        useWizard: true,
      ),
      isFalse,
    );
  });

  test('template and resumeDraft use wizard when enabled', () {
    expect(
      shouldUseTripWizard(
        CreateTripArgs(template: _FakeTemplate()),
        useWizard: true,
      ),
      isTrue,
    );
    expect(
      shouldUseTripWizard(
        CreateTripArgs(resumeDraft: _FakeDraft()),
        useWizard: true,
      ),
      isTrue,
    );
    expect(
      shouldUseTripWizard(
        const CreateTripArgs(fromKycGate: true),
        useWizard: true,
      ),
      isTrue,
    );
  });

  test('création simple : seule ouverture concernée par le test', () {
    expect(isSimpleTripCreation(null), isTrue);
    expect(isSimpleTripCreation(const CreateTripArgs()), isTrue);
    expect(
      isSimpleTripCreation(CreateTripArgs(announcement: _FakeAnnouncement())),
      isFalse,
    );
  });
}
