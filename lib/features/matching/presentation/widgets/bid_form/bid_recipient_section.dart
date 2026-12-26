import 'package:dony/core/design/design_system.dart';
import 'package:dony/features/matching/bloc/create_bid_missing_fields.dart';
import 'package:dony/features/matching/presentation/widgets/bid_form/bid_form_card.dart';
import 'package:dony/features/recipients/bloc/designate_yadony_user_cubit.dart';
import 'package:dony/features/recipients/bloc/recipient_bloc.dart';
import 'package:dony/features/recipients/presentation/widgets/recipient_section.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// Destinataire d'une demande, mêmes règles que l'écran 3 du formulaire
/// « Faire une demande » : [RecipientSection] en disposition `wizard` (case
/// « Le destinataire a un compte Yadony » en carte, puis le compte choisi,
/// ou le nom et le téléphone groupés dans une carte blanche et le lien vers
/// le carnet).
///
/// Aucun état métier : les contrôleurs et notifiers viennent de l'écran,
/// qui en tire `recipientName`, `recipientPhone` ou `recipientUsername`.
/// [highlighted] et [scrollTarget] servent les cadres orange du formulaire
/// (vides ailleurs) : seul le champ [scrollTarget] défile, prend le focus et
/// fait vibrer.
class BidRecipientSection extends StatefulWidget {
  const BidRecipientSection({
    super.key,
    required this.recipient,
    required this.nameCtrl,
    required this.phoneCtrl,
    required this.yadonyAccount,
    this.highlighted = const {},
    this.attempt = 0,
    this.scrollTarget,
    this.fallbackCity,
    this.fallbackCountry,
    this.onPhoneFocusLost,
    @visibleForTesting this.createRecipientBloc,
    @visibleForTesting this.openDesignateSheet,
  });

  final RecipientSectionController recipient;
  final TextEditingController nameCtrl;
  final TextEditingController phoneCtrl;

  /// Case « Le destinataire a un compte Yadony ».
  final ValueNotifier<bool> yadonyAccount;

  /// Champs manquants à entourer d'orange.
  final Set<CreateBidField> highlighted;

  /// Compteur d'essais, transmis aux cadres orange.
  final int attempt;

  /// Premier champ signalé de l'écran, s'il est dans cette section.
  final CreateBidField? scrollTarget;

  /// Ville et pays d'arrivée du trajet : complètent le destinataire
  /// enregistré dans le carnet.
  final String? fallbackCity;
  final String? fallbackCountry;

  /// Le téléphone perd le focus : l'écran le réécrit au format international.
  final VoidCallback? onPhoneFocusLost;

  @visibleForTesting
  final RecipientBloc Function()? createRecipientBloc;

  @visibleForTesting
  final Future<DesignatedUser?> Function(BuildContext)? openDesignateSheet;

  @override
  State<BidRecipientSection> createState() => _BidRecipientSectionState();
}

class _BidRecipientSectionState extends State<BidRecipientSection> {
  // Focus des champs : bookkeeping local de saisie, aucun état métier.
  final _nameFocus = FocusNode();
  final _phoneFocus = FocusNode();

  @override
  void dispose() {
    _nameFocus.dispose();
    _phoneFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final h = widget.highlighted;
    return RecipientSection(
      controller: widget.recipient,
      nameCtrl: widget.nameCtrl,
      phoneCtrl: widget.phoneCtrl,
      fallbackCity: widget.fallbackCity,
      fallbackCountry: widget.fallbackCountry,
      allowYadonyUser: true,
      layout: RecipientSectionLayout.wizard,
      yadonyAccount: widget.yadonyAccount,
      wrapYadonyCard: (card) => MissingFieldFrame(
        active: h.contains(CreateBidField.recipientAccount),
        message: l.bidWizardMissingAccount,
        attempt: widget.attempt,
        scrollTarget: widget.scrollTarget == CreateBidField.recipientAccount,
        radius: BorderRadius.circular(DonyRadius.card),
        child: card,
      ),
      // Relais des overrides de test (null en prod).
      // ignore: invalid_use_of_visible_for_testing_member
      createBloc: widget.createRecipientBloc,
      // ignore: invalid_use_of_visible_for_testing_member
      openDesignateSheet: widget.openDesignateSheet,
      children: [_buildContactCard(context)],
    );
  }

