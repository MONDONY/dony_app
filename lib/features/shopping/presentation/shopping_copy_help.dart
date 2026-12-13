import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/support/bloc/support_contact_cubit.dart';
import 'package:dony/features/support/presentation/widgets/support_whatsapp_card.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Aide à la copie de la carte « Livrer chez [prénom] » : une phrase (« Collez
/// chaque ligne dans le champ de même nom chez le marchand. »), un petit
/// schéma des champs, côté Yadony puis côté marchand (Nom, Adresse, Code
/// postal, Ville, Téléphone), et « Besoin d'aide ? », qui ouvre le support
/// WhatsApp de Yadony déjà présent dans l'app ([openSupportWhatsApp]).
///
/// Le numéro du support n'est jamais affiché ici. Tant qu'il n'est pas réglé
/// dans l'admin (ou si sa lecture échoue), le lien n'occupe aucune place et
/// la consigne reste.
class ShoppingCopyHelp extends StatelessWidget {
  const ShoppingCopyHelp({super.key, this.cubit});

  /// Cubit fourni par l'appelant (tests) ; sinon créé et fermé par l'aide.
  final SupportContactCubit? cubit;

  /// Écran qui porte le lien, pour la mesure du support.
  static const source = 'shopping_copy_help';

  @override
  Widget build(BuildContext context) {
    const body = _CopyHelpBody();
    final provided = cubit;
    if (provided != null) {
      return BlocProvider.value(value: provided, child: body);
    }
    // Le support est un plus : sans cubit enregistré, l'aide s'affiche sans
    // le lien plutôt que de planter.
    if (!getIt.isRegistered<SupportContactCubit>()) {
      return const _CopyHelpContent(helpLink: null);
    }
    return BlocProvider(
      create: (_) => getIt<SupportContactCubit>()..load(source: source),
      child: body,
    );
  }
}

class _CopyHelpBody extends StatelessWidget {
  const _CopyHelpBody();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SupportContactCubit, SupportContactState>(
      builder: (context, state) => _CopyHelpContent(
        helpLink: state.status == SupportContactStatus.ready
            ? () => openSupportWhatsApp(
                context,
                context.read<SupportContactCubit>(),
                source: ShoppingCopyHelp.source,
                message: context.l10n.shoppingCopyHelpWhatsappMessage,
              )
            : null,
      ),
    );
  }
}

class _CopyHelpContent extends StatelessWidget {
  const _CopyHelpContent({required this.helpLink});

  /// « Besoin d'aide ? » ; nul : pas de lien.
  final VoidCallback? helpLink;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final link = helpLink;
    return Column(
      key: const Key('shopping-copy-help'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: DonySpacing.md,
            vertical: DonySpacing.sm,
          ),
          decoration: BoxDecoration(
            color: cs.primaryContainer,
            borderRadius: BorderRadius.circular(DonyRadius.md),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 1),
                child: DonyIcon('copy', size: 16, color: cs.primary),
              ),
              const SizedBox(width: DonySpacing.sm),
              Expanded(
                child: Text(
                  l.shoppingCopyHelpLine,
                  style: tt.bodyMedium?.copyWith(
                    color: cs.onPrimaryContainer,
                    fontWeight: FontWeight.w700,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: DonySpacing.sm),
        // Schéma décoratif : la phrase au-dessus dit déjà tout.
        const ExcludeSemantics(child: _FieldsSketch()),
        if (link != null)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              key: const Key('shopping-copy-help-support'),
              onPressed: link,
              icon: DonyIcon('circle-help', size: 16, color: cs.primary),
              label: Text(
                l.shoppingCopyHelpNeedHelp,
                maxLines: 1,
                softWrap: false,
              ),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: DonySpacing.xs),
                minimumSize: const Size(kDonyMinTapTarget, kDonyMinTapTarget),
              ),
            ),
          ),
      ],
    );
  }
}

/// Petit schéma : les champs de la carte, puis les champs du même nom chez
/// le marchand, reliés par une flèche.
class _FieldsSketch extends StatelessWidget {
  const _FieldsSketch();

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final fields = [
      l.shoppingCopyFieldName,
      l.shoppingCopyFieldAddress,
      l.shoppingCopyFieldPostalCode,
      l.shoppingCopyFieldCity,
      l.shoppingPhoneLabel,
    ];
    final caption = tt.labelMedium?.copyWith(color: cs.onSurfaceVariant);
    Widget row({required bool merchant}) => Row(
      spacing: DonySpacing.xs,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final field in fields)
          Expanded(
            child: Container(
              constraints: const BoxConstraints(minHeight: 26),
              padding: const EdgeInsets.symmetric(
                horizontal: DonySpacing.xxs,
                vertical: DonySpacing.xxs,
              ),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: merchant ? cs.surface : cs.primaryContainer,
                borderRadius: BorderRadius.circular(DonyRadius.sm),
                border: merchant ? Border.all(color: cs.outline) : null,
              ),
              child: Text(
                field,
                textAlign: TextAlign.center,
                maxLines: 2,
                style: tt.labelSmall?.copyWith(
                  color: merchant ? cs.onSurfaceVariant : cs.primary,
                  fontWeight: merchant ? FontWeight.w500 : FontWeight.w700,
                ),
              ),
            ),
          ),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l.shoppingCopyHelpFromYadony, style: caption),
        const SizedBox(height: DonySpacing.xxs),
        IntrinsicHeight(child: row(merchant: false)),
        Row(
          spacing: DonySpacing.xs,
          children: [
            for (var i = 0; i < fields.length; i++)
              Expanded(
                child: Center(
                  child: DonyIcon(
                    'arrow-down',
                    size: 14,
                    color: cs.onSurfaceVariant,
                  ),
                ),
              ),
          ],
        ),
        IntrinsicHeight(child: row(merchant: true)),
        const SizedBox(height: DonySpacing.xxs),
        Text(l.shoppingCopyHelpToMerchant, style: caption),
      ],
    );
  }
}
