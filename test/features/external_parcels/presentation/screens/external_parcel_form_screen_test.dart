import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/phone/phone_country.dart';
import 'package:dony/core/services/media_service.dart';
import 'package:dony/features/content_categories/data/content_category_model.dart';
import 'package:dony/features/content_categories/data/content_category_repository.dart';
import 'package:dony/features/external_parcels/bloc/external_parcel_form_cubit.dart';
import 'package:dony/features/external_parcels/bloc/external_parcel_share_cubit.dart';
import 'package:dony/features/external_parcels/data/models/external_parcel.dart';
import 'package:dony/features/external_parcels/data/models/external_parcel_draft.dart';
import 'package:dony/features/external_parcels/data/models/external_parcel_share.dart';
import 'package:dony/features/external_parcels/data/repositories/external_parcel_repository.dart';
import 'package:dony/features/external_parcels/presentation/screens/external_parcel_form_screen.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/app_fonts.dart';
import '../../../../helpers/l10n_test_helpers.dart';
import '../../../../helpers/mock_analytics_backend.dart';

class _MockRepository extends Mock implements ExternalParcelRepository {}

class _MockMedia extends Mock implements DonyMediaService {}

class _Categories implements IContentCategoryRepository {
  @override
  Future<List<ContentCategory>> getCategories() async => fallbackCatalog;
}

const _tripId = 'trip-1';

ExternalParcel _created() => ExternalParcel(
  id: 'p1',
  announcementId: _tripId,
  trackingNumber: 'DON-HY-1',
  status: ExternalParcelStatus.atDepartureStore,
  weightKg: 12.5,
  contentCategory: 'Vêtements & tissus',
  photoUrl: null,
  senderName: 'Awa Diop',
  senderPhone: '+33612345678',
  recipientName: 'Moussa Ba',
  recipientPhone: '+221771234567',
  createdAt: DateTime.utc(2026, 12, 6),
);