  /// Nom et téléphone dans une seule carte blanche, un trait entre les deux
  /// lignes. Chaque ligne a son cadre orange et son message.
  Widget _buildContactCard(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final h = widget.highlighted;
    final first = widget.scrollTarget;
    final phoneInvalid = h.contains(CreateBidField.recipientPhoneInvalid);
    const rowRadius = BorderRadius.all(Radius.circular(DonyRadius.md));
    return BidFormCard(
      padding: const EdgeInsets.all(DonySpacing.xs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MissingFieldFrame(
            active: h.contains(CreateBidField.recipientName),
            message: l.bidWizardMissingName,
            attempt: widget.attempt,
            scrollTarget: first == CreateBidField.recipientName,
            focusNode: _nameFocus,
            radius: rowRadius,
            child: BidLabeledInput(
              fieldKey: const Key('recipient-step-name-field'),
              label: l.bidWizardNameLabel,
              hint: l.bidCreateRecipientNameHint,
              controller: widget.nameCtrl,
              focusNode: _nameFocus,
              keyboardType: TextInputType.name,
              textCapitalization: TextCapitalization.words,
            ),
          ),
          Divider(
            height: 1,
            thickness: 1,
            indent: DonySpacing.sm,
            endIndent: DonySpacing.sm,
            color: cs.outline,
          ),
          MissingFieldFrame(
            active: h.contains(CreateBidField.recipientPhone) || phoneInvalid,
            message: phoneInvalid
                ? l.bidCreateRecipientPhoneInvalidError
                : l.bidWizardMissingPhone,
            attempt: widget.attempt,
            scrollTarget: first == CreateBidField.recipientPhone,
            focusNode: _phoneFocus,
            radius: rowRadius,
            child: Focus(
              onFocusChange: (focused) {
                if (!focused) widget.onPhoneFocusLost?.call();
              },
              child: BidLabeledInput(
                fieldKey: const Key('recipient-step-phone-field'),
                label: l.bidWizardPhoneLabel,
                hint: l.bidCreateRecipientPhoneHint,
                controller: widget.phoneCtrl,
                focusNode: _phoneFocus,
                keyboardType: TextInputType.phone,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Ligne de 56 px d'une carte de champs : petit libellé au-dessus du champ.
class BidLabeledInput extends StatelessWidget {
  const BidLabeledInput({
    super.key,
    required this.fieldKey,
    required this.label,
    required this.hint,
    required this.controller,
    required this.focusNode,
    required this.keyboardType,
    this.textCapitalization = TextCapitalization.none,
    this.maxLines = 1,
    this.maxLength,
  });

  final Key fieldKey;
  final String label;
  final String hint;
  final TextEditingController controller;
  final FocusNode focusNode;
  final TextInputType keyboardType;
  final TextCapitalization textCapitalization;

  /// Le champ commence sur une ligne et grandit jusque-là.
  final int maxLines;

  /// Nombre de caractères au plus ; le compteur n'apparaît que près de la fin.
  final int? maxLength;

  /// Part de [maxLength] à partir de laquelle le compteur s'affiche.
  static const double _counterFrom = 0.85;

  static Widget? _counter(
    BuildContext context, {
    required int currentLength,
    required int? maxLength,
    required bool isFocused,
  }) {
    if (maxLength == null || currentLength < maxLength * _counterFrom) {
      return null;
    }
    return Text(
      '$currentLength/$maxLength',
      style: Theme.of(context).textTheme.labelSmall?.copyWith(
        color: Theme.of(context).colorScheme.onSurfaceVariant,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    // Toute la ligne est touchable : un appui sur le libellé ou dans la marge
    // donne le focus au champ.
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: focusNode.requestFocus,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            DonySpacing.md,
            6,
            DonySpacing.md,
            DonySpacing.xxs,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Le libellé est porté par le champ pour le lecteur d'écran.
              ExcludeSemantics(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: tt.labelSmall?.copyWith(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: cs.onSurfaceVariant,
                  ),
                ),
              ),
              // Nom et numéro du destinataire : masqués dans les replays,
              // comme tout `DonyTextField`.
              Semantics(
                label: label,
                textField: true,
                child: DonyReplayMask(
                  child: TextField(
                    key: fieldKey,
                    controller: controller,
                    focusNode: focusNode,
                    keyboardType: keyboardType,
                    textCapitalization: textCapitalization,
                    textInputAction: maxLines == 1
                        ? TextInputAction.next
                        : TextInputAction.newline,
                    minLines: 1,
                    maxLines: maxLines,
                    maxLength: maxLength,
                    buildCounter: maxLength == null ? null : _counter,
                    style: tt.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
                    decoration: InputDecoration(
                      isDense: true,
                      filled: false,
                      hintText: hint,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(vertical: 4),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
