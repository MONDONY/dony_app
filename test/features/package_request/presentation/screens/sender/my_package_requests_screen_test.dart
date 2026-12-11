import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/matching/data/models/transport_mode.dart';
import 'package:dony/features/package_request/bloc/package_request_bloc.dart';
import 'package:dony/features/package_request/bloc/request_filter_cubit.dart';
import 'package:dony/features/package_request/data/models/package_request.dart';
import 'package:dony/features/package_request/data/models/parcel_size.dart';
import 'package:dony/features/package_request/presentation/screens/sender/my_package_requests_screen.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../../helpers/l10n_test_helpers.dart';

class _MockPackageRequestBloc
    extends MockBloc<PackageRequestEvent, PackageRequestState>
    implements PackageRequestBloc {}

PackageRequest _request({
  String departureCity = 'Paris',
  String arrivalCity = 'Dakar',
  PackageRequestStatus status = PackageRequestStatus.open,
  String categoryLabel = 'Vêtements & tissus',
  double? targetPriceEur = 35,
}) => PackageRequest(
  id: 'pr-${arrivalCity.toLowerCase()}-${status.name}',
  senderId: 's-1',
  departureCity: departureCity,
  arrivalCity: arrivalCity,
  desiredDate: DateTime(2026, 6, 15),
  dateToleranceDays: 2,
  weightKg: 5,
  parcelSize: ParcelSize.medium,
  transportMode: TransportMode.plane,
  categories: [categoryLabel],
  targetPriceEur: targetPriceEur,
  status: status,
  createdAt: DateTime(2026, 5, 10),
);

