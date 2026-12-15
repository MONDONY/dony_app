import 'package:dony/features/shopping/data/models/shopping_view.dart';
import 'package:dony/features/shopping/domain/shopping_analytics.dart'
    show shoppingVitrineAnalyticsCode;
import 'package:dony/features/shopping/domain/shopping_cart_draft.dart';
import 'package:dony/features/shopping/domain/shopping_request_items.dart';
import 'package:dony/features/shopping/domain/shopping_selection.dart';
import 'package:dony/features/shopping/presentation/shopping_site_controller.dart'
    show shoppingSiteDisplayHost;

/// Brouillon refait à partir des articles d'un colis achat en ligne refusé
/// (ou encore sans réponse), pour proposer la même commande à un autre
/// voyageur (« Trouver un autre voyageur »). Nul quand aucun article ne peut
/// repartir ([shoppingItemDetailsOf]) : ancien colis à capture seule, liens
/// illisibles.
///
/// [merchantCode] : code de la boutique du colis, à défaut celui du premier
/// article (le fil ne sert pas de code au niveau de la commande). Sans code
/// de la vitrine, la boutique est l'hôte du lien, comme un « Autre site ».
///
/// Les articles ne retournent pas dans `ShoppingSelectionStore` : ils se
/// mélangeraient à une sélection en cours. L'image servie par le back est
/// une adresse signée d'une heure : elle part dans `imageSourceUrl`, avec la
/// source [ShoppingItemSource.parcel], et `ShoppingProposalCubit` la
/// retélécharge à l'envoi (un échec laisse l'article sans image).
ShoppingCartDraft? shoppingDraftFromParcel({
  required String parcelId,
  required List<ShoppingItem> items,
  String? merchantCode,
  String? merchantName,
  required DateTime now,
}) {
  if (items.isEmpty) return null;
  final code =
      shoppingVitrineAnalyticsCode(merchantCode) ??
      shoppingVitrineAnalyticsCode(items.first.merchantCode);
  final host = shoppingSiteDisplayHost(items.first.productUrl.host);
  final key = code ?? host;
  final name = merchantName?.trim() ?? '';
  final selection = [
    for (final (i, item) in items.indexed)
      ShoppingSelectionItem(
        localId: 'refait-$parcelId-$i',
        merchantKey: key,
        merchantCode: code,
        merchantName: name.isEmpty ? host : name,
        name: item.name,
        priceAmount: item.priceAmount,
        priceCurrency: item.priceCurrency,
        productUrl: item.productUrl,
        imageSourceUrl: Uri.tryParse(item.imageUrl ?? ''),
        source: ShoppingItemSource.parcel,
        addedAt: now,
        quantity: item.quantity,
        options: item.options,
      ),
  ];
  final sendable = [
    for (final item in selection)
      if (shoppingItemDetailsOf(item) != null) item,
  ];
  if (sendable.isEmpty) return null;
  return ShoppingCartDraft(
    merchantKey: key,
    merchantCode: code,
    merchantName: code == null || name.isEmpty ? null : name,
    items: sendable,
    createdAt: now,
  );
}
