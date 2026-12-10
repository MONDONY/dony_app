import 'package:dony/core/design/design_system.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// « Le QR ne marche pas ? » sous la caméra d'un magasinier (maquette 14) :
/// numéro du colis, « Chercher le colis », et « Chercher par nom » qui ouvre
/// « Colis du magasin » (recherche par prénom). Le contrôleur vit ici, jamais
/// dans l'écran.
class StoreNumberEntry extends StatefulWidget {
  const StoreNumberEntry({
    super.key,
    required this.onSearch,
    required this.onSearchByName,
    this.searching = false,
    this.focusNode,
  });

  final ValueChanged<String> onSearch;
  final VoidCallback onSearchByName;
  final bool searching;
  final FocusNode? focusNode;

  @override
  State<StoreNumberEntry> createState() => _StoreNumberEntryState();
}

class _StoreNumberEntryState extends State<StoreNumberEntry> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    if (_controller.text.trim().isEmpty || widget.searching) return;
    FocusScope.of(context).unfocus();
    widget.onSearch(_controller.text);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(DonyRadius.field),
      borderSide: BorderSide(color: cs.outline),
    );
    return Column(
      key: const Key('store-number-entry'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l.storeNumberTitle, style: tt.titleSmall),
        const SizedBox(height: DonySpacing.md),
        DonyReplayMask(
          child: TextField(
            key: const Key('store-number-field'),
            controller: _controller,
            focusNode: widget.focusNode,
            textCapitalization: TextCapitalization.characters,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _submit(),
            style: tt.bodyLarge?.copyWith(
              fontWeight: FontWeight.w600,
              letterSpacing: 0.5,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
            decoration: InputDecoration(
              labelText: l.storeNumberLabel,
              hintText: l.storeNumberHint,
              filled: true,
              fillColor: cs.surface,
              border: border,
              enabledBorder: border,
              focusedBorder: border.copyWith(
                borderSide: BorderSide(color: cs.primary, width: 2),
              ),
            ),
          ),
        ),
        const SizedBox(height: DonySpacing.md),
        DonyButton(
          key: const Key('store-number-search'),
          label: l.storeNumberSearch,
          iconAsset: 'search',
          isLoading: widget.searching,
          onPressed: _submit,
        ),
        const SizedBox(height: DonySpacing.xs),
        Center(
          child: TextButton(
            key: const Key('store-search-by-name'),
            onPressed: widget.onSearchByName,
            style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
            child: Text(
              l.storeSearchByName,
              maxLines: 1,
              softWrap: false,
              style: tt.labelLarge?.copyWith(color: cs.primary),
            ),
          ),
        ),
      ],
    );
  }
}