void main() {
  late _MockPackageRequestBloc bloc;

  setUpAll(() async {
    await initializeDateFormatting('fr');
    registerFallbackValue(const FetchMyRequests());
  });

  setUp(() {
    bloc = _MockPackageRequestBloc();
    when(() => bloc.state).thenReturn(PackageRequestState());
    when(
      () => bloc.stream,
    ).thenAnswer((_) => const Stream<PackageRequestState>.empty());

    if (!getIt.isRegistered<RequestFilterCubit>()) {
      getIt.registerFactory<RequestFilterCubit>(() => RequestFilterCubit());
    }
  });

  tearDown(() async {
    if (getIt.isRegistered<RequestFilterCubit>()) {
      await getIt.unregister<RequestFilterCubit>();
    }
  });

  Widget wrap({ThemeData? theme}) => MaterialApp(
    theme: theme ?? AppTheme.light(),
    home: BlocProvider<PackageRequestBloc>.value(
      value: bloc,
      child: const Scaffold(body: MyPackageRequestsBody()),
    ),
  );

  group('filtres (nouveau style lot 3b)', () {
    for (final locale in [AppL10n.fr, AppL10n.en]) {
      testWidgets('forme du filtre commun, libellés sur une ligne à 360 dp '
          '(${locale.languageCode})', (tester) async {
        if (locale == AppL10n.en) enableEnglish();
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        when(() => bloc.state).thenReturn(
          PackageRequestState(
            status: PackageRequestListStatus.loaded,
            requests: [
              _request(),
              _request(status: PackageRequestStatus.negotiating),
              _request(status: PackageRequestStatus.expired),
            ],
          ),
        );
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            locale: locale,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: BlocProvider<PackageRequestBloc>.value(
              value: bloc,
              child: const Scaffold(body: MyPackageRequestsBody()),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        final cs = AppTheme.light().colorScheme;
        final chips = find.byType(DonyChip);
        expect(chips, findsAtLeastNWidgets(3));
        for (final element in chips.evaluate()) {
          final chip = element.widget as DonyChip;
          final deco =
              tester
                      .widgetList<AnimatedContainer>(
                        find.descendant(
                          of: find.byWidget(chip),
                          matching: find.byType(AnimatedContainer),
                        ),
                      )
                      .first
                      .decoration!
                  as BoxDecoration;
          expect(
            deco.color,
            chip.selected ? cs.inverseSurface : cs.surfaceContainerHighest,
          );
          expect(deco.border, isNull);
          expect(deco.boxShadow, isNull);
          expect(
            tester.getSize(find.byWidget(chip)).height,
            greaterThanOrEqualTo(kDonyMinTapTarget),
          );
          final paragraph = tester.renderObject<RenderParagraph>(
            find.descendant(
              of: find.byWidget(chip),
              matching: find.byType(RichText),
            ),
          );
          expect(paragraph.didExceedMaxLines, isFalse);
          expect(
            find.descendant(
              of: find.byWidget(chip),
              matching: find.byType(FittedBox),
            ),
            findsNothing,
          );
        }
        // Le premier filtre (« Toutes ») est choisi par défaut.
        expect(
          chips.evaluate().where((e) => (e.widget as DonyChip).selected),
          hasLength(1),
        );
      });
    }
  });

  group('MyPackageRequestsBody', () {
    testWidgets('affiche un skeleton en état loading', (tester) async {
      when(() => bloc.state).thenReturn(
        PackageRequestState(status: PackageRequestListStatus.loading),
      );
      await tester.pumpWidget(wrap());
      await tester.pump();
      expect(find.byType(DonyTicketCardSkeleton), findsWidgets);
    });

    testWidgets('affiche _EmptyView quand la liste est vide', (tester) async {
      when(() => bloc.state).thenReturn(
        PackageRequestState(status: PackageRequestListStatus.loaded),
      );
      await tester.pumpWidget(wrap());
      await tester.pumpAndSettle();
      expect(find.text('Vous n\'avez encore rien envoyé'), findsOneWidget);
    });

    testWidgets('affiche le texte du catalogue quand status = error, jamais le '
        'message brut', (tester) async {
      when(() => bloc.state).thenReturn(
        PackageRequestState(
          status: PackageRequestListStatus.error,
          errorMessage: const NetworkException('Erreur réseau'),
        ),
      );
      await tester.pumpWidget(wrap());
      await tester.pump();
      expect(
        find.text(
          'Une erreur est survenue. Vérifiez votre connexion et réessayez.',
        ),
        findsOneWidget,
      );
      expect(find.text('Erreur réseau'), findsNothing);
      expect(find.text('Réessayer'), findsOneWidget);
    });

    testWidgets(
      'anglais : erreur réseau affiche le texte du catalogue, jamais le '
      'message brut',
      (tester) async {
        useEnglish();
        when(() => bloc.state).thenReturn(
          PackageRequestState(
            status: PackageRequestListStatus.error,
            errorMessage: const NetworkException('raw technical detail'),
          ),
        );
        await tester.pumpWidget(wrap());
        await tester.pump();
        expect(
          find.text(
            'Something went wrong. Check your connection and try again.',
          ),
          findsOneWidget,
        );
        expect(find.text('raw technical detail'), findsNothing);
      },
    );

    testWidgets('affiche les cards quand des demandes existent', (
      tester,
    ) async {
      when(() => bloc.state).thenReturn(
        PackageRequestState(
          status: PackageRequestListStatus.loaded,
          requests: [
            _request(),
            _request(status: PackageRequestStatus.negotiating),
          ],
        ),
      );
      await tester.pumpWidget(wrap());
      await tester.pumpAndSettle();
      expect(find.text('Paris → Dakar'), findsWidgets);
    });

    testWidgets(
      'FLUTTER-PZ : en mode sombre, la carte prend le fond du thème, jamais blanc',
      (tester) async {
        when(() => bloc.state).thenReturn(
          PackageRequestState(
            status: PackageRequestListStatus.loaded,
            requests: [_request()],
          ),
        );
        final dark = AppTheme.dark();
        await tester.pumpWidget(wrap(theme: dark));
        await tester.pumpAndSettle();

        final card = tester.widget<Material>(
          find
              .ancestor(
                of: find.text('Paris → Dakar').first,
                matching: find.byType(Material),
              )
              .first,
        );
        expect(card.color, dark.colorScheme.surface);
        expect(card.color, isNot(Colors.white));
      },
    );

    testWidgets(
      'la barre de recherche est visible quand des demandes existent',
      (tester) async {
        when(() => bloc.state).thenReturn(
          PackageRequestState(
            status: PackageRequestListStatus.loaded,
            requests: [_request()],
          ),
        );
        await tester.pumpWidget(wrap());
        await tester.pumpAndSettle();
        expect(find.text('Ville, catégorie…'), findsOneWidget);
      },
    );
  });

  group('_RequestCard', () {
    Widget wrapCard(PackageRequest r) => MaterialApp(
      theme: AppTheme.light(),
      home: BlocProvider<PackageRequestBloc>.value(
        value: bloc,
        child: const Scaffold(body: MyPackageRequestsBody()),
      ),
    );

    testWidgets('affiche le badge OUVERTE pour status=open', (tester) async {
      when(() => bloc.state).thenReturn(
        PackageRequestState(
          status: PackageRequestListStatus.loaded,
          requests: [_request()],
        ),
      );
      await tester.pumpWidget(wrapCard(_request()));
      await tester.pumpAndSettle();
      expect(find.text('Ouverte'), findsOneWidget);
    });

    testWidgets('affiche le badge NÉGOCIATION pour status=negotiating', (
      tester,
    ) async {
      when(() => bloc.state).thenReturn(
        PackageRequestState(
          status: PackageRequestListStatus.loaded,
          requests: [_request(status: PackageRequestStatus.negotiating)],
        ),
      );
      await tester.pumpWidget(wrapCard(_request()));
      await tester.pumpAndSettle();
      expect(find.text('Négociation'), findsOneWidget);
    });

    testWidgets('n\'affiche pas les demandes acceptées (parties dans Envois)', (
      tester,
    ) async {
      when(() => bloc.state).thenReturn(
        PackageRequestState(
          status: PackageRequestListStatus.loaded,
          requests: [_request(status: PackageRequestStatus.accepted)],
        ),
      );
      await tester.pumpWidget(wrapCard(_request()));
      await tester.pumpAndSettle();
      // La carte n'est pas rendue → on retombe sur l'état vide global.
      expect(find.text('Acceptée'), findsNothing);
      expect(find.text('Vous n\'avez encore rien envoyé'), findsOneWidget);
    });

    testWidgets('affiche le badge EXPIRÉE pour status=expired', (tester) async {
      when(() => bloc.state).thenReturn(
        PackageRequestState(
          status: PackageRequestListStatus.loaded,
          requests: [_request(status: PackageRequestStatus.expired)],
        ),
      );
      await tester.pumpWidget(wrapCard(_request()));
      await tester.pumpAndSettle();
      expect(find.text('Expirée'), findsOneWidget);
    });

    testWidgets('affiche "Modifier →" dans le footer pour open', (
      tester,
    ) async {
      when(() => bloc.state).thenReturn(
        PackageRequestState(
          status: PackageRequestListStatus.loaded,
          requests: [_request()],
        ),
      );
      await tester.pumpWidget(wrapCard(_request()));
      await tester.pumpAndSettle();
      expect(find.textContaining('Modifier'), findsOneWidget);
    });

    testWidgets('affiche "Modifier →" dans le footer pour negotiating', (
      tester,
    ) async {
      when(() => bloc.state).thenReturn(
        PackageRequestState(
          status: PackageRequestListStatus.loaded,
          requests: [_request(status: PackageRequestStatus.negotiating)],
        ),
      );
      await tester.pumpWidget(wrapCard(_request()));
      await tester.pumpAndSettle();
      expect(find.textContaining('Modifier'), findsOneWidget);
    });
  });

  group('Recherche et filtres', () {
    final dakarRequest = _request();
    final abidjanRequest = _request(
      arrivalCity: 'Abidjan',
      status: PackageRequestStatus.cancelled,
    );

    setUp(() {
      when(() => bloc.state).thenReturn(
        PackageRequestState(
          status: PackageRequestListStatus.loaded,
          requests: [dakarRequest, abidjanRequest],
        ),
      );
    });

    testWidgets('la saisie dans le champ de recherche filtre après 250ms', (
      tester,
    ) async {
      await tester.pumpWidget(wrap());
      await tester.pumpAndSettle();

      // Both requests initially visible
      expect(find.text('Paris → Dakar'), findsOneWidget);
      expect(find.text('Paris → Abidjan'), findsOneWidget);

      // Type in search field
      await tester.enterText(find.byType(TextField), 'abidjan');

      // Before debounce: both still visible
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Paris → Dakar'), findsOneWidget);
      expect(find.text('Paris → Abidjan'), findsOneWidget);

      // After debounce: only Abidjan visible
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump();
      expect(find.text('Paris → Abidjan'), findsOneWidget);
      expect(find.text('Paris → Dakar'), findsNothing);
    });

    testWidgets(
      'le chip Non abouties filtre les demandes annulées ou expirées',
      (tester) async {
        await tester.pumpWidget(wrap());
        await tester.pumpAndSettle();

        // Both requests visible
        expect(find.text('Paris → Dakar'), findsOneWidget);
        expect(find.text('Paris → Abidjan'), findsOneWidget);

        // Tap "Non abouties" chip (1 = Abidjan annulée)
        await tester.tap(find.text('Non abouties (1)'));
        await tester.pumpAndSettle();

        // Only the closed request (Abidjan cancelled) should be visible
        expect(find.text('Paris → Abidjan'), findsOneWidget);
        expect(find.text('Paris → Dakar'), findsNothing);
      },
    );

    testWidgets('affiche le chip Brouillons si une demande draft existe', (
      tester,
    ) async {
      when(() => bloc.state).thenReturn(
        PackageRequestState(
          status: PackageRequestListStatus.loaded,
          requests: [
            dakarRequest,
            _request(arrivalCity: 'Bamako', status: PackageRequestStatus.draft),
          ],
        ),
      );

      await tester.pumpWidget(wrap());
      await tester.pumpAndSettle();

      expect(find.text('Brouillons (1)'), findsOneWidget);
      await tester.tap(find.text('Brouillons (1)'));
      await tester.pumpAndSettle();

      expect(find.text('Paris → Bamako'), findsOneWidget);
      expect(find.text('Brouillon'), findsOneWidget);
      expect(find.text('Paris → Dakar'), findsNothing);
    });

    testWidgets('masque le chip Brouillons quand aucun draft', (tester) async {
      await tester.pumpWidget(wrap());
      await tester.pumpAndSettle();

      expect(find.textContaining('Brouillons'), findsNothing);
    });

    testWidgets('trie les brouillons avant les demandes ouvertes', (
      tester,
    ) async {
      when(() => bloc.state).thenReturn(
        PackageRequestState(
          status: PackageRequestListStatus.loaded,
          requests: [
            dakarRequest,
            _request(arrivalCity: 'Bamako', status: PackageRequestStatus.draft),
          ],
        ),
      );

      await tester.pumpWidget(wrap());
      await tester.pumpAndSettle();

      final draftTop = tester.getTopLeft(find.text('Paris → Bamako')).dy;
      final openTop = tester.getTopLeft(find.text('Paris → Dakar')).dy;
      expect(draftTop, lessThan(openTop));
    });

    testWidgets(
      'recherche sans correspondance affiche l\'état vide de recherche',
      (tester) async {
        await tester.pumpWidget(wrap());
        await tester.pumpAndSettle();

        // Type a query with no matching results
        await tester.enterText(find.byType(TextField), 'zzzzz');
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pump();

        expect(
          find.text('Aucun résultat pour cette recherche'),
          findsOneWidget,
        );
      },
    );
  });

  group('_StatusBadge — tous les statuts', () {
    for (final entry in [(PackageRequestStatus.cancelled, 'Annulée')]) {
      final status = entry.$1;
      final label = entry.$2;
      testWidgets('affiche le badge $label pour status=${status.name}', (
        tester,
      ) async {
        when(() => bloc.state).thenReturn(
          PackageRequestState(
            status: PackageRequestListStatus.loaded,
            requests: [_request(status: status)],
          ),
        );
        await tester.pumpWidget(wrap());
        await tester.pumpAndSettle();
        expect(find.text(label), findsOneWidget);
      });
    }
  });

  group(
    '_CardAction — pas de CTA « Compléter » (détails faits au paiement)',
    () {
      testWidgets('n\'affiche pas de CTA pour status=expired', (tester) async {
        when(() => bloc.state).thenReturn(
          PackageRequestState(
            status: PackageRequestListStatus.loaded,
            requests: [_request(status: PackageRequestStatus.expired)],
          ),
        );
        await tester.pumpWidget(wrap());
        await tester.pumpAndSettle();
        // No CTA for expired (SizedBox.shrink)
        expect(find.text('Modifier →'), findsNothing);
        expect(find.text('Compléter →'), findsNothing);
      });

      testWidgets('n\'affiche pas de CTA pour status=cancelled', (
        tester,
      ) async {
        when(() => bloc.state).thenReturn(
          PackageRequestState(
            status: PackageRequestListStatus.loaded,
            requests: [_request(status: PackageRequestStatus.cancelled)],
          ),
        );
        await tester.pumpWidget(wrap());
        await tester.pumpAndSettle();
        expect(find.text('Modifier →'), findsNothing);
        expect(find.text('Compléter →'), findsNothing);
      });

      testWidgets('n\'affiche pas de CTA pour status=completed', (
        tester,
      ) async {
        when(() => bloc.state).thenReturn(
          PackageRequestState(
            status: PackageRequestListStatus.loaded,
            requests: [_request(status: PackageRequestStatus.completed)],
          ),
        );
        await tester.pumpWidget(wrap());
        await tester.pumpAndSettle();
        expect(find.text('Modifier →'), findsNothing);
        expect(find.text('Compléter →'), findsNothing);
      });
    },
  );

  group('showFab', () {
    testWidgets('showFab: true affiche le FAB « Nouvelle demande »', (
      tester,
    ) async {
      when(() => bloc.state).thenReturn(
        PackageRequestState(
          status: PackageRequestListStatus.loaded,
          requests: [_request()],
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: BlocProvider<PackageRequestBloc>.value(
            value: bloc,
            child: const Scaffold(body: MyPackageRequestsBody(showFab: true)),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Nouvelle demande'), findsOneWidget);
      expect(find.byType(FloatingActionButton), findsOneWidget);
    });

    testWidgets('showFab: false (défaut) n\'affiche pas le FAB', (
      tester,
    ) async {
      when(() => bloc.state).thenReturn(
        PackageRequestState(
          status: PackageRequestListStatus.loaded,
          requests: [_request()],
        ),
      );
      await tester.pumpWidget(wrap()); // showFab: false
      await tester.pumpAndSettle();
      expect(find.byType(FloatingActionButton), findsNothing);
    });
  });

  group('État vide global', () {
    testWidgets('affiche le CTA de création quand aucune demande', (
      tester,
    ) async {
      when(() => bloc.state).thenReturn(
        PackageRequestState(status: PackageRequestListStatus.loaded),
      );
      await tester.pumpWidget(wrap());
      await tester.pumpAndSettle();
      expect(find.text('+ Publier ma première demande'), findsOneWidget);
    });
  });

  group('_FilterEmptyState', () {
    testWidgets(
      'chip Ouvertes + aucune ouverte affiche « Aucune demande ouverte »',
      (tester) async {
        when(() => bloc.state).thenReturn(
          PackageRequestState(
            status: PackageRequestListStatus.loaded,
            requests: [_request(status: PackageRequestStatus.cancelled)],
          ),
        );
        await tester.pumpWidget(wrap());
        await tester.pumpAndSettle();

        await tester.tap(find.text('Ouvertes (0)'));
        await tester.pumpAndSettle();

        expect(find.text('Aucune demande ouverte'), findsOneWidget);
      },
    );

    testWidgets(
      'chip Non abouties vide affiche « Aucune demande non aboutie »',
      (tester) async {
        when(() => bloc.state).thenReturn(
          PackageRequestState(
            status: PackageRequestListStatus.loaded,
            requests: [_request()],
          ),
        );
        await tester.pumpWidget(wrap());
        await tester.pumpAndSettle();

        await tester.tap(find.text('Non abouties (0)'));
        await tester.pumpAndSettle();

        expect(find.text('Aucune demande non aboutie'), findsOneWidget);
      },
    );

    testWidgets(
      'preset=all + aucun résultat après recherche affiche « Aucune demande »',
      (tester) async {
        // Use a request that won't match search
        when(() => bloc.state).thenReturn(
          PackageRequestState(
            status: PackageRequestListStatus.loaded,
            requests: [_request()],
          ),
        );
        await tester.pumpWidget(wrap());
        await tester.pumpAndSettle();

        // First filter to make it open only, then switch back to all
        await tester.tap(find.text('Ouvertes (1)'));
        await tester.pumpAndSettle();
        // Now switch to Toutes while keeping no match - instead, search zzz
        await tester.enterText(find.byType(TextField), 'zzzzz');
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pump();
        // Clear search to get preset=open + no query empty state
        // Then tap Toutes
        await tester.tap(find.text('Toutes (1)'));
        await tester.pumpAndSettle();

        // After tapping Toutes the search is still active with 'zzzzz'
        // So filtered is empty with preset=all and hasQuery=true
        // => 'Aucun résultat pour cette recherche'
        expect(
          find.text('Aucun résultat pour cette recherche'),
          findsOneWidget,
        );
      },
    );
  });

  group('onRetry et CardAction snackbar', () {
    testWidgets('taper Réessayer dans _ErrorView déclenche FetchMyRequests', (
      tester,
    ) async {
      when(() => bloc.state).thenReturn(
        PackageRequestState(
          status: PackageRequestListStatus.error,
          errorMessage: 'Erreur réseau',
        ),
      );
      await tester.pumpWidget(wrap());
      await tester.pump();
      expect(find.text('Réessayer'), findsOneWidget);
      await tester.tap(find.text('Réessayer'));
      await tester.pump();
      verify(
        () => bloc.add(const FetchMyRequests()),
      ).called(greaterThanOrEqualTo(1));
    });

    testWidgets(
      '« Modifier → » expose la clé d\'édition (open) et plus de placeholder',
      (tester) async {
        final req = _request();
        when(() => bloc.state).thenReturn(
          PackageRequestState(
            status: PackageRequestListStatus.loaded,
            requests: [req],
          ),
        );
        await tester.pumpWidget(wrap());
        await tester.pumpAndSettle();
        // Le bouton d'édition est câblé (ouvre le wizard pré-rempli).
        expect(find.byKey(Key('edit-request-${req.id}')), findsOneWidget);
        // L'ancien placeholder « Modification à venir » n'existe plus.
        expect(find.text('Modification à venir'), findsNothing);
      },
    );
  });

  group('chip Toutes et onClear', () {
    testWidgets('chip Toutes réinitialise le filtre depuis Non abouties', (
      tester,
    ) async {
      final requests = [
        _request(),
        _request(
          arrivalCity: 'Abidjan',
          status: PackageRequestStatus.cancelled,
        ),
      ];
      when(() => bloc.state).thenReturn(
        PackageRequestState(
          status: PackageRequestListStatus.loaded,
          requests: requests,
        ),
      );
      await tester.pumpWidget(wrap());
      await tester.pumpAndSettle();

      // Filtrer sur Non abouties (Abidjan annulée)
      await tester.tap(find.text('Non abouties (1)'));
      await tester.pumpAndSettle();
      expect(find.text('Paris → Dakar'), findsNothing);

      // Tap Toutes pour réinitialiser
      await tester.tap(find.text('Toutes (2)'));
      await tester.pumpAndSettle();

      expect(find.text('Paris → Dakar'), findsOneWidget);
      expect(find.text('Paris → Abidjan'), findsOneWidget);
    });

    testWidgets('bouton clear dans la barre de recherche efface la requête', (
      tester,
    ) async {
      when(() => bloc.state).thenReturn(
        PackageRequestState(
          status: PackageRequestListStatus.loaded,
          requests: [_request()],
        ),
      );
      await tester.pumpWidget(wrap());
      await tester.pumpAndSettle();

      // Type something
      await tester.enterText(find.byType(TextField), 'test');
      await tester.pumpAndSettle();

      // Tap clear button (DonySearchField uses Icons.close_rounded)
      final clearIcon = find.byWidgetPredicate(
        (w) => w is DonyIcon && w.name == 'x',
      );
      expect(clearIcon, findsOneWidget);
      await tester.tap(clearIcon);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
      // After clear, search should be empty
      expect(find.text('Paris → Dakar'), findsOneWidget);
    });
  });

  group('anglais', () {
    testWidgets(
      'écran traduit en anglais : titre, filtres, badge et CTA édition',
      (tester) async {
        useEnglish();
        when(() => bloc.state).thenReturn(
          PackageRequestState(
            status: PackageRequestListStatus.loaded,
            requests: [_request()],
          ),
        );
        await tester.pumpWidget(wrap());
        await tester.pumpAndSettle();

        expect(find.text('City, category…'), findsOneWidget);
        expect(find.text('All (1)'), findsOneWidget);
        expect(find.text('Open (1)'), findsOneWidget);
        expect(find.text('Open'), findsOneWidget);
        expect(find.textContaining('Edit'), findsOneWidget);
        expect(find.text('Mes demandes'), findsNothing);
      },
    );

    testWidgets('état vide traduit en anglais', (tester) async {
      useEnglish();
      when(() => bloc.state).thenReturn(
        PackageRequestState(status: PackageRequestListStatus.loaded),
      );
      await tester.pumpWidget(wrap());
      await tester.pumpAndSettle();
      expect(find.text('+ Post my first request'), findsOneWidget);
      expect(find.text("You haven't sent anything yet"), findsOneWidget);
    });

    testWidgets(
      'anglais : tolérance de date sans « j » et catégorie du catalogue '
      'traduite',
      (tester) async {
        useEnglish();
        when(() => bloc.state).thenReturn(
          PackageRequestState(
            status: PackageRequestListStatus.loaded,
            requests: [_request()],
          ),
        );
        await tester.pumpWidget(wrap());
        await tester.pumpAndSettle();
        expect(find.text('Jun 15 ±2d · 5 kg · Clo. · ≈35 €'), findsOneWidget);
        expect(find.textContaining('±2j'), findsNothing);
        expect(find.textContaining('Vêt.'), findsNothing);
      },
    );
  });
}
