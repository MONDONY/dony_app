import 'dart:async';
import 'dart:math' as math;

import 'package:dony/core/design/tokens/color_tokens.dart';
import 'package:dony/core/design/tokens/shadow_tokens.dart';
import 'package:dony/core/design/tokens/spacing_tokens.dart';
import 'package:dony/core/design/utils/dony_layout.dart';
import 'package:dony/core/design/widgets/dony_app_bar.dart';
import 'package:dony/core/design/widgets/dony_button.dart';
import 'package:dony/core/design/widgets/dony_card.dart';
import 'package:dony/core/design/widgets/dony_mascotte.dart';
import 'package:dony/core/di/get_it_safe.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/video_modal/data/models/video_modal_moment.dart';
import 'package:dony/features/video_modal/data/video_modal_moments.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';

/// Action discrète supplémentaire d'un [DonySuccessScreen] (lien sous les
/// boutons), au-delà de l'action tertiaire.
class DonySuccessAction {
  const DonySuccessAction({
    required this.label,
    required this.onTap,
    this.subtitle,
    this.iconAsset,
  });

  final String label;
  final VoidCallback onTap;

  /// Précision sous le libellé, affichée seulement en mise en page
  /// [DonySuccessLayout.banner] (ligne de liste).
  final String? subtitle;

  /// Icône de la ligne, en mise en page [DonySuccessLayout.banner].
  final String? iconAsset;
}

/// Mise en page de [DonySuccessScreen].
enum DonySuccessLayout {
  /// Mascotte, confettis, titre centré ; actions discrètes en liens sous les
  /// boutons. Défaut historique.
  hero,

  /// Sans mascotte : bandeau vert « publié » compact en tête, contenu, puis
  /// « Et maintenant ? » en lignes de liste. Seuls le CTA et l'action
  /// secondaire restent collés en bas. Pour un écran riche en suites
  /// possibles, qui doivent tenir sans défiler.
  banner,
}

/// Écran plein affiché après une action majeure réussie (paiement confirmé,
/// trajet publié, livraison confirmée). Pas d'auto-navigation : l'utilisateur
/// quitte l'écran uniquement via [onCta] — ou via le bouton fermer en haut à
/// droite, qui ramène par défaut vers `/home` (voir [onClose]).
class DonySuccessScreen extends StatefulWidget {
  const DonySuccessScreen({
    super.key,
    required this.mascotteType,
    required this.title,
    required this.subtitle,
    required this.ctaLabel,
    required this.onCta,
    this.ctaVariant = DonyButtonVariant.primary,
    this.onClose,
    this.analyticsContext,
    this.secondaryLabel,
    this.onSecondary,
    this.tertiaryLabel,
    this.onTertiary,
    this.extraActions = const [],
    this.secondaryIconAsset = 'share-curved',
    this.extra,
    this.modalMoment,
    this.momentShare,
    this.layout = DonySuccessLayout.hero,
    this.showCloseButton = true,
    this.tertiarySubtitle,
    this.tertiaryIconAsset,
    this.listItems = const [],
    this.nextStepsTitle,
    this.ctaLoading = false,
  });

  final DonyMascotteType mascotteType;

  final DonySuccessLayout layout;

  /// `false` : pas de croix en haut à droite. La seule sortie est alors un
  /// bouton ou une ligne de l'écran (le retour système reste ignoré).
  final bool showCloseButton;

  /// Précision et icône de la ligne de l'action tertiaire ([tertiaryLabel]),
  /// en mise en page [DonySuccessLayout.banner].
  final String? tertiarySubtitle;
  final String? tertiaryIconAsset;

  /// Lignes propres au contexte, en tête de la liste « Et maintenant ? »
  /// ([DonySuccessLayout.banner]), avant l'action tertiaire et les actions
  /// supplémentaires. Chacune se dessine sans fond ni bordure.
  final List<Widget> listItems;

  /// Titre de la liste ([DonySuccessLayout.banner]), « Et maintenant ? » par
  /// défaut.
  final String? nextStepsTitle;
  final String title;
  final String subtitle;
  final String ctaLabel;
  final VoidCallback onCta;
  final DonyButtonVariant ctaVariant;

