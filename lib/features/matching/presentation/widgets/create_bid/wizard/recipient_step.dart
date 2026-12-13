import 'package:dony/core/currency/supported_currency.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/customs_notice_card.dart';
import 'package:dony/core/widgets/parcel_value_field.dart';
import 'package:dony/features/matching/bloc/create_bid_missing_fields.dart';
import 'package:dony/features/recipients/bloc/designate_yadony_user_cubit.dart';
import 'package:dony/features/recipients/bloc/recipient_bloc.dart';
import 'package:dony/features/recipients/presentation/widgets/recipient_section.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// Écran 3 du parcours « Faire une demande » : le destinataire, la valeur
/// estimée du colis et l'encart douane.
///
/// Destinataire : [RecipientSection] en disposition `wizard` (case « Le
/// destinataire a un compte Yadony » en carte, puis le compte choisi, ou le
/// nom et le téléphone groupés dans une carte et le lien vers le carnet).
/// Valeur : [ParcelValueField] compact, sur une ligne. Douane :
/// [CustomsNoticeCard], qui passe à la version « grande valeur » au-delà de
/// 500 € ([highValue], calculé par l'écran).
///
/// L'écran ne possède aucun état métier : contrôleurs et notifiers viennent de
/// `CreateBidScreen`, qui en tire le destinataire, `parcelValue` et
/// `customsRiskAcknowledged`, et passe la liste [highlighted] des champs à
/// entourer d'orange. Seul le premier champ signalé (dans l'ordre
/// d'affichage) défile, prend le focus et fait vibrer.
class RecipientStep extends StatefulWidget {
  const RecipientStep({
    super.key,
    required this.recipient,
    required this.nameCtrl,
    required this.phoneCtrl,
    required this.valueCtrl,
    required this.currency,
    required this.highValue,
    required this.customsAccepted,
    required this.yadonyAccount,
    required this.highlighted,
    required this.attempt,
    this.fallbackCity,
    this.fallbackCountry,
    this.onPhoneFocusLost,
    this.onValueFocusLost,
    this.showValue = true,
    @visibleForTesting this.createRecipientBloc,
    @visibleForTesting this.openDesignateSheet,
  });

  final RecipientSectionController recipient;
  final TextEditingController nameCtrl;
  final TextEditingController phoneCtrl;

  /// Valeur estimée, dans la devise du trajet ([currency]).
  final TextEditingController valueCtrl;
  final SupportedCurrency currency;

  /// Valeur au-delà de 500 € (équivalent) : encart « grande valeur ».
  /// Franchir le seuil dans un sens ou l'autre décoche [customsAccepted].
  final bool highValue;

  /// Case de l'encart douane.
  final ValueNotifier<bool> customsAccepted;

  /// Case « Le destinataire a un compte Yadony ».
  final ValueNotifier<bool> yadonyAccount;

  /// Champs manquants à entourer d'orange (vide avant le premier « Suivant »).
  final Set<CreateBidField> highlighted;

  /// Compteur d'essais de « Suivant », transmis aux cadres orange.
  final int attempt;

  /// Ville et pays d'arrivée du trajet : complètent le destinataire enregistré
  /// dans le carnet.
  final String? fallbackCity;
  final String? fallbackCountry;

  /// Le téléphone perd le focus : l'écran le réécrit au format international.
  final VoidCallback? onPhoneFocusLost;

  /// La valeur perd le focus.
  final VoidCallback? onValueFocusLost;

  /// Champ de la valeur affiché. Faux pour un achat en ligne : la valeur de
  /// la commande se saisit à l'écran 2, l'encart douane reste ici.
  final bool showValue;

  @visibleForTesting
  final RecipientBloc Function()? createRecipientBloc;

  @visibleForTesting
  final Future<DesignatedUser?> Function(BuildContext)? openDesignateSheet;

  @override
  State<RecipientStep> createState() => _RecipientStepState();
}

class _RecipientStepState extends State<RecipientStep> {
  // Focus des champs : bookkeeping local de saisie, aucun état métier.
  final _nameFocus = FocusNode();
  final _phoneFocus = FocusNode();
  final _valueFocus = FocusNode();

