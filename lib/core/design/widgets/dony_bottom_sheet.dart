import 'dart:math' as math;

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/services/analytics_route_filter.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// Helper pour afficher un bottom sheet standardisé Yadony.
///
/// Usage :
/// ```dart
/// DonyBottomSheet.show(
///   context,
///   title: 'Trier par',
///   stickyBottom: DonyButton(label: 'Confirmer', onPressed: ...),
///   child: SortOptions(),
/// );
/// ```
///
/// Pied qui suit des données (un bouton qui apparaît ou disparaît pendant que
/// la feuille est ouverte) : [footer] au lieu de [stickyBottom], un widget qui
/// rend [DonyBottomSheetFooter] et lui passe son bouton, ou `null` quand il
/// n'y en a pas. Sans bouton, aucune bande (bordure, ombre) ne reste au bas
/// de la feuille : seule la marge de la zone sûre est gardée.
abstract final class DonyBottomSheet {
  static Future<T?> show<T>(
    BuildContext context, {
    required Widget child,
    String? title,
    Widget? titleWidget,
    String? subtitle,
    Widget? stickyBottom,
    Widget? footer,
    bool isDismissible = true,
    bool enableDrag = true,
    bool showHandle = true,
    bool isScrollControlled = true,
    bool isDanger = false,
    double? heightFraction,
    double? maxHeightFraction,
    Widget Function(Widget)? wrapper,
    bool showFeedback = false,
    String? analyticsName,
    bool maskReplay = false,
  }) {
    assert(
      stickyBottom == null || footer == null,
      'stickyBottom and footer are exclusive',
    );
    final screenHeight = MediaQuery.of(context).size.height;
    return showModalBottomSheet<T>(
      context: context,
      useRootNavigator: true,
      // Nom de route `/sheet/<analyticsName>` : `posthogRouteFilter` ne suit
      // que les feuilles nommées ainsi, qui remontent alors en `$screen`.
      // Sans nom, une feuille reste invisible dans PostHog (paiement,
      // acceptation d'offre, contre-offre… n'y apparaissaient jamais).
      routeSettings: analyticsName == null
          ? null
          : RouteSettings(name: '$kAnalyticsSheetRoutePrefix$analyticsName'),
      isScrollControlled: isScrollControlled,
      isDismissible: isDismissible,
      enableDrag: enableDrag,
      backgroundColor: Colors.transparent,
      constraints: heightFraction != null
          ? BoxConstraints(
              minHeight: screenHeight * heightFraction,
              maxHeight: screenHeight * heightFraction,
            )
          : null,
      builder: (ctx) {
        // Une feuille est visible dans le replay, ses champs de saisie étant
        // masqués un à un. [maskReplay] la masque en entier : paiements,
        // soldes, coordonnées bancaires.
        final Widget sheet = _DonyBottomSheetContent(
          title: title,
          titleWidget: titleWidget,
          subtitle: subtitle,
          showHandle: showHandle,
          isDanger: isDanger,
          expand: heightFraction != null,
          maxHeightFraction: maxHeightFraction,
          stickyBottom: stickyBottom,
          footer: footer,
          showFeedback: showFeedback,
          child: child,
        );
        final Widget content = maskReplay
            ? DonyReplayMask(child: sheet)
            : sheet;
        return wrapper != null ? wrapper(content) : content;
      },
    );
  }
}

class _DonyBottomSheetContent extends StatelessWidget {
  const _DonyBottomSheetContent({
    required this.child,
    this.title,
    this.titleWidget,
    this.subtitle,
    this.stickyBottom,
    this.footer,
    this.showHandle = true,
    this.isDanger = false,
    this.expand = false,
    this.maxHeightFraction,
    this.showFeedback = false,
  });

  final Widget child;
  final String? title;

  /// Titre qui suit des données (un `BlocBuilder` qui rend un `Text`), à la
  /// place de [title] : même en-tête, même style (`headlineSmall`). Le
  /// `wrapper` de `show` l'enveloppe comme le contenu.
  final Widget? titleWidget;
  final String? subtitle;
  final Widget? stickyBottom;

  /// Pied fourni tout entier par l'appelant ([DonyBottomSheet.show]) : il rend
  /// [DonyBottomSheetFooter], cadre compris, ou sa seule marge basse.
  final Widget? footer;
  final bool showHandle;
  final bool isDanger;
  final bool expand;

  /// Hauteur maximale de la feuille en part de l'écran (la feuille épouse son
  /// contenu jusque-là, puis le contenu défile, le pied reste collé). Remplace
  /// la marge haute de 10 %.
  final double? maxHeightFraction;

  /// Scarabée de signalement ([DonyFeedbackButton]) avant la croix de
  /// l'en-tête. Facultatif : une feuille qui tient lieu d'écran (détail d'un
  /// trajet) le porte, une feuille d'action courte s'en passe. Sans titre,
  /// pas d'en-tête, donc pas de scarabée.
  final bool showFeedback;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final mq = MediaQuery.of(context);
    // Le clavier recouvre déjà la barre de navigation : additionner les deux
    // comptait celle-ci deux fois et décollait le bouton du clavier
    // (FLUTTER-AM, Redmi).
    final bottomInset = mq.viewInsets.bottom > mq.viewPadding.bottom
        ? mq.viewInsets.bottom
        : mq.viewPadding.bottom;
    // Clavier ouvert : la marge haute de 10 % mangeait l'espace de saisie sur
    // un petit écran. La feuille monte alors jusque sous la barre d'état.
    final keyboardOpen = mq.viewInsets.bottom > 0;
    final topMargin = keyboardOpen
        ? mq.viewPadding.top + DonySpacing.sm
        : mq.size.height * 0.1;