  /// Le bouton principal attend une réponse : chargeur, appuis ignorés.
  final bool ctaLoading;

  /// Appelé au tap sur le bouton fermer (X). Par défaut (null), navigue vers
  /// `/home` — utile pour permettre à un écran appelant de surcharger ce
  /// comportement (ex: retour vers un autre onglet).
  final VoidCallback? onClose;

  /// Libellé d'une action secondaire optionnelle (ex: « Partager mon trajet »),
  /// affichée sous le CTA principal. Ignoré si [onSecondary] est `null`.
  final String? secondaryLabel;

  /// Callback de l'action secondaire. Le bouton secondaire n'est rendu que si
  /// [secondaryLabel] ET [onSecondary] sont non-null — sinon rien n'est ajouté
  /// à l'écran (comportement inchangé pour les appelants existants).
  final VoidCallback? onSecondary;

  /// Action tertiaire optionnelle, discrète (ex. « Configurer mes paiements »
  /// après la publication d'un trajet). Rendue seulement si [tertiaryLabel] ET
  /// [onTertiary] sont non-null.
  final String? tertiaryLabel;

  /// Callback de l'action tertiaire.
  final VoidCallback? onTertiary;

  /// Actions discrètes supplémentaires, affichées sous l'action tertiaire dans
  /// l'ordre donné. Chacune compte comme un tap tertiaire dans l'analytics, avec
  /// sa position (`position`, à partir de 2) pour la distinguer de la première.
  final List<DonySuccessAction> extraActions;

  /// Icône du bouton secondaire (partage par défaut, historique de l'écran).
  /// `null` : bouton sans icône, pour une action qui n'est pas un partage.
  final String? secondaryIconAsset;

  /// Contenu propre au contexte, sous le sous-titre et avant les boutons
  /// (ex. « Vous faites ce trajet souvent ? » après un trajet publié).
  final Widget? extra;

  /// Slug identifiant le flux d'origine (ex: `trip_published`) — envoyé comme
  /// propriété `context` sur les events analytics de cet écran (vue,
  /// tap CTA, tap fermer). `null` = aucun tracking (écrans pas encore migrés).
  final String? analyticsContext;

  /// Moment d'action des modals (« paiement réussi », « trajet publié »…) émis
  /// quand l'écran s'affiche : un modal peut s'ouvrir par-dessus l'écran
  /// 2 secondes plus tard s'il est toujours au premier plan. `null` : aucun.
  final VideoModalMoment? modalMoment;

  /// Partage de ce qui vient d'être publié, repris par la fenêtre de la roue
  /// ouverte sur cet écran. `null` : elle n'offre pas de partage.
  final VoidCallback? momentShare;

  @override
  State<DonySuccessScreen> createState() => _DonySuccessScreenState();
}

