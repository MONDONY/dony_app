import 'package:dony/features/shopping/domain/shopping_parcel_tabs.dart';
import 'package:flutter/material.dart';

/// Contenu de l'onglet ouvert.
///
/// Le colis, une fois vu, reste monté : on le retrouve où l'on en était. La
/// discussion n'existe que tant qu'elle est ouverte : un message n'est jamais
/// marqué lu sans être vu.
class ShoppingParcelTabView extends StatefulWidget {
  const ShoppingParcelTabView({
    super.key,
    required this.tab,
    required this.parcel,
    required this.discussion,
  });

  final ShoppingParcelTab tab;
  final Widget parcel;
  final WidgetBuilder discussion;

  @override
  State<ShoppingParcelTabView> createState() => _ShoppingParcelTabViewState();
}

class _ShoppingParcelTabViewState extends State<ShoppingParcelTabView> {
  bool _parcelSeen = false;

  @override
  Widget build(BuildContext context) {
    final onParcel = widget.tab == ShoppingParcelTab.parcel;
    _parcelSeen = _parcelSeen || onParcel;
    return Stack(
      fit: StackFit.expand,
      children: [
        if (_parcelSeen)
          Visibility(
            key: const Key('shopping-parcel-content'),
            visible: onParcel,
            maintainState: true,
            child: widget.parcel,
          ),
        if (!onParcel) widget.discussion(context),
      ],
    );
  }
}