    final hasHeader = title != null || titleWidget != null;
    final titleStyle = tt.headlineSmall?.copyWith(
      color: isDanger ? cs.error : null,
    );

    final bgColor = isDanger ? cs.errorContainer : cs.surface;
    final handleColor = isDanger
        ? cs.error.withValues(alpha: 0.35)
        : cs.onSurfaceVariant.withValues(alpha: 0.4);

    final scroll = SingleChildScrollView(
      // Faire défiler la feuille referme le clavier : sans ça, une
      // saisie en cours garde le clavier collé par-dessus les champs
      // suivants et les listes d'autocomplétion.
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: EdgeInsets.fromLTRB(
        DonySpacing.lg,
        hasHeader ? 0 : DonySpacing.sm,
        DonySpacing.lg,
        // Le pied ([stickyBottom] ou [footer]) porte la marge de la zone sûre.
        stickyBottom != null || footer != null
            ? DonySpacing.xl
            : DonySpacing.xl + bottomInset,
      ),
      // Material ancestor so ListTiles in sheet content paint ink above
      // the sheet's colored Container (Flutter 3.44 ListTile assertion).
      child: Material(type: MaterialType.transparency, child: child),
    );

    final cap = maxHeightFraction;
    final capped = cap != null && !expand;
    final sheet = Container(
      margin: expand || capped
          ? EdgeInsets.zero
          : EdgeInsets.only(top: topMargin),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(DonyRadius.sheet),
        ),
        boxShadow: DonyShadow.sheet,
      ),
      child: Column(
        mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (showHandle)
            Center(
              child: Container(
                margin: const EdgeInsets.only(top: DonySpacing.md),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: handleColor,
                  borderRadius: BorderRadius.circular(DonyRadius.full),
                ),
              ),
            ),
          if (hasHeader) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(
                DonySpacing.lg,
                DonySpacing.base,
                DonySpacing.base,
                0,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (titleWidget case final widget?)
                          DefaultTextStyle.merge(
                            style: titleStyle,
                            child: widget,
                          )
                        else
                          Text(title!, style: titleStyle),
                        if (subtitle != null) ...[
                          const SizedBox(height: DonySpacing.xs),
                          Text(
                            subtitle!,
                            style: tt.bodySmall?.copyWith(
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (showFeedback) const DonyFeedbackButton(),
                  IconButton(
                    tooltip: context.l10n.commonClose,
                    // `maybePop` consulte `PopScope`, contrairement à `pop` :
                    // une feuille qui protège une saisie en cours ne se fait
                    // donc plus vider par sa propre croix.
                    onPressed: () => Navigator.maybePop(context),
                    // Le SVG garde sa couleur d'origine (noire) sans teinte :
                    // invisible en mode sombre.
                    icon: DonyIcon('x', size: 20, color: cs.onSurfaceVariant),
                    style: IconButton.styleFrom(
                      foregroundColor: cs.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: DonySpacing.base),
          ] else
            const SizedBox(height: DonySpacing.sm),
          // Feuille à hauteur fixe (`heightFraction`) : le contenu prend toute la
          // place restante, le pied (`stickyBottom`) reste collé au bas de la
          // feuille, à portée de pouce. Sans hauteur fixe, la feuille épouse son
          // contenu.
          expand ? Expanded(child: scroll) : Flexible(child: scroll),
          if (stickyBottom case final bottom?)
            DonyBottomSheetFooter(isDanger: isDanger, child: bottom)
          else
            ?footer,
        ],
      ),
    );
    if (!capped) return sheet;
    // Jamais plus haut que l'écran sous la barre d'état.
    final maxHeight = math.min(
      mq.size.height * cap,
      mq.size.height - mq.viewPadding.top,
    );
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: sheet,
    );
  }
}

/// Pied collant d'une feuille [DonyBottomSheet] : bordure haute, ombre,
/// marges et zone sûre du bas. [child] `null` : rien d'autre que la marge de
/// la zone sûre, pour une feuille dont le bouton a disparu (pied passé par
/// `footer`, qui suit des données).
class DonyBottomSheetFooter extends StatelessWidget {
  const DonyBottomSheetFooter({super.key, this.child, this.isDanger = false});

  final Widget? child;

  /// Feuille d'action destructive : même fond que la feuille.
  final bool isDanger;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final mq = MediaQuery.of(context);
    final bottomInset = mq.viewInsets.bottom > mq.viewPadding.bottom
        ? mq.viewInsets.bottom
        : mq.viewPadding.bottom;
    final content = child;
    if (content == null) return SizedBox(height: bottomInset);
    return Container(
      key: const Key('donyBottomSheetFooter'),
      decoration: BoxDecoration(
        color: isDanger ? cs.errorContainer : cs.surface,
        border: Border(top: BorderSide(color: cs.outline)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      // Marge du bas : le clavier, sinon la règle commune des barres d'actions
      // ([DonyLayout.actionBarGap]).
      // SafeArea(top:false, bottom:false) protège uniquement les encoches
      // latérales/découpes (left/right par défaut) sur foldables et certains
      // Android ; les insets haut/bas sont gérés manuellement ci-dessus.
      padding: EdgeInsets.fromLTRB(
        0,
        DonyActionBar.topPadding,
        0,
        mq.viewInsets.bottom > mq.viewPadding.bottom
            ? mq.viewInsets.bottom + DonySpacing.md
            : DonyLayout.actionBarGap(mq.viewPadding.bottom),
      ),
      child: SafeArea(
        top: false,
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: DonySpacing.lg),
          child: content,
        ),
      ),
    );
  }
}
