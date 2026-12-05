import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/features/content_categories/data/content_category_model.dart';
import 'package:dony/features/content_categories/data/content_category_repository.dart';
import 'package:dony/features/matching/bloc/bid_bloc.dart';
import 'package:dony/features/matching/bloc/bid_event.dart';
import 'package:dony/features/matching/bloc/bid_photo_upload.dart';
import 'package:dony/features/matching/bloc/bid_photos_cubit.dart';
import 'package:dony/features/matching/bloc/bid_state.dart';
import 'package:dony/features/matching/bloc/create_bid_missing_fields.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/presentation/widgets/create_bid/wizard/create_bid_nav_bar.dart';
import 'package:dony/features/matching/presentation/widgets/create_bid_bottom_sheet.dart';
import 'package:dony/features/payments/bloc/payment_bloc.dart';
import 'package:dony/features/payments/wallet/bloc/wallet_bloc.dart';
import 'package:dony/features/recipients/bloc/recipient_bloc.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/app_fonts.dart';
import '../../../../helpers/error_reporting_test_doubles.dart';
import 'create_bid_wizard_test_helpers.dart';

/// Libellés des boutons du parcours « Faire une demande » à 360 × 780, en
/// français et en anglais, avec les vraies polices : chaque bouton de la
/// barre du bas (écrans 1 et 2) et du récapitulatif (carte, espèces) garde la
/// hauteur qu'il a avec « OK », et son libellé tient sur une ligne à la taille
/// du thème (le `FittedBox` de `DonyButton` ne l'a pas réduit).

class _MockBidBloc extends MockBloc<BidEvent, BidState> implements BidBloc {}

class _MockPaymentBloc extends MockBloc<PaymentEvent, PaymentState>
    implements PaymentBloc {}

class _MockWalletBloc extends MockBloc<WalletEvent, WalletState>
    implements WalletBloc {}

class _MockBidPhotosCubit extends MockCubit<List<BidPhotoUpload>>
    implements BidPhotosCubit {}

class _MockRecipientBloc extends MockBloc<RecipientEvent, RecipientState>
    implements RecipientBloc {}

class _FakeBidEvent extends Fake implements BidEvent {}

class _FakeRecipientEvent extends Fake implements RecipientEvent {}

class _FakeContentCategoryRepository implements IContentCategoryRepository {
  @override
  Future<List<ContentCategory>> getCategories() async => fallbackCatalog;
}

AnnouncementModel _announcement() => AnnouncementModel(
  id: 'ann-1',
  travelerId: 'trav-1',
  departureCity: 'Paris',
  arrivalCity: 'Dakar',
  departureDate: DateTime(2026, 12, 20),
  availableKg: 40,
  totalKg: 40,
  // Total à quatre chiffres : le libellé « Payer 1 234,56 € » le plus long.
  pricePerKg: 38,
  status: 'ACTIVE',
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
  acceptedContentTypes: const ['Vêtements', 'Chaussures'],
  acceptedPaymentMethods: const {
    BidPaymentMethod.stripe,
    BidPaymentMethod.cash,
  },
);

