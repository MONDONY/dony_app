import 'dart:io';

import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_bloc.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_event.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_state.dart';
import 'package:dony/features/handover_confirmation/presentation/pending_confirmation_host.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

export 'pending_fakes.dart' show fakePending, kPendingNow;

class MockPendingConfirmationBloc
    extends MockBloc<PendingConfirmationEvent, PendingConfirmationState>
    implements PendingConfirmationBloc {}

/// Sorties enregistrées au lieu d'être suivies.
class RecordingPendingExits extends Fake implements PendingExits {
  final List<String> calls = [];

  @override
  void writeTo(String bidId) => calls.add('write:$bidId');

  @override
  void openMessages() => calls.add('messages');

  @override
  void openSupport() => calls.add('support');
}

/// Polices de l'app : sans elles, chaque glyphe fait un cadratin et la mesure
/// des libellés ne veut rien dire.
Future<void> loadAppFonts() async {
  const families = {
    'HankenGrotesk': [
      'HankenGrotesk-SemiBold',
      'HankenGrotesk-Bold',
      'HankenGrotesk-ExtraBold',
    ],
    'PlusJakartaSans': [
      'PlusJakartaSans-Regular',
      'PlusJakartaSans-Medium',
      'PlusJakartaSans-SemiBold',
      'PlusJakartaSans-Bold',
    ],
  };
  for (final MapEntry(key: family, value: files) in families.entries) {
    final loader = FontLoader(family);
    for (final file in files) {
      final bytes = File('assets/fonts/$file.ttf').readAsBytesSync();
      loader.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await loader.load();
  }
}

/// Bloc factice figé sur [state].
MockPendingConfirmationBloc mockPendingBloc([
  PendingConfirmationState state = const PendingConfirmationState(),
]) {
  final bloc = MockPendingConfirmationBloc();
  when(() => bloc.state).thenReturn(state);
  return bloc;
}

/// Monte un écran de la fenêtre comme la garde le fait : sous le bloc et les
/// sorties, à 360 dp par défaut.
Future<void> pumpPendingScreen(
  WidgetTester tester,
  Widget screen, {
  required PendingConfirmationBloc bloc,
  PendingExits? exits,
  Locale locale = AppL10n.fr,
  Size size = const Size(360, 780),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: BlocProvider<PendingConfirmationBloc>.value(
        value: bloc,
        child: RepositoryProvider<PendingExits>.value(
          value: exits ?? RecordingPendingExits(),
          child: screen,
        ),
      ),
    ),
  );
  for (var i = 0; i < 3; i++) {
    await tester.pump(const Duration(milliseconds: 300));
  }
}

/// Aucun libellé ne déborde, ne passe à la ligne ni ne rétrécit : chaque
/// `DonyButton` garde sa police (l'enfant de son `FittedBox` n'est pas plus
/// large que la boîte) et sa hauteur, et aucun lien sur une ligne n'est
/// coupé.
void expectLabelsFit(WidgetTester tester) {
  expect(tester.takeException(), isNull);
  final buttons = find.byType(DonyButton);
  for (final button in buttons.evaluate()) {
    final widget = button.widget as DonyButton;
    final fitted = find.descendant(
      of: find.byWidget(widget),
      matching: find.byWidgetPredicate(
        (w) => w is FittedBox && w.fit == BoxFit.scaleDown,
      ),
    );
    for (final element in fitted.evaluate()) {
      final box = element.renderObject! as RenderFittedBox;
      expect(
        box.child!.size.width,
        lessThanOrEqualTo(box.size.width + 0.01),
        reason: '« ${widget.label} » réduit par le FittedBox',
      );
    }
    expect(
      tester.getSize(find.byWidget(widget)).height,
      54,
      reason: '« ${widget.label} » sur plusieurs lignes',
    );
  }
  final singleLines = find.byWidgetPredicate(
    (w) => w is Text && w.maxLines == 1 && w.softWrap == false,
  );
  for (final element in singleLines.evaluate()) {
    final paragraph = element.renderObject;
    if (paragraph is RenderParagraph) {
      expect(
        paragraph.didExceedMaxLines,
        isFalse,
        reason: '« ${(element.widget as Text).data} » coupé',
      );
    }
  }
}
