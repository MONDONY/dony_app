import 'package:cached_network_image/cached_network_image.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/utils/format_weight.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/core/widgets/highlighted_text.dart';
import 'package:dony/features/content_categories/data/content_category_model.dart';
import 'package:dony/features/content_categories/presentation/content_category_labels.dart';
import 'package:dony/features/external_parcels/data/models/external_parcel.dart';
import 'package:dony/features/external_parcels/presentation/widgets/external_badge.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// Nature du colis hors Yadony pour l'écran : [raw] est un code du catalogue
/// (`VETEMENTS`), un libellé du catalogue, ou un texte libre ; jamais le code
/// brut quand le catalogue le connaît. Vide : « Colis ».
String externalParcelCategoryName(AppLocalizations l, String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return l.tripOwnerParcelsDefaultContent;
  for (final c in fallbackCatalog) {
    if (c.code == trimmed) return contentCategoryDisplayName(l, c.label);
  }
  return contentCategoriesDisplayName(l, trimmed);
}

/// Libellé de l'étape d'un colis hors Yadony, `null` pour un statut inconnu de
/// cette version de l'app (aucune étape affichée).
String? externalParcelStepLabel(AppLocalizations l, ExternalParcelStatus s) =>
    switch (s) {
      ExternalParcelStatus.atDepartureStore => l.externalParcelStepAtDeparture,
      ExternalParcelStatus.withTraveler => l.externalParcelStepWithTraveler,
      ExternalParcelStatus.arrived => l.externalParcelStepArrived,
      ExternalParcelStatus.delivered => l.externalParcelStepDelivered,
      ExternalParcelStatus.returned => l.externalParcelStepReturned,
      ExternalParcelStatus.cancelled => l.externalParcelStepCancelled,
      ExternalParcelStatus.unknown => null,
    };

/// Couleur de l'étape (point et texte de la puce).
Color externalParcelStepColor(ColorScheme cs, ExternalParcelStatus s) =>
    switch (s) {
      ExternalParcelStatus.atDepartureStore => cs.primary,
      ExternalParcelStatus.withTraveler => cs.warning,
      ExternalParcelStatus.arrived => cs.info,
      ExternalParcelStatus.delivered => cs.success,
      ExternalParcelStatus.returned => cs.onSurfaceVariant,
      ExternalParcelStatus.cancelled => cs.error,
      ExternalParcelStatus.unknown => cs.onSurfaceVariant,
    };

/// Carte d'un colis hors Yadony du trajet : photo, nature et poids,
/// destinataire, numéro, pastille « HORS YADONY » et étape. Aucun prix : ce
/// colis ne passe pas par le paiement Yadony.
///
/// Un colis arrivé porte « J'ai livré » ([onDelivered]) et « Prévenir »
/// ([onNotify]) côte à côte ; un bouton dont le geste est nul n'est pas
/// montré. [busy] : un geste est en cours sur ce colis, les boutons sont
/// éteints et celui de livraison tourne. [query] : terme de recherche
/// surligné dans le nom du destinataire et le numéro.
class ExternalParcelCard extends StatelessWidget {
  const ExternalParcelCard({
    super.key,
    required this.parcel,
    required this.busy,
    this.query = '',
    this.onDelivered,
    this.onNotify,
    this.onTap,
    this.showBadge = true,
    this.inset = false,
  });

  final ExternalParcel parcel;
  final bool busy;
  final String query;
  final VoidCallback? onDelivered;
  final VoidCallback? onNotify;
  final VoidCallback? onTap;

  /// Pastille « Hors Yadony ». À éteindre seulement sous un en-tête qui le
  /// dit déjà (« Mon trajet » du voyageur d'équipe) ; utile partout où ces
  /// cartes se mêlent aux colis Yadony (nouveau style, lot 2c).
  final bool showBadge;

