import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/features/referral/bloc/referral_bloc.dart';
import 'package:dony/features/referral/data/models/referee.dart';
import 'package:dony/features/referral/data/models/referral_info.dart';
import 'package:dony/features/referral/presentation/widgets/referral_reward_sheets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/app_fonts.dart';
import '../../../helpers/l10n_test_helpers.dart';

class _MockReferralBloc extends MockBloc<ReferralEvent, ReferralState>
    implements ReferralBloc {}

class _FakeReferralEvent extends Fake implements ReferralEvent {}

const _info = ReferralInfo(
  code: 'ABOU1890',
  shareUrl: 'https://yadony.com/r/ABOU1890',
  totalInvited: 1,
  signedUp: 1,
  rewarded: 0,
  hasBeenReferred: false,
  activeVoucherCount: 0,
);

const _referee = Referee(
  invitationId: 'inv-1',
  displayName: 'Fatou D.',
  status: RefereeStatus.firstDelivery,
  rewardStatus: RewardStatus.available,
);

const _feeInfo = ReferralInfo(
  code: 'JEAN1234',
  shareUrl: 'https://yadony.com/r/JEAN1234',
  totalInvited: 1,
  signedUp: 1,
  rewarded: 0,
  hasBeenReferred: false,
  activeVoucherCount: 0,
  rewardWalletAmount: 7,
  rewardWalletCurrency: 'EUR',
  rewardDiscountPercent: 2,
  rewardFeeDiscountPercent: 60,
  codeValidityMonths: 2,
);

// Conditions figées au premier envoi livré : 80 % des frais, 5 €, 6 mois,
// alors que le barème courant dit 60 %, 7 € et 2 mois.
const _frozenFeeReferee = Referee(
  invitationId: 'inv-1',
  displayName: 'Fatou D.',
  status: RefereeStatus.firstDelivery,
  rewardStatus: RewardStatus.available,
  offeredFeeDiscountPercent: 80,
  offeredWalletAmount: 5,
  offeredDiscountPercent: 3,
  offeredValidityMonths: 6,
);

/// Nombre de lignes d'un texte rendu (une boîte de sélection par ligne).
int _lineCount(WidgetTester tester, Finder text) {
  final paragraph = tester.renderObject<RenderParagraph>(text);
  final length = tester.widget<Text>(text).data!.length;
  return paragraph
      .getBoxesForSelection(TextSelection(baseOffset: 0, extentOffset: length))
      .length;
}

Finder _normalized(String text) => find.byWidgetPredicate(
  (w) => w is Text && w.data?.replaceAll(RegExp(r'\s'), ' ') == text,
);

