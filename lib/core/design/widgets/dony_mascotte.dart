import 'dart:async';

import 'package:dony/core/design/tokens/animation_tokens.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

/// Côté de décodage des images, en pixels : c'est aussi leur taille réelle.
///
/// La plus grande taille de rendu réellement employée est [DonyMascotteSize.lg]
/// (160 pt) ; 480 px la couvre jusqu'à un ratio de 3. Volontairement constant
/// plutôt que dérivé de la taille demandée : `ResizeImage` est clé par
/// dimension cible, donc un calcul par taille ferait vivre plusieurs copies
/// décodées du même fichier dans l'`ImageCache`.
const int _kDecodeSize = 480;

/// Situations de la mascotte 3D. Chacune a une boucle animée ([animatedPath])
/// et une image fixe ([assetPath]), exportées depuis le modèle 3D.
enum DonyMascotteType {
  joyeux,
  bienvenue,
  confiant,
  securise,
  succes,
  enCourse,
  assis,
  aucunResultat,
  attente,
  erreur,
  erreurLegere,
  colisScanne,
  colisLivre,
  identite;

  String get _geste => switch (this) {
    joyeux || bienvenue => 'coucou',
    confiant || enCourse => 'valise',
    securise => 'piece',
    succes => 'saut',
    assis => 'loupe',
    aucunResultat => 'epaules',
    attente => 'attente',
    erreur || erreurLegere => 'oups',
    colisScanne => 'scan',
    colisLivre => 'livraison',
    identite => 'passeport',
  };

  /// Image fixe : mouvement réduit, ou mascotte animée par son parent.
  String get assetPath => 'assets/mascotte/${_geste}_fixe.webp';

  /// Boucle animée (WebP à fond transparent, 15 images par seconde).
  String get animatedPath => 'assets/mascotte/$_geste.webp';

  String semanticLabel(AppLocalizations l) => switch (this) {
    joyeux => l.dsMascotteJoyeux,
    bienvenue => l.dsMascotteBienvenue,
    confiant => l.dsMascotteConfiant,
    securise => l.dsMascotteSecurise,
    succes => l.dsMascotteSucces,
    enCourse => l.dsMascotteEnCourse,
    assis => l.dsMascotteAssis,
    aucunResultat => l.dsMascotteAucunResultat,
    attente => l.dsMascotteAttente,
    erreur => l.dsMascotteErreur,
    erreurLegere => l.dsMascotteErreurLegere,
    colisScanne => l.dsMascotteColisScanne,
    colisLivre => l.dsMascotteColisLivre,
    identite => l.dsMascotteIdentite,
  };
}

enum DonyMascotteSize {
  sm(64),
  md(96),
  lg(160),
  xl(240);

  const DonyMascotteSize(this.dimension);
  final double dimension;
}

/// Widget de base : l'image fixe, ou la boucle animée si [animated] est vrai.
/// Préférer [DonyMascotteAnimated] pour tout nouvel usage.
/// Ne jamais utiliser `Image.asset('assets/mascotte/...')` directement.
class DonyMascotte extends StatelessWidget {
  const DonyMascotte({
    super.key,
    required this.type,
    this.size = DonyMascotteSize.md,
    this.customDimension,
    this.fit = BoxFit.contain,
    this.borderRadius,
    this.animated = false,
  });

  final DonyMascotteType type;
  final DonyMascotteSize size;

  /// Override de la taille standard. Prend le pas sur [size] si non null.
  final double? customDimension;

  final BoxFit fit;

  /// Applique un ClipRRect si non null.
  final BorderRadius? borderRadius;

  /// Joue le geste une dizaine de secondes, puis se pose. Ignoré quand la
  /// réduction du mouvement est active : l'image fixe le remplace. Le geste est
  /// suspendu sous un écran qui le recouvre (`TickerMode`).
  final bool animated;

  @override
  Widget build(BuildContext context) {
    final dim = customDimension ?? size.dimension;
    final plays = animated && !MediaQuery.disableAnimationsOf(context);
    final label = type.semanticLabel(context.l10n);
    final image = plays
        ? _Boucle(
            key: ValueKey(type.animatedPath),
            path: type.animatedPath,
            dimension: dim,
            fit: fit,
            semanticLabel: label,
          )
        : _image(type.assetPath, dim, fit, label);
    if (borderRadius != null) {
      return ClipRRect(borderRadius: borderRadius!, child: image);
    }
    return image;
  }
}

Image _image(String path, double dim, BoxFit fit, String label) => Image.asset(
  path,
  width: dim,
  height: dim,
  fit: fit,
  cacheWidth: _kDecodeSize,
  cacheHeight: _kDecodeSize,
  semanticLabel: label,
);

/// Boucle d'un geste. Le fichier porte son nombre de tours (une dizaine de
/// secondes, trente pour l'attente) : la mascotte se pose ensuite sur sa
/// dernière image. Sans cette fin, elle occupait 71 % d'un cœur du Redmi A5
/// aussi longtemps qu'une liste vide restait ouverte (mesuré le 23/12/2026).
class _Boucle extends StatefulWidget {
  const _Boucle({
    super.key,
    required this.path,
    required this.dimension,
    required this.fit,
    required this.semanticLabel,
  });

  final String path;
  final double dimension;
  final BoxFit fit;
  final String semanticLabel;

  @override
  State<_Boucle> createState() => _BoucleState();
}