  /// Carte posée sur du blanc (feuille « Colis » du trajet) : fond gris clair
  /// sans ombre ([donyInsetCardColor]). Sinon, posée sur la page : surface et
  /// ombre légère.
  final bool inset;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final l = context.l10n;
    final title = l.externalParcelTitle(
      externalParcelCategoryName(l, parcel.contentCategory),
      formatWeightValue(l.localeName, parcel.weightKg),
    );
    final step = externalParcelStepLabel(l, parcel.status);
    final showActions =
        parcel.status == ExternalParcelStatus.arrived &&
        (onDelivered != null || onNotify != null);

    final radius = BorderRadius.circular(DonyRadius.card);
    final card = Material(
      color: inset ? donyInsetCardColor(context) : cs.surface,
      borderRadius: radius,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: Container(
          padding: const EdgeInsets.all(DonySpacing.base),
          decoration: BoxDecoration(
            borderRadius: radius,
            border: donyCardBorder(context),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Photo(url: parcel.photoUrl),
                  const SizedBox(width: DonySpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: tt.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: cs.onSurface,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        HighlightedText(
                          text: parcel.recipientName,
                          query: query,
                          style: tt.bodyMedium?.copyWith(color: cs.onSurface),
                        ),
                        const SizedBox(height: 2),
                        HighlightedText(
                          text: l.externalParcelNumber(parcel.trackingNumber),
                          query: query,
                          style: tt.labelSmall?.copyWith(
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: DonySpacing.sm),
              Wrap(
                spacing: DonySpacing.sm,
                runSpacing: DonySpacing.xs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (showBadge) const ExternalBadge(),
                  if (step != null)
                    ExternalParcelStepChip(
                      label: step,
                      color: externalParcelStepColor(cs, parcel.status),
                    ),
                ],
              ),
              if (showActions) ...[
                const SizedBox(height: DonySpacing.md),
                Row(
                  children: [
                    if (onDelivered != null)
                      Expanded(
                        child: DonyButton(
                          key: Key('external-parcel-deliver-${parcel.id}'),
                          label: l.externalParcelDelivered,
                          variant: DonyButtonVariant.success,
                          isLoading: busy,
                          onPressed: busy ? null : onDelivered,
                        ),
                      ),
                    if (onDelivered != null && onNotify != null)
                      const SizedBox(width: DonySpacing.md),
                    if (onNotify != null)
                      Expanded(
                        child: DonyButton(
                          key: Key('external-parcel-notify-${parcel.id}'),
                          label: l.externalParcelNotify,
                          variant: DonyButtonVariant.secondary,
                          onPressed: busy ? null : onNotify,
                        ),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
    if (inset) return card;
    return DecoratedBox(
      decoration: BoxDecoration(borderRadius: radius, boxShadow: DonyShadow.sm),
      child: card,
    );
  }
}

class _Photo extends StatelessWidget {
  const _Photo({required this.url});

  final String? url;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final placeholder = ColoredBox(
      color: cs.surfaceContainerHighest,
      child: Center(child: DonyIcon('inbox', size: 20, color: cs.outline)),
    );
    final photo = url;
    return ClipRRect(
      borderRadius: BorderRadius.circular(DonyRadius.md),
      child: SizedBox(
        width: 56,
        height: 56,
        child: photo == null
            ? placeholder
            : CachedNetworkImage(
                imageUrl: photo,
                cacheKey: DonyImage.stableCacheKey(photo),
                fit: BoxFit.cover,
                placeholder: (_, _) =>
                    ColoredBox(color: cs.surfaceContainerHighest),
                errorWidget: (_, _, _) => placeholder,
              ),
      ),
    );
  }
}

/// Puce de l'étape d'un colis hors Yadony (texte et point colorés selon
/// [externalParcelStepColor]), partagée par la carte et la feuille de détail.
class ExternalParcelStepChip extends StatelessWidget {
  const ExternalParcelStepChip({
    super.key,
    required this.label,
    required this.color,
  });

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: DonySpacing.sm,
        vertical: DonySpacing.xxs,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(DonyRadius.full),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}