void main() {
  late _MockRepository repository;
  late _MockMedia media;
  late MockAnalyticsBackend backend;
  late ExternalParcelFormCubit cubit;
  late GoRouter router;

  setUpAll(() {
    registerFallbackValue(ImageSource.gallery);
    registerFallbackValue(
      const ExternalParcelDraft(
        photoKey: 'k',
        weightKg: 1,
        contentCategory: 'c',
        senderName: 's',
        senderPhone: '+33612345678',
        recipientName: 'r',
        recipientPhone: '+221771234567',
      ),
    );
  });

  setUp(() {
    repository = _MockRepository();
    media = _MockMedia();
    backend = MockAnalyticsBackend();
    final analytics = makeEnabledAnalytics(backend)..onConfigured();
    cubit = ExternalParcelFormCubit(
      repository,
      media,
      analytics,
      announcementId: _tripId,
    );
    // Feuille « Prévenir l'expéditeur » ouverte après l'enregistrement.
    when(() => repository.share('p1')).thenAnswer(
      (_) async => const ExternalParcelShare(
        trackingUrl: 'https://yadony.com/t/abc',
        appUrl: 'https://yadony.com/app',
        senderMessage: 'Bonjour Awa, le colis est enregistré.',
        recipientArrivalMessage: 'Bonjour Moussa',
        senderPhone: '+33612345678',
        recipientPhone: '+221771234567',
      ),
    );
    getIt.registerFactoryParam<
      ExternalParcelShareCubit,
      ExternalParcelShareArgs,
      void
    >(
      (args, _) => ExternalParcelShareCubit(
        repository,
        analytics,
        parcelId: args.parcelId,
        arrival: args.arrival,
      ),
    );
  });

  tearDown(() async {
    await cubit.close();
    await getIt.reset();
  });

  Future<Future<bool?>> pumpForm(
    WidgetTester tester, {
    Locale locale = const Locale('fr'),
    double scale = 1.0,
    double width = 360,
    double height = 740,
    Future<void> Function(BuildContext, ExternalParcel)? shareOpener,
  }) async {
    await loadAppFonts();
    tester.view.physicalSize = Size(width, height);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const Scaffold(body: Text('accueil')),
        ),
        GoRoute(
          path: '/new',
          builder: (_, _) => BlocProvider.value(
            value: cubit,
            child: ExternalParcelFormScreen(
              announcementId: _tripId,
              categoryRepository: _Categories(),
              shareOpener: shareOpener,
            ),
          ),
        ),
      ],
    );
    await tester.pumpWidget(
      MaterialApp.router(
        routerConfig: router,
        theme: AppTheme.light(),
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
      ),
    );
    final result = router.push<bool>('/new');
    await tester.pumpAndSettle();
    return result;
  }

  void stubPhoto() {
    when(
      () => media.pick(source: any(named: 'source')),
    ).thenAnswer((_) async => XFile('/tmp/colis.jpg'));
    when(
      () => repository.uploadPhoto(_tripId, '/tmp/colis.jpg'),
    ).thenAnswer((_) async => 'photo-key');
  }

  Future<void> choosePhoto(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('external-parcel-add-photo')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('external-parcel-photo-gallery')));
    await tester.pumpAndSettle();
  }

  Future<void> fillFields(WidgetTester tester) async {
    await tester.enterText(
      find.byKey(const Key('external-parcel-weight')),
      '12,5',
    );
    await tester.enterText(
      find.byKey(const Key('external-parcel-sender-name')),
      'Awa Diop',
    );
    await tester.enterText(
      find.byKey(const Key('external-parcel-sender-phone-input')),
      '0612345678',
    );
    await tester.enterText(
      find.byKey(const Key('external-parcel-recipient-name')),
      'Moussa Ba',
    );
    await tester.enterText(
      find.byKey(const Key('external-parcel-recipient-phone-input')),
      '771234567',
    );
    // Nature : combobox, on choisit dans la liste.
    await tester.ensureVisible(
      find.byKey(const Key('external-parcel-category-field')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('external-parcel-category-field')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const Key('external-parcel-category-item-Vêtements & tissus')),
    );
    await tester.pumpAndSettle();
  }

  Future<void> submit(WidgetTester tester) async {
    await tester.ensureVisible(find.byKey(const Key('external-parcel-submit')));
    await tester.tap(find.byKey(const Key('external-parcel-submit')));
    await tester.pumpAndSettle();
  }

  group('contenu', () {
    testWidgets('quatre sections, champs obligatoires marqués, aucun prix', (
      tester,
    ) async {
      await pumpForm(tester);

      expect(find.text('Nouveau colis'), findsOneWidget);
      for (final title in [
        'Photo du colis',
        'Colis',
        'Expéditeur',
        'Destinataire',
      ]) {
        expect(find.text('$title *'), findsOneWidget, reason: title);
      }
      for (final label in [
        'Poids du colis (kg) *',
        'Nature du colis *',
        'Nom de l\'expéditeur *',
        'Téléphone de l\'expéditeur *',
        'Nom du destinataire *',
        'Téléphone du destinataire *',
      ]) {
        await tester.ensureVisible(find.text(label));
        expect(find.text(label), findsOneWidget, reason: label);
      }
      expect(find.textContaining('€'), findsNothing);
      expect(find.textContaining('FCFA'), findsNothing);
      expect(find.textContaining('prix'), findsNothing);
    });

    testWidgets('« Enregistrer le colis » est fixé en bas, hors du défilement', (
      tester,
    ) async {
      await pumpForm(tester);

      final button = find.byKey(const Key('external-parcel-submit'));
      expect(find.text('Enregistrer le colis'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(SingleChildScrollView),
          matching: button,
        ),
        findsNothing,
      );
      // Visible sans défiler, collé au bas de l'écran (marge de la zone sûre).
      final rect = tester.getRect(button);
      expect(rect.bottom, lessThanOrEqualTo(740));
      expect(rect.bottom, greaterThan(740 - 40));
      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, -2000),
      );
      await tester.pumpAndSettle();
      expect(tester.getRect(button), rect);
    });

    testWidgets(
      'l indicatif par défaut est la France, le numéro en filigrane',
      (tester) async {
        await pumpForm(tester);

        await tester.ensureVisible(find.text('Téléphone de l\'expéditeur *'));
        expect(find.text('+33'), findsNWidgets(2));
      },
    );
  });

  group('nature du colis', () {
    testWidgets('la saisie libre est plafonnée à 40 caractères', (
      tester,
    ) async {
      await pumpForm(tester);
      final field = find.byKey(const Key('external-parcel-category-field'));
      await tester.ensureVisible(field);
      await tester.pumpAndSettle();

      await tester.enterText(field, 'A' * 55);
      await tester.pump();

      final text = tester.widget<TextField>(field).controller!.text;
      expect(text.length, kExternalParcelMaxCategoryLength);
      expect(text.length, 40);
    });
  });

  group('validation', () {
    testWidgets('appui sur Enregistrer avec un formulaire vide : une erreur '
        'sous chaque champ, aucun appel', (tester) async {
      await pumpForm(tester);

      await submit(tester);

      expect(find.text('Ajoutez la photo du colis.'), findsOneWidget);
      expect(find.text('Indiquez le poids du colis.'), findsOneWidget);
      expect(find.text('Choisissez la nature du colis.'), findsOneWidget);
      expect(find.text('Indiquez un nom.'), findsNWidgets(2));
      expect(find.text('Indiquez un numéro de téléphone.'), findsNWidgets(2));
      verifyNever(() => repository.create(any(), any()));
    });

    testWidgets('l écran défile jusqu au premier champ en erreur', (
      tester,
    ) async {
      await pumpForm(tester, height: 600);
      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, -2000),
      );
      await tester.pumpAndSettle();
      expect(
        tester
            .getTopLeft(find.byKey(const Key('external-parcel-add-photo')))
            .dy,
        lessThan(0),
      );

      await tester.tap(find.byKey(const Key('external-parcel-submit')));
      await tester.pumpAndSettle();

      final photo = tester.getTopLeft(
        find.byKey(const Key('external-parcel-add-photo')),
      );
      expect(photo.dy, greaterThanOrEqualTo(0));
      expect(photo.dy, lessThan(600));
    });

    testWidgets('corriger un champ efface son erreur', (tester) async {
      await pumpForm(tester);
      await submit(tester);
      expect(find.text('Indiquez le poids du colis.'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('external-parcel-weight')),
        '5',
      );
      await tester.pump();

      expect(find.text('Indiquez le poids du colis.'), findsNothing);
      expect(find.text('Ajoutez la photo du colis.'), findsOneWidget);
    });

    testWidgets('le champ poids refuse les lettres et plus de deux décimales', (
      tester,
    ) async {
      await pumpForm(tester);
      final weight = find.byKey(const Key('external-parcel-weight'));

      await tester.enterText(weight, '12a');
      expect(cubit.state.weight, '');
      await tester.enterText(weight, '12,5');
      expect(cubit.state.weight, '12,5');
      await tester.enterText(weight, '12,555');
      expect(cubit.state.weight, '12,5');
    });

    testWidgets('numéro trop court : « pas valide » sous le champ', (
      tester,
    ) async {
      await pumpForm(tester);
      await tester.enterText(
        find.byKey(const Key('external-parcel-sender-phone-input')),
        '12',
      );

      await submit(tester);

      expect(find.text('Ce numéro n\'est pas valide.'), findsOneWidget);
    });
  });

  group('photo', () {
    testWidgets(
      'la photo choisie s envoie aussitôt, l aperçu remplace la case',
      (tester) async {
        stubPhoto();
        await pumpForm(tester);

        await choosePhoto(tester);

        verify(() => media.pick(source: ImageSource.gallery)).called(1);
        verify(
          () => repository.uploadPhoto(_tripId, '/tmp/colis.jpg'),
        ).called(1);
        expect(
          find.byKey(const Key('external-parcel-add-photo')),
          findsNothing,
        );
        expect(
          find.byKey(const Key('external-parcel-photo-preview')),
          findsOneWidget,
        );
        expect(find.text('Changer la photo'), findsOneWidget);
      },
    );

    testWidgets('pendant l envoi : « Envoi de la photo… »', (tester) async {
      final gate = Completer<String>();
      when(
        () => media.pick(source: any(named: 'source')),
      ).thenAnswer((_) async => XFile('/tmp/colis.jpg'));
      when(
        () => repository.uploadPhoto(any(), any()),
      ).thenAnswer((_) => gate.future);
      await pumpForm(tester);

      await tester.tap(find.byKey(const Key('external-parcel-add-photo')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('external-parcel-photo-camera')));
      await tester.pump();
      await tester.pump();

      expect(find.text('Envoi de la photo…'), findsOneWidget);
      verify(() => media.pick(source: ImageSource.camera)).called(1);
      gate.complete('k');
      await tester.pumpAndSettle();
      expect(find.text('Envoi de la photo…'), findsNothing);
    });

    testWidgets('photo trop lourde : message sous la case', (tester) async {
      when(
        () => media.pick(source: any(named: 'source')),
      ).thenThrow(const MediaFileTooLargeException(60000000, 50000000));
      await pumpForm(tester);

      await choosePhoto(tester);

      expect(
        find.text('Cette photo est trop lourde. Choisissez-en une autre.'),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('external-parcel-add-photo')),
        findsOneWidget,
      );
    });

    testWidgets('envoi refusé : la case revient avec le message', (
      tester,
    ) async {
      when(
        () => media.pick(source: any(named: 'source')),
      ).thenAnswer((_) async => XFile('/tmp/colis.jpg'));
      when(
        () => repository.uploadPhoto(any(), any()),
      ).thenThrow(const OfflineException());
      await pumpForm(tester);

      await choosePhoto(tester);

      expect(
        find.text('La photo n\'a pas pu être envoyée. Réessayez.'),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('external-parcel-add-photo')),
        findsOneWidget,
      );
    });
  });

  group('indicatif', () {
    testWidgets('le sélecteur change l indicatif de ce champ seulement', (
      tester,
    ) async {
      await pumpForm(tester);
      final dial = find.byKey(
        const Key('external-parcel-recipient-phone-dial-code'),
      );
      await tester.ensureVisible(dial);

      await tester.tap(dial);
      await tester.pumpAndSettle();
      expect(find.text('Indicatif'), findsOneWidget);
      await tester.enterText(
        find.byKey(const Key('dial_code_search')),
        'Sénégal',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('(+221)').first);
      await tester.pumpAndSettle();

      expect(cubit.state.recipientCountry.dialCode, '+221');
      expect(cubit.state.senderCountry.dialCode, kDefaultPhoneCountry.dialCode);
      expect(find.text('+221'), findsOneWidget);
      expect(find.text('+33'), findsOneWidget);
    });
  });

  group('enregistrement', () {
    testWidgets(
      'succès : le colis part avec les saisies, la feuille « Prévenir '
      'l\'expéditeur » s\'ouvre, sa fermeture ferme l\'écran sur true',
      (tester) async {
        stubPhoto();
        when(
          () => repository.create(any(), any()),
        ).thenAnswer((_) async => _created());
        final result = await pumpForm(tester);
        var done = false;
        unawaited(result.then((_) => done = true));
        await choosePhoto(tester);
        await fillFields(tester);

        await submit(tester);

        final draft =
            verify(
                  () => repository.create(_tripId, captureAny()),
                ).captured.single
                as ExternalParcelDraft;
        expect(draft.photoKey, 'photo-key');
        expect(draft.weightKg, 12.5);
        expect(draft.contentCategory, 'Vêtements & tissus');
        expect(draft.senderPhone, '+33612345678');
        expect(draft.recipientPhone, '+33771234567');
        // Feuille de partage au-dessus du formulaire : l'écran reste ouvert.
        expect(find.text("Prévenir l'expéditeur"), findsOneWidget);
        expect(
          find.text('Bonjour Awa, le colis est enregistré.'),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('external-parcel-share-whatsapp')),
          findsOneWidget,
        );
        verify(() => repository.share('p1')).called(1);
        expect(done, isFalse);

        await tester.tap(find.byTooltip('Fermer'));
        await tester.pumpAndSettle();

        expect(await result, isTrue);
        expect(find.text('accueil'), findsOneWidget);
        expect(find.text('Nouveau colis'), findsNothing);
        expect(find.text("Prévenir l'expéditeur"), findsNothing);
      },
    );

    testWidgets('feuille de partage en échec : l écran se ferme quand même '
        'sur true, l erreur est signalée', (tester) async {
      stubPhoto();
      when(
        () => repository.create(any(), any()),
      ).thenAnswer((_) async => _created());
      final result = await pumpForm(
        tester,
        shareOpener: (_, _) async => throw StateError('feuille cassée'),
      );
      await choosePhoto(tester);
      await fillFields(tester);

      await submit(tester);

      expect(await result, isTrue);
      expect(find.text('accueil'), findsOneWidget);
      expect(tester.takeException(), isA<StateError>());
    });

    testWidgets('lien copié depuis la feuille : mesuré en moment creation, '
        'puis fermeture sur true', (tester) async {
      stubPhoto();
      when(
        () => repository.create(any(), any()),
      ).thenAnswer((_) async => _created());
      final result = await pumpForm(tester);
      await choosePhoto(tester);
      await fillFields(tester);
      await submit(tester);

      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied = (call.arguments as Map)['text'] as String?;
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await tester.tap(find.byKey(const Key('external-parcel-share-copy')));
      await tester.pump();
      expect(copied, 'https://yadony.com/t/abc');
      verify(
        () => backend.capture('external_parcel_shared', {
          'channel': 'copy',
          'moment': 'creation',
        }),
      ).called(1);
      await tester.pumpAndSettle(const Duration(seconds: 5));

      await tester.tap(find.byTooltip('Fermer'));
      await tester.pumpAndSettle();
      expect(await result, isTrue);
    });

    testWidgets('pendant l envoi : bouton en chargement, un seul appel', (
      tester,
    ) async {
      stubPhoto();
      final gate = Completer<ExternalParcel>();
      when(
        () => repository.create(any(), any()),
      ).thenAnswer((_) => gate.future);
      await pumpForm(tester);
      await choosePhoto(tester);
      await fillFields(tester);

      await tester.ensureVisible(
        find.byKey(const Key('external-parcel-submit')),
      );
      await tester.tap(find.byKey(const Key('external-parcel-submit')));
      await tester.pump();

      final button = tester.widget<DonyButton>(
        find.byKey(const Key('external-parcel-submit')),
      );
      expect(button.isLoading, isTrue);
      expect(button.onPressed, isNull);
      verify(() => repository.create(any(), any())).called(1);
      gate.complete(_created());
      await tester.pumpAndSettle();
    });

    testWidgets('poids trop lourd : « Il reste 4,5 kg sur ce trajet », saisies '
        'gardées', (tester) async {
      stubPhoto();
      when(() => repository.create(any(), any())).thenThrow(
        const ValidationException(
          'Trop lourd',
          code: 'weight-exceeds-capacity',
          extensions: {'remainingKg': 4.5},
        ),
      );
      await pumpForm(tester);
      await choosePhoto(tester);
      await fillFields(tester);

      await submit(tester);

      expect(find.text('Il reste 4,5 kg sur ce trajet'), findsOneWidget);
      expect(find.text('Nouveau colis'), findsOneWidget);
      expect(
        tester
            .widget<TextField>(
              find.descendant(
                of: find.byKey(const Key('external-parcel-weight')),
                matching: find.byType(TextField),
              ),
            )
            .controller
            ?.text,
        '12,5',
      );
      expect(find.text('Awa Diop'), findsOneWidget);
      expect(
        find.byKey(const Key('external-parcel-photo-preview')),
        findsOneWidget,
      );

      // Poids corrigé : l'indication reste, sans le ton d'erreur.
      await tester.enterText(
        find.byKey(const Key('external-parcel-weight')),
        '4',
      );
      await tester.pump();
      expect(find.text('Il reste 4,5 kg sur ce trajet'), findsOneWidget);
      expect(
        find.byKey(const Key('external-parcel-remaining')),
        findsOneWidget,
      );
    });

    testWidgets('poids trop lourd sans place restante : message générique', (
      tester,
    ) async {
      stubPhoto();
      when(() => repository.create(any(), any())).thenThrow(
        const ValidationException(
          'Trop lourd',
          code: 'weight-exceeds-capacity',
        ),
      );
      await pumpForm(tester);
      await choosePhoto(tester);
      await fillFields(tester);

      await submit(tester);

      expect(
        find.text('Ce poids dépasse la place disponible sur ce trajet.'),
        findsOneWidget,
      );
    });

    testWidgets('trajet non éligible : message clair, saisies gardées', (
      tester,
    ) async {
      stubPhoto();
      when(() => repository.create(any(), any())).thenThrow(
        const ValidationException(
          'Refus',
          code: 'external-parcel-trip-not-eligible',
        ),
      );
      await pumpForm(tester);
      await choosePhoto(tester);
      await fillFields(tester);

      await submit(tester);

      expect(
        find.byKey(const Key('external-parcel-error-banner')),
        findsOneWidget,
      );
      expect(find.text('Trajet non éligible'), findsOneWidget);
      expect(
        find.textContaining(
          'Ce trajet ne peut pas recevoir de colis hors Yadony',
        ),
        findsOneWidget,
      );
      expect(find.text('Awa Diop'), findsOneWidget);
      expect(cubit.state.photo?.key, 'photo-key');

      // Le bouton reste utilisable ; l'erreur disparaît à la tentative suivante.
      when(
        () => repository.create(any(), any()),
      ).thenAnswer((_) async => _created());
      await submit(tester);
      expect(
        find.byKey(const Key('external-parcel-error-banner')),
        findsNothing,
      );
    });

    testWidgets('limite de 50 colis : message clair', (tester) async {
      stubPhoto();
      when(() => repository.create(any(), any())).thenThrow(
        const ValidationException('Refus', code: 'external-parcel-trip-limit'),
      );
      await pumpForm(tester);
      await choosePhoto(tester);
      await fillFields(tester);

      await submit(tester);

      expect(find.text('Trop de colis sur ce trajet'), findsOneWidget);
    });

    testWidgets('404 feature-disabled : message, jamais un texte technique', (
      tester,
    ) async {
      stubPhoto();
      when(
        () => repository.create(any(), any()),
      ).thenThrow(const NotFoundException(apiCode: 'feature-disabled'));
      await pumpForm(tester);
      await choosePhoto(tester);
      await fillFields(tester);

      await submit(tester);

      expect(find.text('Fonction indisponible'), findsOneWidget);
    });

    testWidgets('numéros refusés par le serveur : erreur sous les deux', (
      tester,
    ) async {
      stubPhoto();
      when(
        () => repository.create(any(), any()),
      ).thenThrow(const ValidationException('Numéro', code: 'invalid-phone'));
      await pumpForm(tester);
      await choosePhoto(tester);
      await fillFields(tester);

      await submit(tester);

      expect(find.text('Ce numéro n\'est pas valide.'), findsNWidgets(2));
    });
  });

  group('sortie du formulaire', () {
    testWidgets('formulaire vide : la flèche ferme sans dialogue', (
      tester,
    ) async {
      final result = await pumpForm(tester);

      await tester.tap(find.byTooltip('Retour'));
      await tester.pumpAndSettle();

      expect(find.text('Quitter sans enregistrer ?'), findsNothing);
      expect(await result, isNull);
      expect(find.text('accueil'), findsOneWidget);
    });

    testWidgets('saisie entamée : le dialogue de sortie s\'ouvre, « Continuer '
        'la saisie » garde l\'écran et la saisie', (tester) async {
      await pumpForm(tester);
      await tester.enterText(
        find.byKey(const Key('external-parcel-sender-name')),
        'Awa',
      );

      await tester.tap(find.byTooltip('Retour'));
      await tester.pumpAndSettle();
      expect(find.text('Quitter sans enregistrer ?'), findsOneWidget);

      await tester.tap(find.text('Continuer la saisie'));
      await tester.pumpAndSettle();

      expect(find.text('Quitter sans enregistrer ?'), findsNothing);
      expect(find.text('Nouveau colis'), findsOneWidget);
      expect(cubit.state.senderName, 'Awa');
    });

    testWidgets('saisie entamée : « Quitter » ferme l\'écran', (tester) async {
      final result = await pumpForm(tester);
      await tester.enterText(
        find.byKey(const Key('external-parcel-weight')),
        '3',
      );

      await tester.tap(find.byTooltip('Retour'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Quitter'));
      await tester.pumpAndSettle();

      expect(await result, isNull);
      expect(find.text('accueil'), findsOneWidget);
    });

    testWidgets('retour système avec une saisie : même dialogue, écran gardé '
        'sur « Continuer la saisie »', (tester) async {
      await pumpForm(tester);
      await tester.enterText(
        find.byKey(const Key('external-parcel-recipient-name')),
        'Moussa',
      );

      await tester.pump();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Quitter sans enregistrer ?'), findsOneWidget);

      await tester.tap(find.text('Continuer la saisie'));
      await tester.pumpAndSettle();
      expect(find.text('Nouveau colis'), findsOneWidget);
    });

    testWidgets('retour système sans saisie : l\'écran se ferme', (
      tester,
    ) async {
      final result = await pumpForm(tester);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(await result, isNull);
      expect(find.text('accueil'), findsOneWidget);
    });

    testWidgets('pendant l\'envoi : flèche et retour système sont ignorés, '
        'sans dialogue', (tester) async {
      stubPhoto();
      final gate = Completer<ExternalParcel>();
      when(
        () => repository.create(any(), any()),
      ).thenAnswer((_) => gate.future);
      await pumpForm(tester);
      await choosePhoto(tester);
      await fillFields(tester);
      await tester.ensureVisible(
        find.byKey(const Key('external-parcel-submit')),
      );
      await tester.tap(find.byKey(const Key('external-parcel-submit')));
      await tester.pump();
      expect(cubit.state.submitting, isTrue);

      await tester.tap(find.byTooltip('Retour'));
      await tester.pump();
      await tester.binding.handlePopRoute();
      await tester.pump();

      expect(find.text('Quitter sans enregistrer ?'), findsNothing);
      expect(find.text('Nouveau colis'), findsOneWidget);

      gate.complete(_created());
      await tester.pumpAndSettle();
    });

    testWidgets('dialogue EN : textes anglais', (tester) async {
      enableEnglish();
      await pumpForm(tester, locale: const Locale('en'));
      await tester.enterText(
        find.byKey(const Key('external-parcel-sender-name')),
        'Awa',
      );

      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();

      expect(find.text('Leave without saving?'), findsOneWidget);
      expect(find.text('Keep editing'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('mise en page à 360 dp', () {
    for (final (name, locale, scale) in [
      ('FR 1,0', const Locale('fr'), 1.0),
      ('FR 1,3', const Locale('fr'), 1.3),
      ('EN 1,0', const Locale('en'), 1.0),
      ('EN 1,3', const Locale('en'), 1.3),
    ]) {
      testWidgets('$name : aucun débordement, bouton sur une ligne, formulaire '
          'vide puis en erreur', (tester) async {
        if (locale.languageCode == 'en') enableEnglish();
        stubPhoto();
        when(() => repository.create(any(), any())).thenThrow(
          const ValidationException(
            'Trop lourd',
            code: 'weight-exceeds-capacity',
            extensions: {'remainingKg': 4.5},
          ),
        );
        await pumpForm(tester, locale: locale, scale: scale);
        final label = locale.languageCode == 'fr'
            ? 'Enregistrer le colis'
            : 'Save parcel';

        void expectOneLineButton() {
          final button = find.byKey(const Key('external-parcel-submit'));
          final text = find.descendant(of: button, matching: find.text(label));
          expect(text, findsOneWidget);
          final size = tester.getSize(text);
          expect(size.height, lessThan(24 * scale * 1.4));
          expect(size.width, lessThanOrEqualTo(tester.getSize(button).width));
        }

        // Vide : on parcourt tout le formulaire.
        expect(tester.takeException(), isNull);
        expectOneLineButton();
        for (var i = 0; i < 4; i++) {
          await tester.drag(
            find.byType(SingleChildScrollView),
            const Offset(0, -300),
          );
          await tester.pump();
        }
        expect(tester.takeException(), isNull);

        // Toutes les erreurs.
        await tester.tap(find.byKey(const Key('external-parcel-submit')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        for (var i = 0; i < 6; i++) {
          await tester.drag(
            find.byType(SingleChildScrollView),
            const Offset(0, -300),
          );
          await tester.pump();
        }
        expect(tester.takeException(), isNull);
        expectOneLineButton();

        // Photo, saisies, puis refus du poids avec la place restante.
        await tester.drag(
          find.byType(SingleChildScrollView),
          const Offset(0, 3000),
        );
        await tester.pumpAndSettle();
        await choosePhoto(tester);
        await fillFields(tester);
        await tester.ensureVisible(
          find.byKey(const Key('external-parcel-submit')),
        );
        await tester.tap(find.byKey(const Key('external-parcel-submit')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expectOneLineButton();
      });
    }

    testWidgets('EN : textes anglais', (tester) async {
      enableEnglish();
      await pumpForm(tester, locale: const Locale('en'));

      expect(find.text('New parcel'), findsOneWidget);
      expect(find.text('Parcel photo *'), findsOneWidget);
      expect(find.text('Save parcel'), findsOneWidget);
    });
  });
}
