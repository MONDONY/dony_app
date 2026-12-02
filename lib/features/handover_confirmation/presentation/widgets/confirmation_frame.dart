import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/error/error_catalog.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// Présentation d'un écran de la fenêtre des confirmations.
enum ConfirmationFrameStyle {
  /// Panneau du bas sur l'app gelée, voilée.
  sheet,

  /// Plein écran.
  page,
}

/// Cadre commun des écrans de la fenêtre : contenu qui défile, puis zone
/// collante (bandeau, boutons, sorties). Les boutons ne vont jamais dans le
/// contenu. Le retour système ne ferme rien : seule une réponse ou une sortie
/// quitte la fenêtre.
class ConfirmationFrame extends StatelessWidget {
  const ConfirmationFrame({
    super.key,
    required this.style,
    required this.children,
    required this.actions,
    this.badge,
    this.badgeType = DonyBadgeType.warning,
    this.topAction,
    this.exits,
    this.error,
    this.listChanged = false,
  });

  final ConfirmationFrameStyle style;
  final List<Widget> children;
  final Widget actions;
  final String? badge;
  final DonyBadgeType badgeType;

  /// Action discrète en haut à droite (« Passer »).
  final Widget? topAction;
  final Widget? exits;
  final AppException? error;
  final bool listChanged;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final header = badge == null && topAction == null
        ? null
        : Padding(
            padding: const EdgeInsets.fromLTRB(
              DonySpacing.base,
              DonySpacing.base,
              DonySpacing.sm,
              0,
            ),
            child: Row(
              children: [
                if (badge != null) DonyBadge(label: badge!, type: badgeType),
                const Spacer(),
                ?topAction,
              ],
            ),
          );
    final scrollable = SingleChildScrollView(
      key: const ValueKey('confirmation-frame-content'),
      padding: const EdgeInsets.fromLTRB(
        DonySpacing.base,
        DonySpacing.base,
        DonySpacing.base,
        DonySpacing.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
    final sticky = _StickyZone(
      actions: actions,
      exits: exits,
      error: error,
      listChanged: listChanged,
    );
    final Widget body = switch (style) {
      ConfirmationFrameStyle.page => Scaffold(
        backgroundColor: cs.surface,
        body: SafeArea(
          child: Column(
            children: [
              ?header,
              Expanded(child: scrollable),
              sticky,
            ],
          ),
        ),
      ),
      ConfirmationFrameStyle.sheet => Material(
        type: MaterialType.transparency,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(color: cs.scrim.withValues(alpha: 0.55)),
            Align(
              alignment: Alignment.bottomCenter,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.sizeOf(context).height * 0.9,
                ),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: cs.surface,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(DonyRadius.sheet),
                    ),
                  ),
                  child: SafeArea(
                    top: false,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ?header,
                        Flexible(child: scrollable),
                        sticky,
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    };
    return PopScope(canPop: false, child: body);
  }
}

class _StickyZone extends StatelessWidget {
  const _StickyZone({
    required this.actions,
    this.exits,
    this.error,
    this.listChanged = false,
  });

  final Widget actions;
  final Widget? exits;
  final AppException? error;
  final bool listChanged;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final failure = error;
    final Widget? banner = failure != null
        ? Builder(
            builder: (context) {
              final p = ErrorCatalog.lookup(failure, l10n: l);
              return DonyStatusBanner(
                type: DonyStatusBannerType.error,
                title: p.title,
                message: p.message,
              );
            },
          )
        : listChanged
        ? DonyStatusBanner(
            type: DonyStatusBannerType.info,
            message: l.pendingListUpdated,
          )
        : null;
    return Padding(
      key: const ValueKey('confirmation-frame-sticky'),
      padding: const EdgeInsets.fromLTRB(
        DonySpacing.base,
        DonySpacing.sm,
        DonySpacing.base,
        DonySpacing.base,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (banner != null) ...[
            banner,
            const SizedBox(height: DonySpacing.md),
          ],
          actions,
          if (exits != null) ...[
            const SizedBox(height: DonySpacing.sm),
            exits!,
          ],
        ],
      ),
    );
  }
}