  @override
  void didUpdateWidget(RecipientStep oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Une signature donnée pour un texte ne vaut pas pour l'autre. L'écran
    // décoche déjà en écoutant la valeur : ici, rien ne change dans ce cas.
    // Après l'image et non pendant le build : un écouteur hors de ce
    // sous-arbre (barre du bas) se marquerait à reconstruire en plein build.
    if (widget.highValue == oldWidget.highValue) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.customsAccepted.value) {
        widget.customsAccepted.value = false;
      }
    });
  }

  @override
  void dispose() {
    _nameFocus.dispose();
    _phoneFocus.dispose();
    _valueFocus.dispose();
    super.dispose();
  }

  /// Nom et téléphone affichés : ni compte coché, ni compte choisi.
  bool get _manualFieldsShown =>
      !widget.yadonyAccount.value && widget.recipient.username == null;

  /// Premier champ signalé dans l'ordre d'affichage : lui seul défile, prend
  /// le focus et fait vibrer. Téléphone vide et téléphone invalide partagent
  /// le même cadre.
  CreateBidField? _firstMissing() {
    final h = widget.highlighted;
    if (h.contains(CreateBidField.recipientAccount)) {
      return CreateBidField.recipientAccount;
    }
    if (_manualFieldsShown) {
      if (h.contains(CreateBidField.recipientName)) {
        return CreateBidField.recipientName;
      }
      if (h.contains(CreateBidField.recipientPhone) ||
          h.contains(CreateBidField.recipientPhoneInvalid)) {
        return CreateBidField.recipientPhone;
      }
    }
    if (widget.showValue && h.contains(CreateBidField.parcelValue)) {
      return CreateBidField.parcelValue;
    }
    if (h.contains(CreateBidField.customs)) return CreateBidField.customs;
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final h = widget.highlighted;

    return ListenableBuilder(
      // Le premier champ signalé dépend des champs affichés.
      listenable: Listenable.merge([
        widget.yadonyAccount,
        widget.recipient.designatedUsername,
      ]),
      builder: (context, _) {
        final first = _firstMissing();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l.bidWizardRecipientTitle,
              style: TextStyle(
                fontFamily: DonyTypography.fontDisplay,
                fontSize: 28,
                fontWeight: FontWeight.w800,
                height: 1.15,
                color: cs.onSurface,
              ),
            ),
            const SizedBox(height: DonySpacing.base),
            RecipientSection(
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
                scrollTarget: first == CreateBidField.recipientAccount,
                radius: BorderRadius.circular(DonyRadius.card),
                child: card,
              ),
              // Relais des overrides de test de cet écran (null en prod).
              // ignore: invalid_use_of_visible_for_testing_member
              createBloc: widget.createRecipientBloc,
              // ignore: invalid_use_of_visible_for_testing_member
              openDesignateSheet: widget.openDesignateSheet,
              children: [_buildContactCard(context, first)],
            ),
            if (widget.showValue) ...[
              const SizedBox(height: DonySpacing.md),
              MissingFieldFrame(
                active: h.contains(CreateBidField.parcelValue),
                message: l.bidWizardMissingValue,
                attempt: widget.attempt,
                scrollTarget: first == CreateBidField.parcelValue,
                focusNode: _valueFocus,
                radius: BorderRadius.circular(DonyRadius.card),
                child: _WhiteCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: DonySpacing.base,
                  ),
                  child: ParcelValueField(
                    compact: true,
                    fieldKey: const Key('recipient-step-value-field'),
                    focusNode: _valueFocus,
                    controller: widget.valueCtrl,
                    currency: widget.currency,
                    highValue: widget.highValue,
                    // Le cadre orange dit déjà ce qui manque.
                    showRequiredError: false,
                    onFocusLost: widget.onValueFocusLost ?? () {},
                  ),
                ),
              ),
            ],
            const SizedBox(height: DonySpacing.md),
            MissingFieldFrame(
              active: h.contains(CreateBidField.customs),
              message: l.customsAcceptRequiredError,
              attempt: widget.attempt,
              scrollTarget: first == CreateBidField.customs,
              radius: BorderRadius.circular(DonyRadius.card),
              child: ValueListenableBuilder<bool>(
                valueListenable: widget.customsAccepted,
                builder: (context, accepted, _) => CustomsNoticeCard(
                  highValue: widget.highValue,
                  currency: widget.currency,
                  accepted: accepted,
                  onChanged: (v) => widget.customsAccepted.value = v,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  /// Nom et téléphone dans une seule carte blanche, un trait entre les deux
  /// lignes. Chaque ligne a son cadre orange et son message.
  Widget _buildContactCard(BuildContext context, CreateBidField? first) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final h = widget.highlighted;
    final phoneInvalid = h.contains(CreateBidField.recipientPhoneInvalid);
    const rowRadius = BorderRadius.all(Radius.circular(DonyRadius.md));
    return _WhiteCard(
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
            child: _LabeledInput(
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
              child: _LabeledInput(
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

/// Carte blanche, bords arrondis à 16, fin contour gris.
class _WhiteCard extends StatelessWidget {
  const _WhiteCard({required this.child, required this.padding});

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(DonyRadius.card),
        border: donyCardBorder(context),
        boxShadow: DonyShadow.sm,
      ),
      child: child,
    );
  }
}

/// Ligne de 56 px de la carte de contact : petit libellé au-dessus du champ.
class _LabeledInput extends StatelessWidget {
  const _LabeledInput({
    required this.fieldKey,
    required this.label,
    required this.hint,
    required this.controller,
    required this.focusNode,
    required this.keyboardType,
    this.textCapitalization = TextCapitalization.none,
  });

  final Key fieldKey;
  final String label;
  final String hint;
  final TextEditingController controller;
  final FocusNode focusNode;
  final TextInputType keyboardType;
  final TextCapitalization textCapitalization;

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
                    textInputAction: TextInputAction.next,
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
