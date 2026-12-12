import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// Cadre commun des écrans d'un parcours en étapes : en-tête (croix, titre,
/// sous-titre, [trailing], retour d'information), barre de progression, corps
/// qui défile et barre du bas collée sous lui.
///
/// Le retour système n'est jamais laissé au navigateur : il appelle [onBack]
/// (écran précédent, ou sortie au premier écran) pour que la saisie ne
/// disparaisse pas d'un geste.
///
/// La barre du bas est dans `body`, pas dans `bottomNavigationBar` : Flutter ne
/// remonte pas fiablement `bottomNavigationBar` au-dessus du clavier (même
/// choix que l'écran « Faire une demande » d'origine).
class StepWizardScaffold extends StatelessWidget {
  const StepWizardScaffold({
    super.key,
    required this.title,
    this.subtitle,
    required this.step,
    required this.total,
    required this.body,
    required this.bottom,
    required this.onClose,
    required this.onBack,
    this.scrollController,
    this.trailing,
  });

  final String title;

  /// Ligne sous le titre (ex. « Paris → Dakar »). Absente : pas de ligne.
  final String? subtitle;

  /// Étape courante, à partir de 0.
  final int step;

  /// Nombre d'étapes du parcours.
  final int total;

  final Widget body;
  final Widget bottom;
  final VoidCallback onClose;
  final VoidCallback onBack;

  /// Défilement du corps. L'écran le possède pour remonter en haut à chaque
  /// changement d'écran : sans lui, l'écran suivant s'ouvrait au milieu.
  final ScrollController? scrollController;

  /// Widget placé dans l'en-tête, avant le retour d'information (ex. un
  /// bouton « Passer »).
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    // `paddingOf` et non `viewPadding` : clavier ouvert, la zone sûre du bas
    // est déjà couverte, `viewPadding` garderait ~34 px de vide au-dessus.
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) onBack();
      },
      child: Scaffold(
        backgroundColor: cs.surface,
        resizeToAvoidBottomInset: true,
        body: Column(
          children: [
            SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  DonySpacing.sm,
                  DonySpacing.xs,
                  DonySpacing.sm,
                  DonySpacing.sm,
                ),
                child: Row(
                  children: [
                    Semantics(
                      button: true,
                      label: context.l10n.commonClose,
                      // `excludeSemantics` retire l'action tap de l'IconButton :
                      // on la redonne ici pour que le lecteur d'écran active la croix.
                      onTap: onClose,
                      excludeSemantics: true,
                      child: IconButton(
                        tooltip: context.l10n.commonClose,
                        onPressed: onClose,
                        constraints: const BoxConstraints.tightFor(
                          width: 44,
                          height: 44,
                        ),
                        icon: DonyIcon('x', size: 22, color: cs.onSurface),
                      ),
                    ),
                    const SizedBox(width: DonySpacing.xs),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: tt.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.3,
                            ),
                          ),
                          if (subtitle != null)
                            Text(
                              subtitle!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: tt.bodySmall?.copyWith(
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                        ],
                      ),
                    ),
                    ?trailing,
                    const DonyFeedbackButton(),
                  ],
                ),
              ),
            ),
            StepProgressBar(step: step, total: total),
            Expanded(
              child: SingleChildScrollView(
                controller: scrollController,
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                // Haut à 20 (et non 24) : avec des boutons de 54 (lot 3a),
                // l'encart douane de l'étape « Destinataire » reste visible
                // sans défiler sur un 390 × 844.
                padding: const EdgeInsets.fromLTRB(
                  DonySpacing.lg,
                  DonySpacing.lg,
                  DonySpacing.lg,
                  DonySpacing.xxl,
                ),
                child: body,
              ),
            ),
            DecoratedBox(
              key: const Key('step-wizard-bottom-bar'),
              decoration: BoxDecoration(
                color: cs.surface,
                border: Border(top: BorderSide(color: cs.outlineVariant)),
              ),
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  DonySpacing.lg,
                  DonySpacing.md,
                  DonySpacing.lg,
                  bottomInset + DonySpacing.md,
                ),
                child: SizedBox(width: double.infinity, child: bottom),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
