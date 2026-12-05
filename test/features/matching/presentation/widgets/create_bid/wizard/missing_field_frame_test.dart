import 'package:dony/core/design/design_system.dart';
import 'package:dony/features/matching/presentation/widgets/create_bid/wizard/missing_field_frame.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const message = 'Indiquez le poids de votre colis';

  late List<String> haptics;

  setUp(() {
    haptics = [];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'HapticFeedback.vibrate') {
            haptics.add(call.arguments as String);
          }
          return null;
        });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null),
    );
  });

  Widget frame({
    bool active = false,
    int attempt = 0,
    bool scrollTarget = false,
    FocusNode? focusNode,
    Widget child = const SizedBox(height: 48, child: Text('champ')),
  }) => MissingFieldFrame(
    active: active,
    message: message,
    attempt: attempt,
    scrollTarget: scrollTarget,
    focusNode: focusNode,
    child: child,
  );

  Widget app(Widget body) => MaterialApp(
    theme: AppTheme.light(),
    home: Scaffold(body: body),
  );

  BoxDecoration decoration(WidgetTester tester) {
    final box = tester.widget<DecoratedBox>(
      find.byKey(const Key('missing-field-border')),
    );
    return box.decoration as BoxDecoration;
  }

  testWidgets('inactif : ni message ni bordure orange', (tester) async {
    await tester.pumpWidget(app(frame()));

    expect(find.text(message), findsNothing);
    expect(find.text('champ'), findsOneWidget);
    final border = decoration(tester).border! as Border;
    expect(border.top.color, isNot(DonyColors.terra500));
    expect(haptics, isEmpty);
  });

  testWidgets('actif : message visible, contour terra500 de 2 px', (
    tester,
  ) async {
    await tester.pumpWidget(app(frame(active: true)));
    await tester.pump();

    expect(find.text(message), findsOneWidget);
    final border = decoration(tester).border! as Border;
    expect(border.top.color, DonyColors.terra500);
    expect(border.top.width, 2);
    expect(border.bottom.color, DonyColors.terra500);
    // Couleur unie : jamais de dégradé.
    expect(decoration(tester).gradient, isNull);
  });

  testWidgets('le message est en terra700, 13 px, gras, et annoncé', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(app(frame(active: true)));
    await tester.pump();

    final style = tester.widget<Text>(find.text(message)).style!;
    expect(style.color, DonyColors.terra700);
    expect(style.fontSize, 13);
    expect(style.fontWeight, FontWeight.w700);
    expect(find.bySemanticsLabel(message), findsOneWidget);
    expect(
      tester
          .widgetList<Semantics>(find.byType(Semantics))
          .where((s) => s.properties.liveRegion ?? false),
      isNotEmpty,
    );
    handle.dispose();
  });

  testWidgets(
    'scrollTarget : un retour haptique moyen part au passage à actif',
    (tester) async {
      await tester.pumpWidget(app(frame(scrollTarget: true)));
      expect(haptics, isEmpty);

      await tester.pumpWidget(app(frame(active: true, scrollTarget: true)));
      await tester.pump();
      expect(haptics, ['HapticFeedbackType.mediumImpact']);
    },
  );

  testWidgets(
    'scrollTarget : un nouvel essai en restant actif rejoue le retour haptique',
    (tester) async {
      await tester.pumpWidget(
        app(frame(active: true, attempt: 1, scrollTarget: true)),
      );
      await tester.pump();
      haptics.clear();

      // Même essai : rien.
      await tester.pumpWidget(
        app(frame(active: true, attempt: 1, scrollTarget: true)),
      );
      await tester.pump();
      expect(haptics, isEmpty);

      await tester.pumpWidget(
        app(frame(active: true, attempt: 2, scrollTarget: true)),
      );
      await tester.pump();
      expect(haptics, ['HapticFeedbackType.mediumImpact']);
    },
  );

  testWidgets('un essai qui change alors qu\'inactif ne fait rien', (
    tester,
  ) async {
    await tester.pumpWidget(app(frame(attempt: 1)));
    await tester.pumpWidget(app(frame(attempt: 2)));
    await tester.pump();

    expect(haptics, isEmpty);
    expect(find.text(message), findsNothing);
  });

  testWidgets('scrollTarget : le champ actif est ramené dans l\'écran', (
    tester,
  ) async {
    Widget longList({required bool active}) => app(
      SingleChildScrollView(
        child: Column(
          children: [
            const SizedBox(height: 2000),
            frame(
              active: active,
              attempt: 1,
              scrollTarget: true,
              child: const SizedBox(
                height: 48,
                child: Text('champ', key: Key('target')),
              ),
            ),
            const SizedBox(height: 1200),
          ],
        ),
      ),
    );

    await tester.pumpWidget(longList(active: false));
    expect(
      tester.getRect(find.byKey(const Key('target'))).top,
      greaterThanOrEqualTo(2000),
    );

    await tester.pumpWidget(longList(active: true));
    await tester.pumpAndSettle();

    final rect = tester.getRect(find.byKey(const Key('target')));
    final screen = tester.view.physicalSize / tester.view.devicePixelRatio;
    expect(rect.top, greaterThanOrEqualTo(0));
    expect(rect.bottom, lessThanOrEqualTo(screen.height));
    // alignment 0.15 : le champ est en haut de l'écran, pas centré.
    expect(rect.top, lessThan(screen.height * 0.4));
  });

  testWidgets('sans scrollTarget : ni défilement, ni focus, ni vibration', (
    tester,
  ) async {
    final node = FocusNode();
    addTearDown(node.dispose);
    Widget longList({required bool active}) => app(
      SingleChildScrollView(
        child: Column(
          children: [
            const SizedBox(height: 2000),
            frame(
              active: active,
              attempt: 1,
              focusNode: node,
              child: const SizedBox(
                height: 48,
                child: Text('champ', key: Key('target')),
              ),
            ),
            const SizedBox(height: 1200),
          ],
        ),
      ),
    );

    await tester.pumpWidget(longList(active: false));
    await tester.pumpWidget(longList(active: true));
    await tester.pumpAndSettle();

    expect(
      tester.getRect(find.byKey(const Key('target'))).top,
      greaterThanOrEqualTo(2000),
    );
    expect(node.hasFocus, isFalse);
    // Pas de vibration non plus : une seule par « Suivant » refusé.
    expect(haptics, isEmpty);
  });

  testWidgets('scrollTarget + focusNode : le champ prend le focus', (
    tester,
  ) async {
    final node = FocusNode();
    addTearDown(node.dispose);
    Widget form({required bool active}) => app(
      frame(
        active: active,
        scrollTarget: true,
        focusNode: node,
        child: Focus(focusNode: node, child: const SizedBox(height: 48)),
      ),
    );

    await tester.pumpWidget(form(active: false));
    expect(node.hasFocus, isFalse);

    await tester.pumpWidget(form(active: true));
    await tester.pumpAndSettle();
    expect(node.hasFocus, isTrue);
  });

  testWidgets('scrollTarget sans défilement parent : aucune erreur', (
    tester,
  ) async {
    await tester.pumpWidget(app(frame(scrollTarget: true)));
    await tester.pumpWidget(app(frame(active: true, scrollTarget: true)));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text(message), findsOneWidget);
  });

  testWidgets('démonté juste après être devenu actif : aucune erreur', (
    tester,
  ) async {
    await tester.pumpWidget(app(frame(scrollTarget: true)));
    await tester.pumpWidget(app(frame(active: true, scrollTarget: true)));
    await tester.pumpWidget(app(const SizedBox()));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });
}