void main() {
  late _MockReferralBloc bloc;
  late StreamController<ReferralState> states;

  setUpAll(() async {
    registerFallbackValue(_FakeReferralEvent());
    await initializeDateFormatting('fr_FR');
  });

  setUp(() {
    bloc = _MockReferralBloc();
    states = StreamController<ReferralState>.broadcast();
    whenListen(
      bloc,
      states.stream,
      initialState: const ReferralLoaded(_info, referees: [_referee]),
    );
  });

  tearDown(() => states.close());

  Future<Referee?> Function()? opener;

  Future<void> openChoice(
    WidgetTester tester, {
    Referee referee = _referee,
    ReferralInfo info = _info,
    bool hasCompletedTrip = false,
    ThemeData? theme,
  }) async {
    Referee? result;
    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () async {
                  result = await ReferralRewardChoiceSheet.show(
                    context,
                    bloc: bloc,
                    referee: referee,
                    info: info,
                    hasCompletedTrip: hasCompletedTrip,
                  );
                },
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    opener = () async => result;
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  group('feuille de choix', () {
    testWidgets('titre, nom du filleul, deux options et la mention', (
      tester,
    ) async {
      await openChoice(tester);

      expect(find.text('Choisissez votre récompense'), findsOneWidget);
      expect(
        find.text("Merci d'avoir invité Fatou D. Ce choix est définitif."),
        findsOneWidget,
      );
      expect(_normalized('5 € sur mon solde'), findsOneWidget);
      expect(_normalized('-5 % sur mon prochain envoi'), findsOneWidget);
      expect(
        find.text(
          'Le solde Yadony sert à régler les frais de service Yadony des demandes '
          "payées en espèces. Il n'est pas retirable en espèces.",
        ),
        findsOneWidget,
      );
    });

    testWidgets('le libellé du bouton suit l\'option choisie', (tester) async {
      await openChoice(tester);

      expect(_normalized('Recevoir 5 €'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('referral-choice-code')));
      await tester.pumpAndSettle();
      expect(_normalized('Recevoir mon code -5 %'), findsOneWidget);
      expect(_normalized('Recevoir 5 €'), findsNothing);
    });

    testWidgets('le bouton envoie le choix sélectionné', (tester) async {
      await openChoice(tester);

      await tester.tap(find.byKey(const ValueKey('referral-choice-code')));
      await tester.pumpAndSettle();
      await tester.tap(_normalized('Recevoir mon code -5 %'));
      await tester.pump();

      final event =
          verify(
                () => bloc.add(captureAny(that: isA<ReferralRewardChosen>())),
              ).captured.single
              as ReferralRewardChosen;
      expect(event.invitationId, 'inv-1');
      expect(event.choice, RewardChoice.discountCode);
    });

    testWidgets('pendant l\'envoi : bouton en chargement, aucun second envoi', (
      tester,
    ) async {
      await openChoice(tester);

      states.add(
        const ReferralLoaded(
          _info,
          referees: [_referee],
          choosingInvitationId: 'inv-1',
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await tester.tap(
        find.byType(CircularProgressIndicator),
        warnIfMissed: false,
      );
      await tester.pump();
      verifyNever(() => bloc.add(any(that: isA<ReferralRewardChosen>())));
    });

    testWidgets('choix accepté : la feuille se ferme avec le filleul', (
      tester,
    ) async {
      await openChoice(tester);
      const updated = Referee(
        invitationId: 'inv-1',
        rewardStatus: RewardStatus.chosen,
        rewardChoice: RewardChoice.walletCredit,
        walletAmount: 5,
      );

      states.add(
        const ReferralLoaded(_info, referees: [updated], rewardResult: updated),
      );
      await tester.pumpAndSettle();

      expect(find.text('Choisissez votre récompense'), findsNothing);
      expect(await opener!(), updated);
    });

    testWidgets('409 déjà choisie : la feuille se ferme', (tester) async {
      await openChoice(tester);

      states.add(
        const ReferralLoaded(
          _info,
          rewardError: ConflictException(
            'x',
            code: 'referral-reward-already-chosen',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Choisissez votre récompense'), findsNothing);
      expect(await opener!(), isNull);
    });

    testWidgets('en anglais : options et bouton traduits', (tester) async {
      useEnglish();
      await openChoice(tester);

      expect(find.text('Choose your reward'), findsOneWidget);
      expect(_normalized('€5 on my balance'), findsOneWidget);
      expect(_normalized('Get €5'), findsOneWidget);
    });
  });

  group('remise sur les frais', () {
    testWidgets('valeurs figées du filleul, pas le barème courant', (
      tester,
    ) async {
      await openChoice(tester, referee: _frozenFeeReferee, info: _feeInfo);

      expect(_normalized('Jusqu\'à -80 % sur mes frais'), findsOneWidget);
      expect(_normalized('5 € sur mon solde'), findsOneWidget);
      expect(
        find.text(
          'Pour envoyer un colis. Un code personnel, valable 6 mois, une '
          'fois. Des frais minimum s\'appliquent.',
        ),
        findsOneWidget,
      );
      expect(
        find.text(
          'Pour les voyageurs : sert à régler les frais des colis payés en '
          'espèces. Non retirable.',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('60'), findsNothing);
      expect(find.textContaining('7 €'), findsNothing);
      expect(find.textContaining('prochain envoi'), findsNothing);
    });

    testWidgets('sans trajet publié : le code est présélectionné', (
      tester,
    ) async {
      await openChoice(tester, referee: _frozenFeeReferee, info: _feeInfo);

      expect(_normalized('Recevoir mon code'), findsOneWidget);
      expect(_normalized('Recevoir 5 €'), findsNothing);
    });

    testWidgets('trajet déjà publié : le solde est présélectionné', (
      tester,
    ) async {
      await openChoice(
        tester,
        referee: _frozenFeeReferee,
        info: _feeInfo,
        hasCompletedTrip: true,
      );

      expect(_normalized('Recevoir 5 €'), findsOneWidget);
      expect(_normalized('Recevoir mon code'), findsNothing);
    });

    testWidgets('le bouton envoie le choix touché', (tester) async {
      await openChoice(tester, referee: _frozenFeeReferee, info: _feeInfo);

      await tester.tap(find.byKey(const ValueKey('referral-choice-wallet')));
      await tester.pumpAndSettle();
      await tester.tap(_normalized('Recevoir 5 €'));
      await tester.pump();

      final event =
          verify(
                () => bloc.add(captureAny(that: isA<ReferralRewardChosen>())),
              ).captured.single
              as ReferralRewardChosen;
      expect(event.choice, RewardChoice.walletCredit);
    });

    testWidgets('ligne figée en mode prix : texte d\'avant, durée figée', (
      tester,
    ) async {
      await openChoice(
        tester,
        referee: const Referee(
          invitationId: 'inv-1',
          status: RefereeStatus.firstDelivery,
          rewardStatus: RewardStatus.available,
          offeredWalletAmount: 5,
          offeredDiscountPercent: 5,
          offeredValidityMonths: 1,
        ),
        info: _feeInfo,
      );

      expect(_normalized('-5 % sur mon prochain envoi'), findsOneWidget);
      expect(
        find.text(
          'Un code personnel à saisir au paiement. Valable 1 mois, une fois.',
        ),
        findsOneWidget,
      );
      // Mode prix : le solde reste présélectionné, comme avant.
      expect(_normalized('Recevoir 5 €'), findsOneWidget);
    });

    testWidgets('en anglais : textes et pluriel', (tester) async {
      useEnglish();
      await openChoice(tester, referee: _frozenFeeReferee, info: _feeInfo);

      expect(_normalized('Up to 80% off my fees'), findsOneWidget);
      expect(
        find.text(
          'To send a parcel. A personal code, valid for 6 months, single '
          'use. A minimum fee applies.',
        ),
        findsOneWidget,
      );
      expect(_normalized('Get my code'), findsOneWidget);
    });

    for (final english in [false, true]) {
      testWidgets('${english ? 'EN' : 'FR'} à 360 dp : libellés du bouton à '
          'leur taille normale, sur une ligne', (tester) async {
        await loadAppFonts();
        if (english) useEnglish();
        tester.view.physicalSize = const Size(360 * 3, 800 * 3);
        tester.view.devicePixelRatio = 3;
        addTearDown(tester.view.reset);
        // Valeurs les plus longues : 100 % des frais, 1 000 € de solde.
        await openChoice(
          tester,
          referee: const Referee(
            invitationId: 'inv-1',
            status: RefereeStatus.firstDelivery,
            rewardStatus: RewardStatus.available,
            offeredFeeDiscountPercent: 100,
            offeredWalletAmount: 1000,
            offeredDiscountPercent: 4,
            offeredValidityMonths: 12,
          ),
          info: _feeInfo,
          theme: AppTheme.light(),
        );

        // DonyButton rétrécit un libellé trop long (FittedBox scaleDown) au
        // lieu de déborder : le texte doit tenir à sa taille naturelle.
        void expectLabelNotShrunk() {
          final button = find.byType(DonyButton);
          final fitted = find.descendant(
            of: button,
            matching: find.byType(FittedBox),
          );
          final label = find.descendant(
            of: fitted,
            matching: find.byType(Text),
          );
          expect(
            tester.getSize(label).width,
            lessThanOrEqualTo(tester.getSize(fitted).width + 0.01),
            reason: 'libellé rétréci par le FittedBox',
          );
          expect(_lineCount(tester, label), 1);
        }

        expectLabelNotShrunk(); // code présélectionné
        final codeHeight = tester.getSize(find.byType(DonyButton)).height;
        await tester.tap(find.byKey(const ValueKey('referral-choice-wallet')));
        await tester.pumpAndSettle();
        expectLabelNotShrunk(); // solde

        expect(tester.takeException(), isNull);
        expect(tester.getSize(find.byType(DonyButton)).height, codeHeight);
      });
    }

    testWidgets('mode frais : le code est au-dessus du solde', (tester) async {
      await openChoice(tester, referee: _frozenFeeReferee, info: _feeInfo);

      final code = tester.getTopLeft(
        find.byKey(const ValueKey('referral-choice-code')),
      );
      final wallet = tester.getTopLeft(
        find.byKey(const ValueKey('referral-choice-wallet')),
      );
      expect(code.dy, lessThan(wallet.dy));
    });

    testWidgets('mode prix : le solde reste au-dessus du code', (tester) async {
      await openChoice(tester);

      final code = tester.getTopLeft(
        find.byKey(const ValueKey('referral-choice-code')),
      );
      final wallet = tester.getTopLeft(
        find.byKey(const ValueKey('referral-choice-wallet')),
      );
      expect(wallet.dy, lessThan(code.dy));
    });
  });

  group('confirmation', () {
    Future<void> pumpConfirmation(WidgetTester tester, Referee referee) =>
        tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: ReferralRewardConfirmation(referee: referee, info: _info),
            ),
          ),
        );

    testWidgets('code : le code, sa validité et une seule utilisation', (
      tester,
    ) async {
      await pumpConfirmation(
        tester,
        Referee(
          invitationId: 'inv-1',
          rewardStatus: RewardStatus.chosen,
          rewardChoice: RewardChoice.discountCode,
          discountCode: RefereeDiscountCode(
            code: 'MERCI-ABOU-7K2F',
            percent: 5,
            expiresAt: DateTime(2027, 4, 14),
          ),
        ),
      );

      expect(_normalized('Votre code -5 % est prêt'), findsOneWidget);
      expect(find.text('MERCI-ABOU-7K2F'), findsOneWidget);
      expect(find.text('Valable jusqu\'au 14 avr. 2027'), findsOneWidget);
      expect(find.text('1 utilisation'), findsOneWidget);
      expect(find.text('Copier'), findsOneWidget);
    });

    testWidgets('crédit : le montant ajouté au solde, aucun code', (
      tester,
    ) async {
      await pumpConfirmation(
        tester,
        const Referee(
          invitationId: 'inv-1',
          rewardStatus: RewardStatus.chosen,
          rewardChoice: RewardChoice.walletCredit,
          walletAmount: 5,
          walletCurrency: 'EUR',
        ),
      );

      expect(_normalized('5 € ajoutés à votre solde'), findsOneWidget);
      expect(find.text('1 utilisation'), findsNothing);
      expect(find.text('Copier'), findsNothing);
    });

    testWidgets('code en remise sur les frais : jusqu\'à -X % sur vos frais', (
      tester,
    ) async {
      await pumpConfirmation(
        tester,
        const Referee(
          invitationId: 'inv-1',
          rewardStatus: RewardStatus.chosen,
          rewardChoice: RewardChoice.discountCode,
          discountCode: RefereeDiscountCode(
            code: 'MERCI-ABOU-7K2F',
            percent: 3,
            feePercent: 80,
          ),
        ),
      );

      expect(
        _normalized('Votre code est prêt : jusqu\'à -80 % sur vos frais'),
        findsOneWidget,
      );
      expect(find.textContaining('prochain envoi'), findsNothing);
      expect(find.text('MERCI-ABOU-7K2F'), findsOneWidget);
    });

    testWidgets('sans code renvoyé : conditions promises au filleul', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: ReferralRewardConfirmation(
              referee: Referee(
                invitationId: 'inv-1',
                rewardStatus: RewardStatus.chosen,
                rewardChoice: RewardChoice.discountCode,
              ),
              offeredReferee: _frozenFeeReferee,
              // Barème courant : 60 %, pas celui promis.
              info: _feeInfo,
            ),
          ),
        ),
      );

      expect(
        _normalized('Votre code est prêt : jusqu\'à -80 % sur vos frais'),
        findsOneWidget,
      );
    });

    testWidgets('sans montant renvoyé : crédit promis, pas le barème', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: ReferralRewardConfirmation(
              referee: Referee(
                invitationId: 'inv-1',
                rewardStatus: RewardStatus.chosen,
                rewardChoice: RewardChoice.walletCredit,
              ),
              offeredReferee: _frozenFeeReferee,
              info: _feeInfo,
            ),
          ),
        ),
      );

      expect(_normalized('5 € ajoutés à votre solde'), findsOneWidget);
    });
  });
}