class _DonySuccessScreenState extends State<DonySuccessScreen>
    with SingleTickerProviderStateMixin {
  // 160 (DonyMascotteSize.lg) × 1.4 — même multiplicateur que le halo dans
  // DonyMascotteAnimated (withGlow: true), pour que le burst reste centré
  // dessus sans déborder du layout.
  static const _confettiAreaSize = 224.0;

  static const _confettiParticleCount = 28;
  static const _confettiColors = [
    DonyColors.blue500,
    DonyColors.blue300,
    DonyColors.terra500,
    DonyColors.terra300,
    DonyColors.success500,
  ];

  late final AnimationController _confettiController;
  late final List<_ConfettiParticle> _confettiParticles;

  bool _reducedMotion = false;
  bool _confettiDecided = false;

  @override
  void initState() {
    super.initState();

    HapticFeedback.mediumImpact();

    _confettiController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );
    _confettiParticles = _generateConfettiParticles();

    _trackEvent(AnalyticsEvents.successScreenViewed);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final moment = widget.modalMoment;
      if (moment != null) VideoModalMoments.notify(moment, origin: context);
      // sendAnnouncement remplace announce et exige la FlutterView cible :
      // l'annonce doit atteindre la fenêtre qui porte cet écran.
      if (!mounted) return;
      SemanticsService.sendAnnouncement(
        View.of(context),
        '${widget.title}. ${widget.subtitle}', // i18n-ignore : format, valeurs déjà localisées par l'appelant
        TextDirection.ltr,
      );
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // MediaQuery n'est disponible qu'une fois les dépendances établies (pas
    // safe en initState) — on ne décide qu'une seule fois si le burst doit
    // jouer, malgré les rebuilds ultérieurs de didChangeDependencies.
    if (_confettiDecided) return;
    _confettiDecided = true;

    _reducedMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (!_reducedMotion && widget.layout == DonySuccessLayout.hero) {
      _confettiController.forward();
    }
  }

  @override
  void dispose() {
    _confettiController.dispose();
    super.dispose();
  }

  List<_ConfettiParticle> _generateConfettiParticles() {
    // Seed fixe : burst visuellement stable d'un rebuild à l'autre, pas de
    // recalcul aléatoire à chaque frame (les particules sont générées une
    // seule fois dans initState).
    final random = math.Random(42);
    return List.generate(_confettiParticleCount, (i) {
      return _ConfettiParticle(
        angle: random.nextDouble() * 2 * math.pi,
        distance: 36 + random.nextDouble() * 90,
        fallDistance: 60 + random.nextDouble() * 100,
        size: 4 + random.nextDouble() * 4,
        rotations: (random.nextDouble() - 0.5) * 6,
        isCircle: random.nextBool(),
        color: _confettiColors[i % _confettiColors.length],
      );
    });
  }

  /// Envoie un event analytics best-effort — no-op silencieux si
  /// [DonySuccessScreen.analyticsContext] est `null` ou si `AnalyticsService`
  /// n'est pas enregistré dans `getIt` (tests widgets, previews).
  void _trackEvent(String name, [Map<String, Object> extra = const {}]) {
    final analyticsContext = widget.analyticsContext;
    if (analyticsContext == null) return;
    unawaited(
      getItSafe<AnalyticsService>()?.logEvent(
        name,
        properties: {'context': analyticsContext, ...extra},
      ),
    );
  }

  void _handleCtaTap() {
    _trackEvent(AnalyticsEvents.successScreenCtaTapped);
    widget.onCta();
  }

  void _handleSecondaryTap() {
    _trackEvent(AnalyticsEvents.successScreenSecondaryTapped);
    widget.onSecondary!();
  }

  void _handleTertiaryTap() {
    _trackEvent(AnalyticsEvents.successScreenTertiaryTapped);
    widget.onTertiary!();
  }

  void _handleExtraTap(int index) {
    _trackEvent(AnalyticsEvents.successScreenTertiaryTapped, {
      'position': index + 2,
    });
    widget.extraActions[index].onTap();
  }

  /// Lignes de « Et maintenant ? » : lignes propres au contexte, puis l'action
  /// tertiaire, puis les actions supplémentaires (mêmes événements analytics
  /// que leurs liens de la mise en page [DonySuccessLayout.hero]).
  List<Widget> _nextStepRows() {
    return [
      ...widget.listItems,
      if (widget.tertiaryLabel != null && widget.onTertiary != null)
        _NextStepRow(
          key: const Key('success-screen-tertiary'),
          label: widget.tertiaryLabel!,
          subtitle: widget.tertiarySubtitle,
          iconAsset: widget.tertiaryIconAsset,
          onTap: _handleTertiaryTap,
        ),
      for (final (i, action) in widget.extraActions.indexed)
        _NextStepRow(
          key: Key('success-screen-extra-$i'),
          label: action.label,
          subtitle: action.subtitle,
          iconAsset: action.iconAsset,
          onTap: () => _handleExtraTap(i),
        ),
    ];
  }

  void _handleClose(BuildContext context) {
    _trackEvent(AnalyticsEvents.successScreenClosed);
    if (widget.onClose != null) {
      widget.onClose!();
      return;
    }
    final router = GoRouter.of(context);
    // Écran poussé hors GoRouter (MaterialPageRoute, après une offre
    // envoyée par exemple) : depuis /home, `go('/home')` ne change aucune
    // page et la route restait affichée, la croix ne fermait rien
    // (FLUTTER-P5). On la retire d'abord.
    final route = ModalRoute.of(context);
    if (route != null && route.settings is! Page && route.isCurrent) {
      Navigator.of(context).pop();
    }
    router.go('/home');
  }

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final closeLabel = context.l10n.commonClose;
    final isBanner = widget.layout == DonySuccessLayout.banner;
    final rows = isBanner ? _nextStepRows() : const <Widget>[];

    return PopScope(
      // Seules sorties autorisées : le CTA et le bouton fermer (X). Le retour
      // arrière système (geste iOS / bouton Android) doit être ignoré pour
      // éviter d'exposer le formulaire sous-jacent (risque de double soumission).
      canPop: false,
      child: Scaffold(
        appBar: DonyAppBar(
          title: '',
          showBackButton: false,
          actions: [
            if (widget.showCloseButton)
              Padding(
                padding: const EdgeInsets.only(right: DonySpacing.base),
                child: Tooltip(
                  message: closeLabel,
                  child: Semantics(
                    button: true,
                    label: closeLabel,
                    child: InkWell(
                      onTap: () => _handleClose(context),
                      customBorder: const CircleBorder(),
                      child: Container(
                        width: DonySpacing.icon,
                        height: DonySpacing.icon,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: cs.surface,
                          border: Border.all(color: cs.outline),
                        ),
                        child: DonyIcon(
                          'x',
                          size: DonySpacing.iconSm,
                          color: cs.onSurface,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        body: Builder(
          builder: (context) {
            final h = DonyLayout.hPadding(context);
            // Barre de navigation système (3 boutons Android) : les boutons
            // restent dans une zone fixe en bas, au-dessus d'elle, jamais
            // dessous (un tap sur leur bas déclenchait la touche Accueil).
            // `padding` peut être à 0 quand l'app est en bord à bord ou que
            // le Scaffold a consommé l'inset : on prend le MAX avec
            // `viewPadding`, qui garde la valeur réelle de la barre.
            final mq = MediaQuery.of(context);
            final systemBottom = math.max(
              mq.padding.bottom,
              mq.viewPadding.bottom,
            );
            Widget fadeScale(Widget w) => w
                .animate()
                .fadeIn(duration: 400.ms)
                .scale(
                  begin: const Offset(0.92, 0.92),
                  curve: Curves.easeOutCubic,
                );
            return Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(
                      h,
                      isBanner ? DonySpacing.base : DonySpacing.xxl,
                      h,
                      DonySpacing.lg,
                    ),
                    child: DonyLayout.constrained(
                      context,
                      fadeScale(
                        Column(
                          crossAxisAlignment: isBanner
                              ? CrossAxisAlignment.stretch
                              : CrossAxisAlignment.center,
                          children: [
                            if (!isBanner) ...[
                              const SizedBox(height: DonySpacing.xxl),
                              SizedBox(
                                width: _confettiAreaSize,
                                height: _confettiAreaSize,
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    if (!_reducedMotion)
                                      Positioned.fill(
                                        child: IgnorePointer(
                                          key: const ValueKey(
                                            'dony-success-confetti',
                                          ),
                                          child: AnimatedBuilder(
                                            animation: _confettiController,
                                            builder: (context, _) =>
                                                CustomPaint(
                                                  painter: _ConfettiPainter(
                                                    progress: Curves.easeOut
                                                        .transform(
                                                          _confettiController
                                                              .value,
                                                        ),
                                                    particles:
                                                        _confettiParticles,
                                                  ),
                                                ),
                                          ),
                                        ),
                                      ),
                                    DonyMascotteAnimated(
                                      type: widget.mascotteType,
                                      size: DonyMascotteSize.lg,
                                      withGlow: true,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: DonySpacing.xl),
                              Text(
                                widget.title,
                                style: tt.displayLarge,
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: DonySpacing.md),
                              Text(
                                widget.subtitle,
                                textAlign: TextAlign.center,
                                style: tt.bodyLarge?.copyWith(
                                  color: cs.onSurfaceVariant,
                                  height: 1.5,
                                ),
                              ),
                            ] else
                              _SuccessBanner(
                                title: widget.title,
                                subtitle: widget.subtitle,
                              ),
                            if (widget.extra case final extra?) ...[
                              SizedBox(
                                height: isBanner
                                    ? DonySpacing.md
                                    : DonySpacing.xl,
                              ),
                              extra,
                            ],
                            if (isBanner && rows.isNotEmpty) ...[
                              const SizedBox(height: DonySpacing.lg),
                              Text(
                                widget.nextStepsTitle ??
                                    context.l10n.successScreenNextTitle,
                                key: const Key('success-screen-next-title'),
                                style: tt.labelMedium?.copyWith(
                                  color: cs.onSurfaceVariant,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.4,
                                ),
                              ),
                              const SizedBox(height: DonySpacing.sm),
                              _NextStepsCard(rows: rows),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                // Zone des boutons : fixe, bornée en hauteur (défile si
                // l'écran est minuscule), au-dessus de la barre système.
                Flexible(
                  flex: 0,
                  child: SingleChildScrollView(
                    key: const Key('success-screen-actions'),
                    padding: EdgeInsets.fromLTRB(
                      h,
                      DonySpacing.sm,
                      h,
                      DonyLayout.actionBarGap(systemBottom),
                    ),
                    child: DonyLayout.constrained(
                      context,
                      fadeScale(
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            DonyButton(
                              label: widget.ctaLabel,
                              variant: widget.ctaVariant,
                              isLoading: widget.ctaLoading,
                              onPressed: widget.ctaLoading
                                  ? null
                                  : _handleCtaTap,
                            ),
                            if (widget.secondaryLabel != null &&
                                widget.onSecondary != null) ...[
                              const SizedBox(height: DonySpacing.md),
                              DonyButton(
                                label: widget.secondaryLabel!,
                                variant: DonyButtonVariant.secondary,
                                iconAsset: widget.secondaryIconAsset,
                                onPressed: _handleSecondaryTap,
                              ),
                            ],
                            if (!isBanner &&
                                widget.tertiaryLabel != null &&
                                widget.onTertiary != null) ...[
                              const SizedBox(height: DonySpacing.sm),
                              DonyButton(
                                key: const Key('success-screen-tertiary'),
                                label: widget.tertiaryLabel!,
                                variant: DonyButtonVariant.ghost,
                                onPressed: _handleTertiaryTap,
                              ),
                            ],
                            if (!isBanner)
                              for (final (i, action)
                                  in widget.extraActions.indexed)
                                Padding(
                                  padding: const EdgeInsets.only(
                                    top: DonySpacing.sm,
                                  ),
                                  child: DonyButton(
                                    key: Key('success-screen-extra-$i'),
                                    label: action.label,
                                    variant: DonyButtonVariant.ghost,
                                    onPressed: () => _handleExtraTap(i),
                                  ),
                                ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Bandeau de confirmation de [DonySuccessLayout.banner] : pastille verte avec
/// une coche, titre et sous-titre sur une ligne compacte.
class _SuccessBanner extends StatelessWidget {
  const _SuccessBanner({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Container(
      key: const Key('success-screen-banner'),
      padding: const EdgeInsets.all(DonySpacing.base),
      decoration: BoxDecoration(
        color: DonyColors.success50,
        borderRadius: BorderRadius.circular(DonyRadius.xl),
        border: Border.all(
          color: DonyColors.success500.withValues(alpha: 0.28),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: DonyColors.success500,
            ),
            alignment: Alignment.center,
            child: const DonyIcon('check', size: 26, color: Colors.white),
          ),
          const SizedBox(width: DonySpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: tt.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: DonyColors.success700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: tt.bodyMedium?.copyWith(color: DonyColors.success700),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Carte blanche de « Et maintenant ? » : ses lignes séparées par un filet
/// qui démarre sous l'icône.
class _NextStepsCard extends StatelessWidget {
  const _NextStepsCard({required this.rows});

  final List<Widget> rows;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      key: const Key('success-screen-next-steps'),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(DonyRadius.xl),
        border: donyCardBorder(context),
        boxShadow: DonyShadow.sm,
      ),
      child: Column(
        children: [
          for (final (i, row) in rows.indexed) ...[
            if (i > 0)
              Divider(
                height: 1,
                thickness: 1,
                indent: DonySpacing.base + 40 + DonySpacing.md,
                color: cs.outline,
              ),
            row,
          ],
        ],
      ),
    );
  }
}

/// Ligne d'action de [_NextStepsCard] : icône, libellé sur une ligne,
/// précision facultative, chevron.
class _NextStepRow extends StatelessWidget {
  const _NextStepRow({
    super.key,
    required this.label,
    required this.onTap,
    this.subtitle,
    this.iconAsset,
  });

  final String label;
  final String? subtitle;
  final String? iconAsset;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      label: subtitle == null
          ? label
          : '$label. $subtitle', // i18n-ignore : format, valeurs déjà localisées par l'appelant
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: DonySpacing.base,
              vertical: DonySpacing.sm,
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: cs.primaryContainer,
                    borderRadius: BorderRadius.circular(DonyRadius.md),
                  ),
                  alignment: Alignment.center,
                  child: DonyIcon(
                    iconAsset ?? 'chevron-right',
                    size: 20,
                    color: cs.primary,
                  ),
                ),
                const SizedBox(width: DonySpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: tt.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (subtitle != null)
                        Text(
                          subtitle!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: tt.bodySmall?.copyWith(
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: DonySpacing.sm),
                DonyIcon('chevron-right', size: 18, color: cs.onSurfaceVariant),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Description physique d'une particule de confetti — position de lancer,
/// trajectoire et apparence figées à la génération (voir
/// [_DonySuccessScreenState._generateConfettiParticles]).
@immutable
class _ConfettiParticle {
  const _ConfettiParticle({
    required this.angle,
    required this.distance,
    required this.fallDistance,
    required this.size,
    required this.rotations,
    required this.isCircle,
    required this.color,
  });

  /// Direction du lancer, en radians (0 = droite, sens horaire).
  final double angle;

  /// Distance parcourue en éventail (fan out) avant que la gravité prenne
  /// le relais, en px.
  final double distance;

  /// Chute additionnelle en fin de course (gravité), en px.
  final double fallDistance;

  /// Côté du carré / diamètre du cercle, en px — 4 à 8px (discret).
  final double size;

  /// Nombre de tours sur la durée du burst (peut être négatif).
  final double rotations;

  final bool isCircle;
  final Color color;
}

/// Peint un burst de confettis discret centré sur la mascotte de
/// [DonySuccessScreen]. `progress` (0 → 1) est déjà passé par l'appelant à
/// travers une courbe easeOut — le painter ne fait qu'interpoler la
/// trajectoire de chaque particule et son opacité.
class _ConfettiPainter extends CustomPainter {
  const _ConfettiPainter({required this.progress, required this.particles});

  final double progress;
  final List<_ConfettiParticle> particles;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;
    final center = Offset(size.width / 2, size.height / 2);

    for (final particle in particles) {
      // Éventail rapide (les 60% premiers du run), puis la gravité domine.
      final fanOut = math.min(progress * 1.6, 1.0);
      final dx = math.cos(particle.angle) * particle.distance * fanOut;
      final dy =
          math.sin(particle.angle) * particle.distance * fanOut +
          particle.fallDistance * progress * progress;

      // Fade in rapide (10% du run) puis fade out linéaire sur le reste —
      // « subtile, pas carnaval ».
      final opacity = progress < 0.1
          ? progress / 0.1
          : (1 - (progress - 0.1) / 0.9).clamp(0.0, 1.0);
      if (opacity <= 0) continue;

      final paint = Paint()..color = particle.color.withValues(alpha: opacity);
      final position = center + Offset(dx, dy);

      canvas.save();
      canvas.translate(position.dx, position.dy);
      canvas.rotate(particle.rotations * progress * 2 * math.pi);
      if (particle.isCircle) {
        canvas.drawCircle(Offset.zero, particle.size / 2, paint);
      } else {
        canvas.drawRect(
          Rect.fromCenter(
            center: Offset.zero,
            width: particle.size,
            height: particle.size * 0.6,
          ),
          paint,
        );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
