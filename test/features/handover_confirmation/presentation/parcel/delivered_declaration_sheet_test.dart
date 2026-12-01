import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/features/handover_confirmation/bloc/parcel_declaration_cubit.dart';
import 'package:dony/features/handover_confirmation/bloc/parcel_declaration_state.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_bloc.dart';
import 'package:dony/features/handover_confirmation/presentation/parcel/delivered_declaration_sheet.dart';
import 'package:dony/features/matching/data/models/address_data.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/bid_fakes.dart';
import '../../helpers/gate_harness.dart';

class _MockParcelDeclarationCubit extends Mock
    implements ParcelDeclarationCubit {}

void main() {
  late _MockParcelDeclarationCubit cubit;

  setUpAll(loadAppFonts);

  setUp(() {
    cubit = _MockParcelDeclarationCubit();
    when(() => cubit.stream).thenAnswer((_) => const Stream.empty());
    when(() => cubit.close()).thenAnswer((_) async {});
    when(() => cubit.declareDelivered(any())).thenAnswer((_) async {});
  });

  Future<void> open(
    WidgetTester tester, {
    ParcelDeclarationState state = const ParcelDeclarationState(),
    Locale locale = AppL10n.fr,
  }) async {
    when(() => cubit.state).thenReturn(state);
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final bid = fakeBid(
      status: 'ARRIVED',
      recipientName: 'Fatou N.',
      deliveryAddress: const AddressData(
        label: 'Aéroport de Dakar',
        lat: 0,
        lng: 0,
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: BlocProvider<ParcelDeclarationCubit>.value(
          value: cubit,
          child: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => DeliveredDeclarationSheet.show(context, bid),
                child: const Text('ouvrir'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('ouvrir'));
    await tester.pumpAndSettle();
  }

  testWidgets('bouton_dans_le_pied_collant', (tester) async {
    await open(tester);
    final l = lookupAppLocalizations(AppL10n.fr);
    expect(find.text('Pour Fatou N.'), findsOneWidget);
    expect(find.text('Aéroport de Dakar'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(DeliveredSheetBody),
        matching: find.byType(DonyButton),
      ),
      findsNothing,
    );
    await tester.tap(find.text(l.pendingAskDeliveryYes));
    verify(() => cubit.declareDelivered('b1')).called(1);
  });

  testWidgets('photo en échec : « Envoyer sans photo »', (tester) async {
    await open(
      tester,
      state: const ParcelDeclarationState(
        status: ParcelDeclarationStatus.failure,
        photoPath: '/tmp/absent.jpg',
        error: StorageException('x', code: kDeliveryPhotoFailedCode),
      ),
    );
    final l = lookupAppLocalizations(AppL10n.fr);
    await tester.tap(find.text(l.pendingSendWithoutPhoto));
    verify(() => cubit.removeDeliveryPhoto()).called(1);
    verify(() => cubit.declareDelivered('b1')).called(1);
  });

  for (final locale in [AppL10n.fr, AppL10n.en]) {
    testWidgets('libellés sur une ligne à 360 dp (${locale.languageCode})', (
      tester,
    ) async {
      await open(
        tester,
        locale: locale,
        state: const ParcelDeclarationState(
          status: ParcelDeclarationStatus.failure,
          photoPath: '/tmp/absent.jpg',
          error: StorageException('x', code: kDeliveryPhotoFailedCode),
        ),
      );
      expectLabelsFit(tester);
    });
  }
}
