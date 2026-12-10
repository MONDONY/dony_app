/// Longueur maximale de `contentCategory` acceptée par le back
/// (`@Size(max = 500)` de `BidRequest`, `BidCheckoutRequest` et
/// `BidNegotiationStartRequest`).
const kBidContentCategoryMaxLength = 500;

/// Longueur maximale du texte libre de « Autre » (écran 2 du parcours) : le
/// champ affiche son compteur.
const kBidOtherContentMaxLength = 150;

/// Contenu déclaré envoyé au back : [parts] joints par « , », sans jamais
/// dépasser [max] caractères. Les parties sont gardées dans l'ordre tant
/// qu'elles tiennent entières ; la première qui ne tient pas est coupée à la
/// limite, les suivantes sont laissées de côté. Le back refuserait sinon la
/// demande en 422 au moment de payer.
String joinBidContentCategories(
  Iterable<String> parts, {
  int max = kBidContentCategoryMaxLength,
}) {
  final buffer = StringBuffer();
  for (final part in parts) {
    final sep = buffer.isEmpty ? '' : ', ';
    final room = max - buffer.length - sep.length;
    if (room <= 0) break;
    if (part.length <= room) {
      buffer.write('$sep$part');
      continue;
    }
    buffer.write('$sep${part.substring(0, room).trimRight()}');
    break;
  }
  return buffer.toString();
}
