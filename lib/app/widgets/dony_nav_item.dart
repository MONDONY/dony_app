import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:flutter/material.dart';

/// Onglet de la barre du bas de Yadony ([DonyNavCapsule]).
///
/// L'onglet choisi se lit à trois signes : la pastille bleu clair PARTAGÉE qui
/// glisse sous lui (peinte par la capsule), l'icône pleine ou épaissie, et le
/// libellé en gras. Il n'y a donc pas que la couleur.
///
/// En mode avatar ([avatarName] renseigné), affiche la photo de profil avec un
/// anneau primary à l'état choisi.
///
/// Quand la capsule se réduit ([compactness] vers 1), le libellé s'efface et
/// l'icône reste centrée. Le nom de l'onglet reste annoncé par le
/// [Semantics.label] ; le libellé visible est exclu de l'arbre sémantique pour
/// éviter la double annonce. Public pour pouvoir être testé isolément.
class DonyNavItem extends StatelessWidget {
  const DonyNavItem({
    super.key,
    this.icon,
    this.outlinedIcon,
    this.iconAsset,
    required this.label,
    required this.index,
    required this.currentIndex,
    required this.onTap,
    this.badgeCount = 0,
    this.showDot = false,
    this.isPro = false,
    this.avatarUrl,
    this.avatarName,
    this.compactness = kAlwaysDismissedAnimation,
  }) : assert(
         avatarName != null ||
             iconAsset != null ||
             (icon != null && outlinedIcon != null),
         'DonyNavItem requiert iconAsset, ou (icon + outlinedIcon), ou avatarName', // i18n-ignore
       );

  final IconData? icon;
  final IconData? outlinedIcon;

  /// Nom d'un SVG Lucide dans `assets/icons/` (sans extension). Prioritaire sur
  /// [icon]/[outlinedIcon]. L'onglet choisi montre la variante
  /// `<nom>-active.svg`, pleine ou au trait épaissi.
  final String? iconAsset;
  final String label;
  final int index;
  final int currentIndex;
  final VoidCallback onTap;
  final int badgeCount;

  /// Point d'attention sans chiffre — allumé quand l'onglet a du « nouveau »
  /// à signaler mais qu'aucun décompte précis n'a de sens (ex. Activités qui
  /// agrège demandes reçues + négociations + alertes). Ignoré si [badgeCount]
  /// porte déjà un nombre.
  final bool showDot;

  final bool isPro;

  /// Si renseigné, l'onglet affiche la photo de profil (style Facebook) au lieu
  /// de l'icône — anneau primary quand actif, initiales en repli sans photo.
  final String? avatarUrl;
  final String? avatarName;

  /// Réduction de la barre : 0 entière, 1 réduite (libellé effacé).
  final Animation<double> compactness;

  /// Boîte de l'icône, repère des badges.
  static const double iconBoxWidth = 44;
  static const double iconBoxHeight = 25;
  static const double _iconSize = 23;
  static const double _labelGap = 3;

  bool get _active => index == currentIndex;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isAvatar = avatarName != null;

    final activeColor = _activeColor(context);
    final color = _active ? activeColor : cs.onSurfaceVariant;
    final badgeRing = Theme.of(context).brightness == Brightness.dark
        ? DonyColors.neutralDark200
        : cs.surface;

    return Semantics(
      button: true,
      selected: _active,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: iconBoxWidth,
              height: iconBoxHeight,
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.center,
                children: [
                  if (isAvatar) _buildAvatar(context) else _buildIcon(color),
                  if (badgeCount > 0)
                    Positioned(
                      left: 26,
                      top: -5,
                      child: _NavBadge(count: badgeCount, ringColor: badgeRing),
                    ),
                  if (showDot && badgeCount <= 0 && !isPro)
                    Positioned(
                      left: 30,
                      top: -3,
                      child: Container(
                        width: 11,
                        height: 11,
                        decoration: BoxDecoration(
                          color: DonyColors.error,
                          shape: BoxShape.circle,
                          border: Border.all(color: badgeRing, width: 2),
                        ),
                      ),
                    ),
                  if (isPro && !isAvatar)
                    Positioned(
                      left: 28,
                      top: -3,
                      child: Container(
                        width: 14,
                        height: 14,
                        decoration: const BoxDecoration(
                          color: DonyColors.warning,
                          shape: BoxShape.circle,
                        ),
                        child: const DonyIcon(
                          'star',
                          color: DonyColors.white,
                          size: 9,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            _FadingLabel(
              compactness: compactness,
              child: Padding(
                padding: const EdgeInsets.only(top: _labelGap),
                child: ExcludeSemantics(
                  // Même règle que les barres iOS et Android : le libellé suit
                  // peu la taille de texte du téléphone, la place est comptée.
                  child: MediaQuery.withClampedTextScaling(
                    maxScaleFactor: 1.15,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        label,
                        maxLines: 1,
                        softWrap: false,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          fontSize: 11,
                          color: color,
                          fontWeight: _active
                              ? FontWeight.w700
                              : FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Icône et libellé de l'onglet choisi, lisibles sur la pastille bleu clair
  /// (5,2:1 en clair, 5,6:1 en sombre).
  static Color _activeColor(BuildContext context) {
    if (context.a11y.highContrast) return Theme.of(context).colorScheme.primary;
    return Theme.of(context).brightness == Brightness.dark
        ? DonyColors.blueDark300
        : DonyColors.blue600;
  }

  Widget _buildIcon(Color color) {
    final key = ValueKey('${index}_${_active ? 'a' : 'i'}');
    final asset = iconAsset;
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      transitionBuilder: (child, animation) => ScaleTransition(
        scale: animation,
        child: FadeTransition(opacity: animation, child: child),
      ),
      child: asset != null
          ? DonyIcon(
              _active ? '$asset-active' : asset,
              key: key,
              size: _iconSize,
              color: color,
            )
          : Icon(
              _active ? icon : outlinedIcon,
              key: key,
              size: _iconSize,
              color: color,
            ),
    );
  }

  /// Photo de profil + anneau primary à l'état choisi — mode avatar.
  Widget _buildAvatar(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      foregroundDecoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: _active ? cs.primary : Colors.transparent,
          width: 2,
          strokeAlign: BorderSide.strokeAlignOutside,
        ),
      ),
      child: DonyAvatar(
        name: avatarName!,
        imageUrl: avatarUrl,
        size: DonyAvatarSize.xs,
      ),
    );
  }
}

/// Libellé qui s'efface et rend sa hauteur quand la barre se réduit.
class _FadingLabel extends StatelessWidget {
  const _FadingLabel({required this.compactness, required this.child});

  final Animation<double> compactness;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: compactness,
      child: child,
      builder: (context, child) {
        final t = compactness.value;
        return ClipRect(
          child: Align(
            alignment: Alignment.topCenter,
            heightFactor: 1 - t,
            // Effacé avant la moitié du trajet : jamais de texte rogné.
            child: Opacity(opacity: (1 - 2.5 * t).clamp(0, 1), child: child),
          ),
        );
      },
    );
  }
}

class _NavBadge extends StatelessWidget {
  final int count;
  final Color ringColor;
  const _NavBadge({required this.count, required this.ringColor});

  @override
  Widget build(BuildContext context) {
    final label = count > 99 ? '99+' : count.toString();
    return Container(
      constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
      padding: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        color: DonyColors.error,
        borderRadius: const BorderRadius.all(Radius.circular(DonyRadius.full)),
        border: Border.all(color: ringColor, width: 2),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: DonyColors.white,
          height: 1.4,
        ),
        textAlign: TextAlign.center,
      ),
    );
  }
}
