import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/matching/data/models/tools_completion_model.dart';
import 'package:dony/features/matching/presentation/activity_labels.dart';
import 'package:dony/features/matching/presentation/widgets/tool_key_presentation.dart';
import 'package:dony/features/matching/presentation/widgets/tool_status_badge.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// Destination retenue dans la feuille de menu : l'événement à tracer et la
/// route à ouvrir.
///
/// La feuille ne navigue pas elle-même. Elle est montée sur le navigateur
/// racine (`DonyBottomSheet.show`), donc son contexte ne porte ni le
/// `GoRouter` du shell ni les blocs du hub : elle rend son choix à
/// l'appelant, qui trace puis pousse comme pour n'importe quelle tuile.
class ActivitesMenuChoice {
  const ActivitesMenuChoice(this.event, this.route);

  final String event;
  final String route;
}

/// Menu de l'onglet Activités, ouvert par le bouton burger de l'en-tête.
///
/// Ne reprend jamais les quatre tuiles « En ce moment » : elles sont juste
/// derrière la feuille, avec leurs compteurs et leur pastille de non-lus, et
/// deux chemins concurrents vers la même route ne rendent service à personne.
/// La feuille porte ce que l'écran ne montre pas (suivi, scan, paramètres,
/// statistiques, portefeuille, aide) et les outils, qui vivent tout en bas
/// du hub.
abstract final class ActivitesMenuSheet {
  static Future<ActivitesMenuChoice?> show(
    BuildContext context, {
    ToolsCompletionModel? tools,
  }) {
    return DonyBottomSheet.show<ActivitesMenuChoice>(
      context,
      child: _ActivitesMenuContent(tools: tools),
    );
  }
}

class _ActivitesMenuContent extends StatelessWidget {
  const _ActivitesMenuContent({this.tools});

