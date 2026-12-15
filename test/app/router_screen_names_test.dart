import 'package:dony/app/router.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

/// PosthogObserver lit `route.settings.name`, que go_router remplit avec
/// `state.name ?? state.path`. Pour une route imbriquée, `state.path` est le
/// segment relatif (`preferences`, `new`, `:id`) : le `$screen` PostHog perdait
/// son parent et `new` / `:id` devenaient ambigus (adresses ? destinataires ?).
/// Chaque route imbriquée porte donc un `name` égal à son chemin complet.
void main() {
  // PosthogObserver (observers du routeur) lit WidgetsBinding.instance.
  TestWidgetsFlutterBinding.ensureInitialized();

  test('chaque route imbriquée est nommée par son chemin complet', () {
    final missing = <String>[];
    final names = <String, int>{};

    void visit(List<RouteBase> routes, String parent) {
      for (final route in routes) {
        if (route is GoRoute) {
          final full = route.path.startsWith('/')
              ? route.path
              : '${parent == '/' ? '' : parent}/${route.path}';
          if (!route.path.startsWith('/') && route.name != full) {
            missing.add('$full (name: ${route.name})');
          }
          if (route.name != null) {
            names.update(route.name!, (n) => n + 1, ifAbsent: () => 1);
          }
          visit(route.routes, full);
        } else if (route is StatefulShellRoute) {
          for (final branch in route.branches) {
            visit(branch.routes, parent);
          }
        } else if (route is ShellRoute) {
          visit(route.routes, parent);
        }
      }
    }

    visit(appRouter.configuration.routes, '/');

    expect(missing, isEmpty, reason: 'routes imbriquées sans name complet');
    expect(
      names.entries.where((e) => e.value > 1).map((e) => e.key),
      isEmpty,
      reason: 'un name de route doit être unique',
    );
  });

  test('écran d\'attente mobile money du supplément : nommé, et déclaré '
      'avant /bids/:bidId', () {
    const supplementPath =
        '/bids/:bidId/supplements/:supplementId/mobile-money/awaiting';
    final ordered = <GoRoute>[];
    void flatten(List<RouteBase> routes) {
      for (final route in routes) {
        if (route is GoRoute) {
          ordered.add(route);
          flatten(route.routes);
        } else if (route is StatefulShellRoute) {
          for (final branch in route.branches) {
            flatten(branch.routes);
          }
        } else if (route is ShellRoute) {
          flatten(route.routes);
        }
      }
    }

    flatten(appRouter.configuration.routes);
    final supplement = ordered.indexWhere((r) => r.path == supplementPath);
    final detail = ordered.indexWhere((r) => r.path == '/bids/:bidId');
    expect(supplement, isNot(-1));
    expect(ordered[supplement].name, supplementPath);
    expect(supplement, lessThan(detail));
  });

  test('écran d\'attente mobile money de la modification : nommé, et déclaré '
      'avant /bids/:bidId', () {
    const amendmentPath =
        '/bids/:bidId/amendments/:amendmentId/mobile-money/awaiting';
    final ordered = <GoRoute>[];
    void flatten(List<RouteBase> routes) {
      for (final route in routes) {
        if (route is GoRoute) {
          ordered.add(route);
          flatten(route.routes);
        } else if (route is StatefulShellRoute) {
          for (final branch in route.branches) {
            flatten(branch.routes);
          }
        } else if (route is ShellRoute) {
          flatten(route.routes);
        }
      }
    }

    flatten(appRouter.configuration.routes);
    final amendment = ordered.indexWhere((r) => r.path == amendmentPath);
    final detail = ordered.indexWhere((r) => r.path == '/bids/:bidId');
    expect(amendment, isNot(-1));
    expect(ordered[amendment].name, amendmentPath);
    expect(amendment, lessThan(detail));
  });

  test('« Mes magasins » : liste, création et modification, hors shell, '
      'nommées par leur chemin complet', () {
    final names = <String, String?>{};
    void visit(List<RouteBase> routes, String parent, {required bool top}) {
      for (final route in routes) {
        if (route is GoRoute) {
          final full = route.path.startsWith('/')
              ? route.path
              : '${parent == '/' ? '' : parent}/${route.path}';
          // Seules les routes hors shell sont relevées : plein écran.
          if (top) names[full] = route.name ?? full;
          visit(route.routes, full, top: top);
        }
      }
    }

    visit(appRouter.configuration.routes, '/', top: true);

    for (final path in const [
      '/profile/stores',
      '/profile/stores/new',
      '/profile/stores/:id/edit',
      '/profile/team',
      '/profile/team/:linkId/activity',
    ]) {
      expect(names[path], path, reason: path);
    }
  });

  test('Shopping : vitrine et site du marchand, hors shell, nommés par leur '
      'chemin complet', () {
    final names = <String, String?>{};
    for (final route in appRouter.configuration.routes.whereType<GoRoute>()) {
      names[route.path] = route.name;
    }

    for (final path in const [
      '/shopping',
      '/shopping/site',
      '/shopping/voyageurs',
      '/shopping/proposer',
    ]) {
      expect(names.containsKey(path), isTrue, reason: path);
      expect(names[path], path, reason: path);
    }
  });

  test('mode magasin : name exact « /tracking/store/:storeId »', () {
    GoRoute? found;
    void visit(List<RouteBase> routes) {
      for (final route in routes) {
        if (route is GoRoute && route.path == '/tracking/store/:storeId') {
          found = route;
        }
        visit(route.routes);
      }
    }

    visit(appRouter.configuration.routes);

    expect(found, isNotNull);
    expect(found!.name == '/tracking/store/:storeId', isTrue);
  });

  test('livraison au magasin : name exact (T9)', () {
    const path = '/tracking/store/:storeId/deliver/:bidId';
    GoRoute? found;
    void visit(List<RouteBase> routes) {
      for (final route in routes) {
        if (route is GoRoute && route.path == path) found = route;
        visit(route.routes);
      }
    }

    visit(appRouter.configuration.routes);

    expect(found, isNotNull);
    expect(found!.name, path);
  });
}
