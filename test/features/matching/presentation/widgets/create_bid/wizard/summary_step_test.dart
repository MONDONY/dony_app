import 'package:dony/core/design/design_system.dart';
import 'package:dony/features/matching/bloc/create_bid_missing_fields.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/presentation/widgets/create_bid/wizard/create_bid_wizard_scaffold.dart';
import 'package:dony/features/matching/presentation/widgets/create_bid/wizard/summary_step.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../../../helpers/app_fonts.dart';
import '../../../../../../helpers/l10n_test_helpers.dart';

const _all = [
  BidPaymentMethod.stripe,
  BidPaymentMethod.mobileMoney,
  BidPaymentMethod.cash,
];

void main() {
  late ValueNotifier<BidPaymentMethod> method;
  late ValueNotifier<bool> submitting;
  late List<CreateBidStep> edits;
  late int promoTaps;
  late int payTaps;
  late int previousTaps;

  setUp(() {
    method = ValueNotifier(BidPaymentMethod.stripe);
    submitting = ValueNotifier(false);
    edits = [];
    promoTaps = 0;
    payTaps = 0;
    previousTaps = 0;
    addTearDown(() {
      method.dispose();
      submitting.dispose();
    });
  });

  List<SummaryTile> tiles(AppLocalizations l) => const [
    SummaryTile(label: 'Poids', value: '5 kg', step: CreateBidStep.weight),
    SummaryTile(
      label: 'Colis',
      value: 'Vêtements · 2 photos',
      step: CreateBidStep.parcel,
    ),
    SummaryTile(
      label: 'Destinataire',
      value: 'Awa Diallo',
      step: CreateBidStep.recipient,
    ),
    SummaryTile(
      label: 'Valeur',
      value: '120 € · douane signée',
      step: CreateBidStep.recipient,
    ),
  ];

  /// Comme l'écran : le libellé du total et celui du bouton suivent le moyen.
  Widget screen({
    List<BidPaymentMethod> methods = _all,
    bool negotiation = false,
    Locale locale = AppL10n.fr,
    double textScale = 1,
    String? proposalAmount,
    ValueListenable<bool>? locked,
    SummaryPromo? promo,
    VoidCallback? onRemovePromo,
  }) => MaterialApp(
    theme: AppTheme.light(),
    locale: locale,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(
        context,
      ).copyWith(textScaler: TextScaler.linear(textScale)),
      child: child!,
    ),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Builder(
      builder: (context) {
        final l = context.l10n;
        return CreateBidWizardScaffold(
          step: CreateBidStep.summary,
          routeLabel: 'Paris → Dakar',
          onClose: () {},
          onBack: () {},
          body: ValueListenableBuilder<BidPaymentMethod>(
            valueListenable: method,
            builder: (context, m, _) => SummaryStep(
              tiles: tiles(l),
              methods: methods,
              method: method,
              totalLabel: summaryTotalLabel(l, m),
              totalAmount: proposalAmount == null ? '47,50 €' : null,
              priceDetail: const Text('détail du prix'),
              notices: const Text('les avis'),
              onPromo: () => promoTaps++,
              promo: promo,
              onRemovePromo: onRemovePromo,
              onEdit: edits.add,
              negotiation: negotiation,
              proposalAmount: proposalAmount,
              locked: locked,
            ),
          ),
          bottom: ValueListenableBuilder<BidPaymentMethod>(
            valueListenable: method,
            builder: (context, m, _) => SummaryBottomBar(
              ctaLabel: summaryCtaLabel(
                l,
                m,
                '47,50 €',
                negotiation: negotiation,
              ),
              onPay: () => payTaps++,
              onPrevious: () => previousTaps++,
              submitting: submitting,
            ),
          ),
        );
      },
    ),
  );

  Future<void> pump(
    WidgetTester tester,
    Widget w, {
    Size size = const Size(390, 1400),
  }) async {
    tester.view.physicalSize = size * 3;
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(w);
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  Finder card(BidPaymentMethod m) => find.byKey(Key('summary-pay-${m.name}'));

  Color? cardColor(WidgetTester tester, BidPaymentMethod m) {
    final box = tester.widget<AnimatedContainer>(
      find.descendant(of: card(m), matching: find.byType(AnimatedContainer)),
    );
    return (box.decoration! as BoxDecoration).color;
  }

  testWidgets('3 moyens → 3 cartes ; carte choisie par défaut : fond '
      'cs.primary, coche, texte long', (tester) async {
    await pump(tester, screen());

    expect(find.text('Tout est bon ?'), findsOneWidget);
    expect(find.text('Comment voulez-vous payer ?'), findsOneWidget);
    for (final m in _all) {
      expect(card(m), findsOneWidget);
    }
    final primary = AppTheme.light().colorScheme.primary;
    expect(cardColor(tester, BidPaymentMethod.stripe), primary);
    expect(cardColor(tester, BidPaymentMethod.cash), isNot(primary));
    expect(
      find.descendant(
        of: card(BidPaymentMethod.stripe),
        matching: find.byKey(const Key('summary-pay-check')),
      ),
      findsOneWidget,
    );
    expect(find.byKey(const Key('summary-pay-check')), findsOneWidget);
    expect(
      find.text(
        'Bloqué par Yadony, versé au voyageur à la livraison. Remboursé si '
        "le colis n'arrive pas.",
      ),
      findsOneWidget,
    );
    expect(find.text('Argent protégé par Yadony'), findsNothing);
    expect(find.text("Après l'accord du voyageur"), findsOneWidget);
    expect(find.text('En main propre, sans protection'), findsOneWidget);
    expect(find.text('Total par carte, frais inclus'), findsOneWidget);
    expect(find.text('47,50 €'), findsOneWidget);
    expect(find.text('Payer 47,50 €'), findsOneWidget);
    expect(find.byKey(const Key('summary-previous-button')), findsOneWidget);
  });

  testWidgets('les cartes forment un groupe radio pour le lecteur '
      "d'écran", (tester) async {
    final handle = tester.ensureSemantics();
    await pump(tester, screen());

    expect(
      tester.getSemantics(card(BidPaymentMethod.stripe)),
      matchesSemantics(
        label:
            'Carte\nBloqué par Yadony, versé au voyageur à la livraison. '
            "Remboursé si le colis n'arrive pas.",
        isInMutuallyExclusiveGroup: true,
        hasCheckedState: true,
        isChecked: true,
        hasTapAction: true,
      ),
    );
    expect(
      tester.getSemantics(card(BidPaymentMethod.cash)),
      matchesSemantics(
        label: 'Espèces\nEn main propre, sans protection',
        isInMutuallyExclusiveGroup: true,
        hasCheckedState: true,
        hasTapAction: true,
      ),
    );
    handle.dispose();
  });

  testWidgets('toucher « Espèces » → elle passe en bleu, texte long espèces, '
      '« Total en espèces », bouton « Envoyer ma demande »', (tester) async {
    await pump(tester, screen());

    await tester.tap(card(BidPaymentMethod.cash));
    await pump(tester, screen());

    expect(method.value, BidPaymentMethod.cash);
    final primary = AppTheme.light().colorScheme.primary;
    expect(cardColor(tester, BidPaymentMethod.cash), primary);
    expect(cardColor(tester, BidPaymentMethod.stripe), isNot(primary));
    expect(
      find.text(
        'Vous payez le voyageur à la remise du colis. Yadony ne peut pas '
        'vous rembourser.',
      ),
      findsOneWidget,
    );
    expect(find.text('Argent protégé par Yadony'), findsOneWidget);
    expect(find.text('Total en espèces'), findsOneWidget);
    expect(find.text('Envoyer ma demande'), findsOneWidget);
    expect(find.text('Payer 47,50 €'), findsNothing);
  });

  testWidgets('mobile money choisi : opérateurs dans sa carte, « Total par '
      'mobile money »', (tester) async {
    final handle = tester.ensureSemantics();
    method.value = BidPaymentMethod.mobileMoney;
    await pump(tester, screen());

    // Les opérateurs restent lisibles au lecteur d'écran.
    expect(find.bySemanticsLabel('Orange Money'), findsOneWidget);
    expect(find.bySemanticsLabel('MTN'), findsOneWidget);
    handle.dispose();

    expect(
      find.descendant(
        of: card(BidPaymentMethod.mobileMoney),
        matching: find.byType(OperatorChips),
      ),
      findsOneWidget,
    );
    expect(find.text('Orange Money'), findsOneWidget);
    expect(
      find.text(
        'Vous recevez la demande de paiement sur votre téléphone quand le '
        'voyageur accepte.',
      ),
      findsOneWidget,
    );
    expect(find.text('Total par mobile money'), findsOneWidget);
    expect(find.text('Envoyer ma demande'), findsOneWidget);
  });

  group('mobile money : compte africain nécessaire', () {
    const notice = Key('summary-mobile-money-account-notice');

    testWidgets('trajet en mobile money seul : avertissement affiché '
        'd\'office, avant l\'envoi', (tester) async {
      method.value = BidPaymentMethod.mobileMoney;
      await pump(tester, screen(methods: [BidPaymentMethod.mobileMoney]));

      expect(find.byKey(notice), findsOneWidget);
      expect(
        find.textContaining('Compte mobile money africain nécessaire'),
        findsOneWidget,
      );
      expect(
        find.textContaining('Un proche peut payer avec le sien.'),
        findsOneWidget,
      );
    });

    testWidgets('suit le moyen choisi : absent par carte et en espèces', (
      tester,
    ) async {
      await pump(tester, screen());
      expect(find.byKey(notice), findsNothing);

      await tester.tap(card(BidPaymentMethod.mobileMoney));
      await tester.pumpAndSettle();
      expect(find.byKey(notice), findsOneWidget);

      await tester.tap(card(BidPaymentMethod.cash));
      await tester.pumpAndSettle();
      expect(find.byKey(notice), findsNothing);
    });
  });

  testWidgets('trajet espèces seules → une seule carte, déjà choisie', (
    tester,
  ) async {
    // L'écran part de la carte bancaire : le récapitulatif ramène le choix
    // sur le seul moyen disponible.
    await pump(tester, screen(methods: const [BidPaymentMethod.cash]));

    expect(card(BidPaymentMethod.cash), findsOneWidget);
    expect(card(BidPaymentMethod.stripe), findsNothing);
    expect(card(BidPaymentMethod.mobileMoney), findsNothing);
    expect(method.value, BidPaymentMethod.cash);
    expect(
      cardColor(tester, BidPaymentMethod.cash),
      AppTheme.light().colorScheme.primary,
    );
    expect(find.byKey(const Key('summary-pay-check')), findsOneWidget);
    expect(find.text('Total en espèces'), findsOneWidget);
    expect(find.text('Envoyer ma demande'), findsOneWidget);
  });

  test('defaultSummaryMethod : la carte si possible, sinon les espèces, '
      'sinon le premier', () {
    expect(defaultSummaryMethod(_all), BidPaymentMethod.stripe);
    // Espèces avant mobile money quand la carte manque, comme l'ancien
    // formulaire (zone CFA : espèces + mobile money).
    expect(
      defaultSummaryMethod(const [
        BidPaymentMethod.mobileMoney,
        BidPaymentMethod.cash,
      ]),
      BidPaymentMethod.cash,
    );
    expect(
      defaultSummaryMethod(const [BidPaymentMethod.mobileMoney]),
      BidPaymentMethod.mobileMoney,
    );
    expect(
      defaultSummaryMethod(const [BidPaymentMethod.cash]),
      BidPaymentMethod.cash,
    );
    // L'appelant garantit une liste non vide.
    expect(() => defaultSummaryMethod(const []), throwsAssertionError);
    expect(
      () => SummaryStep(
        tiles: const [],
        methods: const [],
        method: method,
        totalLabel: '',
        totalAmount: null,
        priceDetail: const SizedBox(),
        notices: const SizedBox(),
        onPromo: () {},
        onEdit: (_) {},
      ),
      throwsAssertionError,
    );
  });

  testWidgets('toucher la tuile Destinataire → onEdit(recipient)', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pump(tester, screen());

    expect(find.text('Awa Diallo'), findsOneWidget);
    expect(find.text('Vêtements · 2 photos'), findsOneWidget);
    final tile = find.byKey(const Key('summary-tile-2'));
    expect(
      tester.getSemantics(tile),
      matchesSemantics(
        label: 'Modifier Destinataire',
        value: 'Awa Diallo',
        isButton: true,
        // Annoncée active : elle se désactive pendant l'envoi.
        hasEnabledState: true,
        isEnabled: true,
        hasTapAction: true,
      ),
    );
    expect(tester.getSize(tile).height, 74);

    await tester.tap(tile);
    await tester.pump();
    expect(edits, [CreateBidStep.recipient]);

    await tester.tap(find.byKey(const Key('summary-tile-0')));
    await tester.pump();
    expect(edits.last, CreateBidStep.weight);
    handle.dispose();
  });

  testWidgets('« Voir le détail » déplie le détail du prix ; « + Code '
      'promo » appelle onPromo', (tester) async {
    await pump(tester, screen());

    expect(find.text('détail du prix'), findsNothing);
    await tester.tap(find.text('Voir le détail'));
    await pump(tester, screen());
    expect(find.text('détail du prix'), findsOneWidget);
    await tester.tap(find.text('Voir le détail'));
    await pump(tester, screen());
    expect(find.text('détail du prix'), findsNothing);

    await tester.tap(find.text('+ Code promo'));
    await tester.pump();
    expect(promoTaps, 1);
    expect(find.text('les avis'), findsOneWidget);
  });

  testWidgets('sans montant (négociation) : pas de ligne de total', (
    tester,
  ) async {
    await pump(
      tester,
      MaterialApp(
        theme: AppTheme.light(),
        locale: AppL10n.fr,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SingleChildScrollView(
            child: SummaryStep(
              tiles: const [],
              methods: _all,
              method: method,
              totalLabel: 'Total par carte, frais inclus',
              totalAmount: null,
              priceDetail: const Text('détail du prix'),
              notices: const SizedBox.shrink(),
              onPromo: () {},
              onEdit: (_) {},
            ),
          ),
        ),
      ),
    );
    expect(find.text('Total par carte, frais inclus'), findsNothing);
    expect(find.text('Voir le détail'), findsNothing);
    expect(find.text('+ Code promo'), findsOneWidget);
  });

  group('proposition de prix', () {
    testWidgets('« Votre proposition » à la place du total, pas de code '
        'promo ; la ligne ramène à l\'écran 1', (tester) async {
      await pump(tester, screen(negotiation: true, proposalAmount: '45,00 €'));

      expect(find.text('Votre proposition'), findsOneWidget);
      expect(find.text('45,00 €'), findsOneWidget);
      expect(find.byKey(const Key('summary-total-amount')), findsNothing);
      expect(find.byKey(const Key('summary-promo-link')), findsNothing);
      expect(find.text('Voir le détail'), findsNothing);

      await tester.tap(find.byKey(const Key('summary-proposal-row')));
      await tester.pump();
      expect(edits, [CreateBidStep.weight]);
    });

    testWidgets('en anglais : « Your offer »', (tester) async {
      await pump(
        tester,
        screen(negotiation: true, proposalAmount: '€45.00', locale: AppL10n.en),
      );
      expect(find.text('Your offer'), findsOneWidget);
    });

    testWidgets('ligne du prix proposé : cible de 44 px', (tester) async {
      await pump(tester, screen(negotiation: true, proposalAmount: '45,00 €'));
      expect(
        tester.getSize(find.byKey(const Key('summary-proposal-row'))).height,
        greaterThanOrEqualTo(44),
      );
    });
  });

  testWidgets('envoi en cours : tuiles, ligne du prix proposé et « Précédent » '
      'inactifs', (tester) async {
    final locked = ValueNotifier<bool>(false);
    addTearDown(locked.dispose);
    await pump(
      tester,
      screen(negotiation: true, proposalAmount: '45,00 €', locked: locked),
    );

    locked.value = true;
    submitting.value = true;
    await tester.pump();

    await tester.tap(find.byKey(const Key('summary-tile-0')));
    await tester.tap(find.byKey(const Key('summary-proposal-row')));
    await tester.pump();
    expect(edits, isEmpty);
    final previous = tester.widget<DonyButton>(
      find.byKey(const Key('summary-previous-button')),
    );
    expect(previous.onPressed, isNull);

    // Envoi terminé (refus, erreur) : tout redevient actif.
    locked.value = false;
    submitting.value = false;
    await tester.pump();
    await tester.tap(find.byKey(const Key('summary-tile-0')));
    await tester.pump();
    expect(edits, [CreateBidStep.weight]);
  });

  group('bouton', () {
    testWidgets('négociation → « Envoyer ma proposition »', (tester) async {
      await pump(tester, screen(negotiation: true));
      expect(find.text('Envoyer ma proposition'), findsOneWidget);
      expect(find.text('Payer 47,50 €'), findsNothing);
      // Rien n'est bloqué avant l'accord du voyageur : la carte le dit.
      expect(
        find.text(
          'Payé par carte une fois votre prix accepté, puis bloqué par '
          "Yadony jusqu'à la confirmation de la livraison.",
        ),
        findsOneWidget,
      );
      expect(
        find.textContaining('versé au voyageur à la livraison'),
        findsNothing,
      );
    });

    testWidgets('« Payer » puis « Précédent » appellent leurs actions ; '
        'envoi en cours : chargement, bouton inactif', (tester) async {
      await pump(tester, screen());

      await tester.tap(find.text('Payer 47,50 €'));
      await tester.tap(find.byKey(const Key('summary-previous-button')));
      await tester.pump();
      expect(payTaps, 1);
      expect(previousTaps, 1);

      submitting.value = true;
      await tester.pump();
      final pay = tester.widget<DonyButton>(
        find.byKey(const Key('summary-pay-button')),
      );
      expect(pay.isLoading, isTrue);
      expect(pay.onPressed, isNull);
    });

    test('summaryCtaLabel', () {
      final fr = lookupAppLocalizations(AppL10n.fr);
      expect(
        summaryCtaLabel(
          fr,
          BidPaymentMethod.stripe,
          '47,50 €',
          negotiation: false,
        ),
        'Payer 47,50 €',
      );
      expect(
        summaryCtaLabel(
          fr,
          BidPaymentMethod.mobileMoney,
          '47,50 €',
          negotiation: false,
        ),
        'Envoyer ma demande',
      );
      expect(
        summaryCtaLabel(
          fr,
          BidPaymentMethod.cash,
          '47,50 €',
          negotiation: false,
        ),
        'Envoyer ma demande',
      );
      expect(
        summaryCtaLabel(
          fr,
          BidPaymentMethod.stripe,
          '47,50 €',
          negotiation: true,
        ),
        'Envoyer ma proposition',
      );
      expect(
        summaryTotalLabel(fr, BidPaymentMethod.stripe),
        'Total par carte, frais inclus',
      );
    });

    for (final (locale, labels) in [
      (AppL10n.fr, ['Payer 47,50 €', 'Envoyer ma demande', 'Précédent']),
      (AppL10n.en, ['Pay €47.50', 'Send my request', 'Previous']),
    ]) {
      testWidgets('360 dp, ${locale.languageCode} : libellés sur une ligne, '
          'sans réduction', (tester) async {
        if (locale == AppL10n.en) enableEnglish();
        await loadAppFonts();
        for (final label in labels.take(2)) {
          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.light(),
              locale: locale,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: Center(
                  child: SizedBox(
                    width: 320,
                    child: SummaryBottomBar(
                      ctaLabel: label,
                      onPay: () {},
                      onPrevious: () {},
                      submitting: ValueNotifier(false),
                    ),
                  ),
                ),
              ),
            ),
          );
          expect(tester.takeException(), isNull);
          expect(find.text(label), findsOneWidget);
          // « Précédent » : flèche ronde sur la même ligne, libellé gardé pour
          // le lecteur d'écran.
          expect(find.text(labels[2]), findsNothing);
          expect(find.byTooltip(labels[2]), findsOneWidget);
          expect(tester.getSize(find.byType(SummaryBottomBar)).height, 54);
          for (final button in find.byType(DonyButton).evaluate()) {
            final fitted = find.descendant(
              of: find.byWidget(button.widget),
              matching: find.byType(FittedBox),
            );
            final text = find.descendant(
              of: find.byWidget(button.widget),
              matching: find.byType(Text),
            );
            expect(
              tester.getSize(text).width,
              lessThanOrEqualTo(tester.getSize(fitted).width),
            );
            expect(tester.getSize(find.byWidget(button.widget)).height, 54);
          }
        }
      });
    }
  });

  test('promoGainLabel : le code déjà affiché à côté n\'est pas répété', () {
    final l = lookupAppLocalizations(AppL10n.fr);
    expect(
      promoGainLabel(l, 'roue-l4pu', 'Code ROUE-L4PU : 50 % de réduction'),
      '50 % de réduction',
    );
    expect(promoGainLabel(l, 'X1', 'Code X1: 5% off'), '5% off');
    expect(promoGainLabel(l, 'X1', 'Offre de Noël'), 'Offre de Noël');
    expect(promoGainLabel(l, 'X1', 'Code X1'), 'Code appliqué');
    expect(promoGainLabel(l, 'X1', null), 'Code appliqué');
  });

  testWidgets('code appliqué, 390 dp : total calé à droite, son libellé garde '
      'une seule ligne', (tester) async {
    await loadAppFonts();
    await pump(
      tester,
      screen(
        promo: const SummaryPromo(
          code: 'WELCOME10',
          gain: '10 % de réduction',
          originalTotal: '52,80 €',
          saved: '−5,30 €',
        ),
        onRemovePromo: () {},
      ),
    );
    final amount = find.byKey(const Key('summary-total-amount'));
    expect(tester.getRect(amount).right, closeTo(370, 0.5));
    final label = find.text('Total par carte, frais inclus');
    expect(tester.getSize(label).height, lessThan(30));
    // Côte à côte : l'ancien prix à gauche du nouveau.
    expect(
      tester.getRect(find.byKey(const Key('summary-original-total'))).right,
      lessThan(tester.getRect(amount).left),
    );
  });

  for (final (width, scale) in [(360.0, 1.0), (320.0, 1.0), (360.0, 2.0)]) {
    testWidgets('code appliqué, $width dp, texte × $scale : rien ne déborde, '
        'la croix retire', (tester) async {
      await loadAppFonts();
      var removed = 0;
      await pump(
        tester,
        screen(
          textScale: scale,
          promo: const SummaryPromo(
            code: 'ROUE-USER-L4PU',
            gain: '50 % de réduction sur les frais Yadony',
            originalTotal: '1 054 300 F CFA',
            saved: '−105 400 F CFA',
          ),
          onRemovePromo: () => removed++,
        ),
        size: Size(width, 2200),
      );
      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('summary-promo-link')), findsNothing);
      final remove = find.byKey(const Key('summary-promo-remove'));
      await tester.ensureVisible(remove);
      await tester.pump();
      await tester.tap(remove);
      expect(removed, 1);
    });
  }

  testWidgets('390 × 844, 3 moyens, carte choisie : tuiles et cartes de '
      'paiement visibles sans défiler', (tester) async {
    await loadAppFonts();
    tester.view.padding = const FakeViewPadding(top: 47 * 3, bottom: 34 * 3);
    await pump(tester, screen(), size: const Size(390, 844));

    expect(tester.takeException(), isNull);
    final barTop = tester
        .getTopLeft(find.byKey(const Key('step-wizard-bottom-bar')))
        .dy;
    expect(
      tester.getBottomLeft(card(BidPaymentMethod.cash)).dy,
      lessThan(barTop),
    );
    expect(
      tester.getBottomLeft(find.byKey(const Key('summary-tile-3'))).dy,
      lessThan(barTop),
    );
  });

  for (final locale in [AppL10n.fr, AppL10n.en]) {
    testWidgets('texte à 200 %, ${locale.languageCode} : tuiles et cartes de '
        'paiement sans débordement', (tester) async {
      await pump(
        tester,
        screen(locale: locale, textScale: 2),
        size: const Size(360, 2400),
      );
      expect(tester.takeException(), isNull);
      // Les tuiles grandissent au lieu de couper leur valeur.
      final tile = tester.getSize(find.byKey(const Key('summary-tile-0')));
      expect(tile.height, greaterThan(74));
      // Les deux tuiles d'une même ligne gardent la même hauteur.
      expect(
        tester.getSize(find.byKey(const Key('summary-tile-1'))).height,
        tile.height,
      );
      // Les moyens choisis ou non restent touchables.
      await tester.tap(card(BidPaymentMethod.cash));
      await tester.pump(const Duration(milliseconds: 300));
      expect(method.value, BidPaymentMethod.cash);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('en anglais : titres et textes', (tester) async {
    enableEnglish();
    await pump(tester, screen(locale: AppL10n.en));

    expect(find.text('All good?'), findsOneWidget);
    expect(find.text('How do you want to pay?'), findsOneWidget);
    expect(find.text('Card total, fees included'), findsOneWidget);
    expect(find.text('Pay 47,50 €'), findsOneWidget);
    expect(find.text('+ Promo code'), findsOneWidget);
  });

  testWidgets('SummaryNotices : voyageur particulier, contrôle à la remise, '
      'avertissement espèces seulement en espèces', (tester) async {
    Future<void> show(BidPaymentMethod m, {required bool individual}) => pump(
      tester,
      MaterialApp(
        theme: AppTheme.light(),
        locale: AppL10n.fr,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SummaryNotices(
            method: m,
            individualTraveler: individual,
            negotiation: false,
          ),
        ),
      ),
    );

    await show(BidPaymentMethod.cash, individual: true);
    expect(find.byKey(const Key('summary-notice-individual')), findsOneWidget);
    expect(find.byKey(const Key('summary-notice-handover')), findsOneWidget);
    expect(find.byType(CashEscrowWarning), findsOneWidget);

    await show(BidPaymentMethod.stripe, individual: false);
    expect(find.byKey(const Key('summary-notice-individual')), findsNothing);
    expect(find.byType(CashEscrowWarning), findsNothing);
  });

  // En dernier : les vraies polices, une fois chargées, changent les mesures
  // des tests qui suivent.
  for (final (locale, title) in [
    (AppL10n.fr, 'Compte mobile money africain nécessaire'),
    (AppL10n.en, 'African mobile money account required'),
  ]) {
    testWidgets('360 dp, texte à 200 %, ${locale.languageCode} : avertissement '
        'mobile money lisible '
        'sans débordement', (tester) async {
      if (locale == AppL10n.en) enableEnglish();
      await loadAppFonts();
      method.value = BidPaymentMethod.mobileMoney;
      await pump(
        tester,
        screen(locale: locale, textScale: 2),
        size: const Size(360, 3200),
      );
      expect(find.textContaining(title), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