  /// État de complétion déjà chargé par le hub. `null` tant qu'il n'a pas
  /// répondu : la feuille s'affiche alors sans pastilles plutôt que de
  /// relancer l'appel pour son propre compte.
  final ToolsCompletionModel? tools;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final l = context.l10n;
    // Violet et ambre foncés : trop sombres pour une icône sur fond sombre.
    final isLight = cs.brightness == Brightness.light;
    final violet = isLight ? DonyColors.violet : DonyColors.violetLight;
    final amber = isLight ? DonyColors.amberDark : cs.warning;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        // `IntrinsicHeight` est nécessaire : dans le scroll de la feuille,
        // `stretch` seul réclame une hauteur infinie et fait échouer le
        // layout. Sans lui, « Suivre un colis » passe sur deux lignes et
        // laisse « Paramètres » plus courte à côté.
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _QuickAction(
                  key: const Key('menu-quick-track'),
                  iconAsset: 'search',
                  label: l.activityMenuTrackParcel,
                  color: cs.primary,
                  choice: const ActivitesMenuChoice(
                    AnalyticsEvents.activitesHubSearchOpened,
                    '/tracking?mode=suivre',
                  ),
                ),
              ),
              const SizedBox(width: DonySpacing.md),
              Expanded(
                child: _QuickAction(
                  key: const Key('menu-quick-scan'),
                  iconAsset: 'scan-line',
                  label: l.activityMenuScanParcel,
                  color: cs.secondary,
                  choice: const ActivitesMenuChoice(
                    AnalyticsEvents.activitesHubScanOpened,
                    '/tracking?mode=valider',
                  ),
                ),
              ),
              const SizedBox(width: DonySpacing.md),
              Expanded(
                child: _QuickAction(
                  key: const Key('menu-quick-settings'),
                  iconAsset: 'sliders-horizontal',
                  label: l.activityMenuSettings,
                  color: cs.onSurfaceVariant,
                  choice: const ActivitesMenuChoice(
                    AnalyticsEvents.activitesHubSettingsOpened,
                    '/settings',
                  ),
                ),
              ),
            ],
          ),
        ),
        _SectionLabel(
          label: l.activityMenuToolsSection,
          // « 3/5 prêts » : le même décompte que la carte « Publiez en 3 taps »
          // du hub, pour que le menu ne raconte pas une autre histoire.
          trailing: tools == null
              ? null
              : l.activityMenuToolsReady(tools!.ready, tools!.total),
        ),
        _ToolTile(
          itemKey: const Key('menu-tool-alerts'),
          tool: ToolKey.alerts,
          iconAsset: 'bell',
          label: l.activityToolTitleAlerts,
          color: cs.primary,
          event: AnalyticsEvents.activitesHubAlertsOpened,
          tools: tools,
        ),
        _ToolTile(
          itemKey: const Key('menu-tool-templates'),
          tool: ToolKey.tripTemplates,
          iconAsset: 'bookmark',
          label: l.activityToolTitleTemplates,
          color: violet,
          event: AnalyticsEvents.activitesHubTemplatesOpened,
          tools: tools,
        ),
        _ToolTile(
          itemKey: const Key('menu-tool-price-grid'),
          tool: ToolKey.priceGrid,
          iconAsset: 'layout-grid',
          label: l.activityToolTitlePriceGrid,
          color: cs.primary,
          event: AnalyticsEvents.activitesHubPriceGridOpened,
          tools: tools,
        ),
        _ToolTile(
          itemKey: const Key('menu-tool-addresses'),
          tool: ToolKey.addresses,
          iconAsset: 'map-pin',
          label: l.activityToolTitleAddresses,
          color: cs.secondary,
          event: AnalyticsEvents.activitesHubAddressesOpened,
          tools: tools,
        ),
        _ToolTile(
          itemKey: const Key('menu-tool-recipients'),
          tool: ToolKey.recipients,
          iconAsset: 'contact',
          label: l.activityToolTitleRecipients,
          color: violet,
          event: AnalyticsEvents.activitesHubRecipientsOpened,
          tools: tools,
        ),
        // Les statistiques (revenus, kg vendus, trajets, colis) ont quitté le
        // hub pour le bloc « Billets d'avion » : leur écran s'ouvre d'ici.
        // Comme l'historique, ce n'est pas un outil à préparer.
        _MenuTile(
          itemKey: const Key('menu-item-stats'),
          iconAsset: 'trending-up',
          label: l.activityStatsTitle,
          color: cs.success,
          choice: const ActivitesMenuChoice(
            AnalyticsEvents.activitesHubStatsMenuOpened,
            '/announcements/stats',
          ),
        ),
        // L'historique n'est pas un outil à préparer : jamais de pastille, et
        // il ne compte pas dans « x/5 prêts ».
        _MenuTile(
          itemKey: const Key('menu-item-history'),
          iconAsset: 'chart-line',
          label: l.activityHistoryTitle,
          color: cs.primary,
          choice: const ActivitesMenuChoice(
            AnalyticsEvents.activitesHubHistoryOpened,
            '/profile/shipments/history',
          ),
          showDivider: false,
        ),
        _SectionLabel(label: l.activityMenuAccountSection),
        _MenuTile(
          itemKey: const Key('menu-item-wallet'),
          iconAsset: 'wallet',
          label: l.activityWalletTitle,
          color: cs.primary,
          choice: const ActivitesMenuChoice(
            AnalyticsEvents.activitesHubWalletOpened,
            '/payments/wallet',
          ),
        ),
        _MenuTile(
          itemKey: const Key('menu-item-help'),
          iconAsset: 'circle-help',
          label: l.activityHelpTitleMenu,
          color: amber,
          choice: const ActivitesMenuChoice(
            AnalyticsEvents.activitesHubHelpOpened,
            '/profile/help/faq',
          ),
          showDivider: false,
        ),
      ],
    );
  }
}

// ── Actions rapides ──────────────────────────────────────────────────────────

/// Tuile carrée de la rangée du haut : pastille ronde, libellé sur deux lignes.
class _QuickAction extends StatelessWidget {
  const _QuickAction({
    super.key,
    required this.iconAsset,
    required this.label,
    required this.color,
    required this.choice,
  });