void main() {
  setUpAll(() async {
    await initializeDateFormatting('fr');
    await initializeDateFormatting('en');
    await loadAppFonts();
    registerFallbackValue(_FakeBidEvent());
    registerFallbackValue(_FakeRecipientEvent());
  });

  setUp(() {
    registerNoopErrorReporting();
    DonySnackbar.clearDedup();

    final bidBloc = _MockBidBloc();
    when(() => bidBloc.state).thenReturn(BidInitial());
    when(() => bidBloc.stream).thenAnswer((_) => const Stream.empty());
    when(() => bidBloc.close()).thenAnswer((_) async {});

    final paymentBloc = _MockPaymentBloc();
    when(() => paymentBloc.state).thenReturn(const PaymentInitial());
    when(() => paymentBloc.stream).thenAnswer((_) => const Stream.empty());
    when(() => paymentBloc.close()).thenAnswer((_) async {});

    final walletBloc = _MockWalletBloc();
    when(() => walletBloc.state).thenReturn(WalletInitial());
    when(() => walletBloc.stream).thenAnswer((_) => const Stream.empty());
    when(() => walletBloc.close()).thenAnswer((_) async {});

    final photosCubit = _MockBidPhotosCubit();
    when(() => photosCubit.stream).thenAnswer((_) => const Stream.empty());
    when(() => photosCubit.close()).thenAnswer((_) async {});
    stubReadyPhoto(photosCubit);

    final recipientBloc = _MockRecipientBloc();
    when(() => recipientBloc.state).thenReturn(const RecipientState());
    when(() => recipientBloc.stream).thenAnswer((_) => const Stream.empty());
    when(() => recipientBloc.close()).thenAnswer((_) async {});

    void register<T extends Object>(T Function() factory) {
      if (getIt.isRegistered<T>()) getIt.unregister<T>();
      getIt.registerFactory<T>(factory);
    }

    register<BidBloc>(() => bidBloc);
    register<PaymentBloc>(() => paymentBloc);
    register<WalletBloc>(() => walletBloc);
    register<BidPhotosCubit>(() => photosCubit);
    register<RecipientBloc>(() => recipientBloc);
    register<IContentCategoryRepository>(_FakeContentCategoryRepository.new);
  });

  tearDown(() {
    void unregister<T extends Object>() {
      if (getIt.isRegistered<T>()) getIt.unregister<T>();
    }

    unregister<BidBloc>();
    unregister<PaymentBloc>();
    unregister<WalletBloc>();
    unregister<BidPhotosCubit>();
    unregister<RecipientBloc>();
    unregister<IContentCategoryRepository>();
  });

  Widget app(Locale locale, Widget home) => MaterialApp(
    theme: AppTheme.light(),
    locale: locale,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: home,
  );

  Future<void> setViewport(WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
  }

  /// Référence : le même bouton (variante, aplat), libellé « OK », en pleine
  /// largeur à 360 dp. Renvoie sa hauteur et celle d'une ligne de libellé.
  Future<({double button, double line})> reference(
    WidgetTester tester,
    Locale locale,
    DonyButton like,
  ) async {
    await tester.pumpWidget(
      app(
        locale,
        Scaffold(
          body: Center(
            child: DonyButton(
              key: const Key('ref'),
              label: 'OK',
              onPressed: () {},
              variant: like.variant,
              flat: like.flat,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final ref = find.byKey(const Key('ref'));
    return (
      button: tester.getSize(ref).height,
      line: tester
          .getRect(find.descendant(of: ref, matching: find.text('OK')))
          .height,
    );
  }

  /// Boutons à vérifier sur l'écran affiché : leur widget, sans le pomper de
  /// nouveau (la référence remplace l'arbre).
  List<DonyButton> buttonsOnScreen(WidgetTester tester) {
    final nav = find.descendant(
      of: find.byType(CreateBidNavBar),
      matching: find.byType(DonyButton),
    );
    return [
      ...tester.widgetList<DonyButton>(nav),
      ...tester.widgetList<DonyButton>(
        find.byKey(const Key('summary-pay-button')),
      ),
      ...tester.widgetList<DonyButton>(
        find.byKey(const Key('summary-previous-button')),
      ),
    ];
  }

  /// Ouvre l'écran, va à [step], (au récapitulatif) choisit [method], et
  /// mesure chaque bouton : hauteur, libellé sur une ligne, pas réduit.
  Future<Map<String, ({double button, double line, double width})>> measure(
    WidgetTester tester,
    Locale locale,
    CreateBidStep step, {
    String? method,
  }) async {
    await tester.pumpWidget(
      app(locale, CreateBidScreen(announcement: _announcement())),
    );
    await tester.pumpAndSettle();
    await goToStep(tester, step, weightKg: 32);
    if (method != null) await wizardChoosePayment(tester, method);
    expect(tester.takeException(), isNull);

    final out = <String, ({double button, double line, double width})>{};
    for (final b in buttonsOnScreen(tester)) {
      final button = find.widgetWithText(DonyButton, b.label).first;
      final text = find.descendant(of: button, matching: find.text(b.label));
      expect(text, findsOneWidget, reason: b.label);
      final rect = tester.getRect(text);
      // Largeur à l'écran = largeur naturelle : aucun rétrécissement.
      expect(
        rect.width,
        moreOrLessEquals(tester.getSize(text).width, epsilon: 0.01),
        reason: '« ${b.label} » réduit par le FittedBox',
      );
      expect(tester.widget<Text>(text).maxLines, 1, reason: b.label);
      out[b.label] = (
        button: tester.getSize(button).height,
        line: rect.height,
        width: rect.width,
      );
    }
    return out;
  }

  for (final locale in [AppL10n.fr, AppL10n.en]) {
    final l = lookupAppLocalizations(locale);
    final code = locale.languageCode;

    for (final (name, step, method) in [
      ('écran 1', CreateBidStep.weight, null),
      ('écran 2', CreateBidStep.parcel, null),
      ('écran 4, carte', CreateBidStep.summary, 'stripe'),
      ('écran 4, espèces', CreateBidStep.summary, 'cash'),
    ]) {
      testWidgets('$code, $name : libellés sur une ligne, boutons à la '
          'hauteur de « OK »', (tester) async {
        await setViewport(tester);
        final measured = await measure(tester, locale, step, method: method);
        final buttons = buttonsOnScreen(tester);
        expect(buttons, isNotEmpty);

        // Libellés attendus à cet écran.
        final labels = measured.keys.toList();
        switch (step) {
          case CreateBidStep.weight:
            expect(labels, [l.bidWizardNext]);
          case CreateBidStep.parcel:
            expect(labels, [l.bidWizardPrevious, l.bidWizardNext]);
          case CreateBidStep.summary:
            expect(labels.last, l.bidWizardPrevious);
            if (method == 'cash') {
              expect(labels.first, l.bidWizardSendButton);
            } else {
              expect(labels.first, startsWith(l.bidWizardPayButton('')));
              // Total à quatre chiffres : le libellé le plus long.
              expect(labels.first, contains(RegExp(r'\d[\s ,.]?\d{3}')));
            }
          case CreateBidStep.recipient:
            fail('non mesuré');
        }

        for (final b in buttons) {
          final got = measured[b.label]!;
          final ref = await reference(tester, locale, b);
          expect(got.button, ref.button, reason: '« ${b.label} » : hauteur');
          expect(
            got.line,
            moreOrLessEquals(ref.line, epsilon: 0.01),
            reason: '« ${b.label} » : une ligne à la taille du thème',
          );
        }
      });
    }
  }
}
