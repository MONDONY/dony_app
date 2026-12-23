import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Rangée d'éléments de même largeur, tous à la hauteur du plus haut.
///
/// Chaque élément est d'abord mesuré à sa hauteur naturelle, puis remis en
/// page à la hauteur commune : un élément qui veut remplir cette hauteur
/// (carte de trajet en `fillHeight`) s'étire, les autres restent en haut.
/// Contrairement à `IntrinsicHeight`, aucune dimension intrinsèque n'est
/// demandée aux éléments : un `LayoutBuilder` à l'intérieur reste permis.
///
/// Un élément qui change seul de hauteur (étiquette arrivée après le premier
/// affichage) fait remesurer toute la rangée.
///
/// À placer dans un défilement horizontal : la rangée prend la somme des
/// largeurs et des écarts.
class EqualHeightRow extends MultiChildRenderObjectWidget {
  const EqualHeightRow({
    super.key,
    required this.itemWidth,
    this.gap = 0,
    super.children,
  });

  /// Largeur de chaque élément.
  final double itemWidth;

  /// Écart entre deux éléments.
  final double gap;

  @override
  RenderEqualHeightRow createRenderObject(BuildContext context) =>
      RenderEqualHeightRow(
        itemWidth: itemWidth,
        gap: gap,
        textDirection: Directionality.maybeOf(context) ?? TextDirection.ltr,
      );

  @override
  void updateRenderObject(
    BuildContext context,
    RenderEqualHeightRow renderObject,
  ) {
    renderObject
      ..itemWidth = itemWidth
      ..gap = gap
      ..textDirection = Directionality.maybeOf(context) ?? TextDirection.ltr;
  }
}

class _EqualHeightParentData extends ContainerBoxParentData<RenderBox> {}

/// Rendu de [EqualHeightRow].
class RenderEqualHeightRow extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _EqualHeightParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _EqualHeightParentData> {
  RenderEqualHeightRow({
    required double itemWidth,
    required double gap,
    required TextDirection textDirection,
  }) : _itemWidth = itemWidth,
       _gap = gap,
       _textDirection = textDirection;

  double _itemWidth;
  double get itemWidth => _itemWidth;
  set itemWidth(double value) {
    if (value == _itemWidth) return;
    _itemWidth = value;
    markNeedsLayout();
  }

  double _gap;
  double get gap => _gap;
  set gap(double value) {
    if (value == _gap) return;
    _gap = value;
    markNeedsLayout();
  }

  TextDirection _textDirection;
  TextDirection get textDirection => _textDirection;
  set textDirection(TextDirection value) {
    if (value == _textDirection) return;
    _textDirection = value;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _EqualHeightParentData) {
      child.parentData = _EqualHeightParentData();
    }
  }

  double get _totalWidth =>
      childCount == 0 ? 0 : childCount * itemWidth + (childCount - 1) * gap;

  @override
  void performLayout() {
    // 1. Hauteur naturelle de chaque élément, sans plafond de hauteur.
    var height = 0.0;
    var child = firstChild;
    while (child != null) {
      child.layout(
        BoxConstraints.tightFor(width: itemWidth),
        parentUsesSize: true,
      );
      height = math.max(height, child.size.height);
      child = childAfter(child);
    }
    // 2. Même hauteur pour tous, placés de gauche à droite (ou l'inverse).
    //
    // La hauteur commune est un minimum, pas une hauteur fermée : sous des
    // contraintes serrées, un élément devient une frontière de mise en page,
    // et la rangée ne saurait plus rien d'un contenu qui grandit après coup
    // (bas de carte coupé). Aucun n'est plus haut que ce minimum, donc chacun
    // prend exactement cette hauteur. Seul un plafond du parent la ferme.
    final capped = height > constraints.maxHeight;
    if (capped) height = constraints.maxHeight;
    final common = BoxConstraints(
      minWidth: itemWidth,
      maxWidth: itemWidth,
      minHeight: height,
      maxHeight: capped ? height : double.infinity,
    );
    final width = _totalWidth;
    var x = 0.0;
    child = firstChild;
    while (child != null) {
      child.layout(common, parentUsesSize: true);
      final pd = child.parentData! as _EqualHeightParentData;
      final dx = textDirection == TextDirection.rtl ? width - x - itemWidth : x;
      pd.offset = Offset(dx, 0);
      x += itemWidth + gap;
      child = childAfter(child);
    }
    size = constraints.constrain(Size(width, height));
  }

  @override
  double computeMinIntrinsicWidth(double height) => _totalWidth;

  @override
  double computeMaxIntrinsicWidth(double height) => _totalWidth;

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}