  final String iconAsset;
  final String label;
  final Color color;
  final ActivitesMenuChoice choice;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Material(
      color: cs.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(DonyRadius.card),
      child: InkWell(
        onTap: () => Navigator.of(context).pop(choice),
        borderRadius: BorderRadius.circular(DonyRadius.card),
        child: Container(
          constraints: const BoxConstraints(minHeight: kDonyMinTapTarget),
          padding: const EdgeInsets.symmetric(
            horizontal: DonySpacing.sm,
            vertical: DonySpacing.md,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                child: Center(
                  child: DonyIcon(
                    iconAsset,
                    size: 20,
                    // Aplats clairs en thème sombre (primary, secondary,
                    // onSurfaceVariant) : icône noire, blanche en clair.
                    color: cs.onPrimary,
                  ),
                ),
              ),
              const SizedBox(height: DonySpacing.sm),
              Text(
                label,
                textAlign: TextAlign.center,
                style: tt.labelLarge,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Lignes ───────────────────────────────────────────────────────────────────

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.label, this.trailing});

  final String label;

  /// Compteur de complétion, affiché à droite du titre de section.
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        DonySpacing.xs,
        DonySpacing.lg,
        DonySpacing.xs,
        DonySpacing.xs,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: tt.labelSmall?.copyWith(color: cs.onSurfaceVariant),
            ),
          ),
          if (trailing != null)
            Text(
              trailing!,
              style: tt.labelMedium?.copyWith(
                color: cs.onSurfaceVariant,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
        ],
      ),
    );
  }
}

/// Ligne de menu simple : icône teintée, libellé, chevron implicite.
class _MenuTile extends StatelessWidget {
  const _MenuTile({
    required this.itemKey,
    required this.iconAsset,
    required this.label,
    required this.color,
    required this.choice,
    this.trailing,
    this.showDivider = true,
  });

  final Key itemKey;
  final String iconAsset;
  final String label;
  final Color color;
  final ActivitesMenuChoice choice;
  final Widget? trailing;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    return DonyListTile(
      key: itemKey,
      iconAsset: iconAsset,
      iconColor: color,
      // Le fond par défaut de DonyListTile est le conteneur primaire, bleu :
      // vu sur device, les icônes violettes et terracotta y détonnaient. Le
      // fond suit la teinte de l'icône, comme les tuiles du hub.
      iconBgColor: color.withValues(alpha: 0.12),
      label: label,
      trailing: trailing,
      showDivider: showDivider,
      onTap: () => Navigator.of(context).pop(choice),
    );
  }
}

/// Ligne d'un outil préparable : porte la pastille d'état des tuiles du hub.
class _ToolTile extends StatelessWidget {
  const _ToolTile({
    required this.itemKey,
    required this.tool,
    required this.iconAsset,
    required this.label,
    required this.color,
    required this.event,
    required this.tools,
  });

  final Key itemKey;
  final ToolKey tool;
  final String iconAsset;
  final String label;
  final Color color;
  final String event;
  final ToolsCompletionModel? tools;

  @override
  Widget build(BuildContext context) {
    final model = tools;
    final Widget? badge;
    if (model == null) {
      badge = null;
    } else {
      final l = context.l10n;
      final count = model.countOf(tool);
      final ready = count > 0;
      final badgeLabel = ready
          ? tool.badgeLabel(l, count)
          : l.activityToolBadgeUnconfigured;
      badge = ToolStatusBadge(
        ready: ready,
        label: badgeLabel,
        semanticsLabel: ready
            ? l.activityToolMenuSemanticsReady(label, badgeLabel)
            : l.activityToolMenuSemanticsUnconfigured(label),
      );
    }

    return _MenuTile(
      itemKey: itemKey,
      iconAsset: iconAsset,
      label: label,
      color: color,
      trailing: badge,
      choice: ActivitesMenuChoice(event, tool.route),
    );
  }
}