class _BoucleState extends State<_Boucle> {
  @override
  void dispose() {
    // Une boucle terminée reste terminée dans l'`ImageCache` : sans ce retrait,
    // la mascotte serait figée dès la deuxième visite de l'écran.
    unawaited(
      ResizeImage(
        AssetImage(widget.path),
        width: _kDecodeSize,
        height: _kDecodeSize,
      ).evict(),
    );
    super.dispose();
  }

  // Une image nouvelle 15 fois par seconde : sans frontière de repeinture, elle
  // ferait redessiner toute la couche parente à chaque fois.
  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: _image(
      widget.path,
      widget.dimension,
      widget.fit,
      widget.semanticLabel,
    ),
  );
}

/// Wrapper animé autour de [DonyMascotte] avec presets flutter_animate par type.
///
/// Le preset ne joue que l'entrée (< 500 ms) ; ensuite, c'est le geste 3D qui
/// vit une dizaine de secondes, puis la mascotte se pose. Quand l'utilisateur a demandé la réduction du mouvement,
/// l'image fixe remplace la boucle.
///
/// ```dart
/// // Entrée standard
/// DonyMascotteAnimated(type: DonyMascotteType.joyeux, size: DonyMascotteSize.lg)
///
/// // Succès, sur un disque de fond
/// DonyMascotteAnimated(type: DonyMascotteType.securise, withGlow: true)
/// ```
class DonyMascotteAnimated extends StatelessWidget {
  const DonyMascotteAnimated({
    super.key,
    required this.type,
    this.size = DonyMascotteSize.md,
    this.customDimension,
    this.fit = BoxFit.contain,
    this.withGlow = false,
  });

  final DonyMascotteType type;
  final DonyMascotteSize size;
  final double? customDimension;
  final BoxFit fit;

  /// Disque uni (`cs.primaryContainer`) derrière la mascotte — réservé aux
  /// écrans success/KYC.
  final bool withGlow;

  @override
  Widget build(BuildContext context) {
    final mascot = DonyMascotte(
      type: type,
      size: size,
      customDimension: customDimension,
      fit: fit,
      animated: true,
    );

    return _wrapGlow(context, _animate(mascot));
  }

  Widget _wrapGlow(BuildContext context, Widget mascot) {
    if (!withGlow) {
      return mascot;
    }

    final dim = customDimension ?? size.dimension;
    final cs = Theme.of(context).colorScheme;

    return SizedBox(
      width: dim * 1.4,
      height: dim * 1.4,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: dim * 1.4,
            height: dim * 1.4,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              // Aplat discret, pas de halo en dégradé (demande du
              // propriétaire : couleurs unies).
              color: cs.primaryContainer,
            ),
          ),
          mascot,
        ],
      ),
    );
  }

  /// Entrée qui grandit — pour les moments positifs (accueil, validation).
  Widget _scaleIn(
    Widget child, {
    required double begin,
    required int fade,
    required int scale,
    Curve curve = Curves.easeOutBack,
  }) => child
      .animate()
      .fadeIn(duration: fade.ms)
      .scaleXY(begin: begin, duration: scale.ms, curve: curve);

  /// Entrée qui glisse — pour les états de progression et les alertes.
  Widget _slideIn(
    Widget child, {
    required int fade,
    required int slide,
    double dy = 0,
    double dx = 0,
  }) {
    final animation = child.animate().fadeIn(duration: fade.ms);
    return dx != 0
        ? animation.slideX(
            begin: dx,
            duration: slide.ms,
            curve: DonyCurve.enter,
          )
        : animation.slideY(
            begin: dy,
            duration: slide.ms,
            curve: DonyCurve.enter,
          );
  }

  Widget _animate(Widget child) => switch (type) {
    DonyMascotteType.joyeux => _scaleIn(
      child,
      begin: 0.85,
      fade: 400,
      scale: 500,
    ),
    DonyMascotteType.bienvenue => _scaleIn(
      child,
      begin: 0.90,
      fade: 350,
      scale: 450,
    ),
    DonyMascotteType.securise || DonyMascotteType.identite => _scaleIn(
      child,
      begin: 0.88,
      fade: 300,
      scale: 480,
    ),
    DonyMascotteType.succes || DonyMascotteType.colisLivre => _scaleIn(
      child,
      begin: 0.80,
      fade: 300,
      scale: 480,
    ),
    DonyMascotteType.assis || DonyMascotteType.attente => _scaleIn(
      child,
      begin: 0.92,
      fade: 450,
      scale: 450,
      curve: DonyCurve.enter,
    ),
    DonyMascotteType.aucunResultat => _scaleIn(
      child,
      begin: 0.90,
      fade: 400,
      scale: 420,
      curve: DonyCurve.enter,
    ),
    DonyMascotteType.confiant || DonyMascotteType.colisScanne => _slideIn(
      child,
      fade: 250,
      slide: 350,
      dy: 0.06,
    ),
    DonyMascotteType.erreurLegere => _slideIn(
      child,
      fade: 300,
      slide: 360,
      dy: 0.05,
    ),
    DonyMascotteType.enCourse => _slideIn(
      child,
      fade: 250,
      slide: 400,
      dx: -0.1,
    ),
    DonyMascotteType.erreur => _slideIn(
      child,
      fade: 300,
      slide: 320,
      dx: -0.03,
    ),
  };
}
