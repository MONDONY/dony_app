import 'package:dony/core/network/api_client.dart';
import 'package:dony/features/shopping/data/models/shopping_merchant.dart';
import 'package:dony/features/shopping/domain/shopping_site_url.dart';

/// Accès HTTP à la vitrine (`GET /config/shopping-merchants`, route publique).
///
/// Corps attendu : `{"merchants":[{code, name, startUrl, categories?,
/// deliveryDays?, order}]}`, champs nuls ABSENTS. Un corps qui n'a pas cette
/// forme lève une [FormatException] ; les erreurs HTTP remontent telles quelles.
/// Le dépôt les traduit toutes en repli embarqué.
class ShoppingMerchantsDatasource {
  ShoppingMerchantsDatasource(this._client);

  final ApiClient _client;

  Future<List<ShoppingMerchant>> getMerchants() async {
    final response = await _client.dio.get('/config/shopping-merchants');
    return parseShoppingMerchants(response.data);
  }
}

/// Lit le corps de la vitrine. Ceinture et bretelles : une boutique mal
/// formée, dont l'adresse n'est pas une adresse `https` sûre ou dont le code
/// est déjà pris est IGNORÉE, jamais affichée. Le résultat est trié par
/// `order` (à égalité, l'ordre du corps est conservé).
List<ShoppingMerchant> parseShoppingMerchants(Object? body) {
  final list = body is Map ? body['merchants'] : null;
  if (list is! List) {
    throw const FormatException(
      'shopping-merchants: corps invalide',
    ); // i18n-ignore
  }
  final seen = <String>{};
  final merchants = <ShoppingMerchant>[];
  for (final raw in list) {
    final merchant = _parseMerchant(raw);
    if (merchant == null || !seen.add(merchant.code)) continue;
    merchants.add(merchant);
  }
  // `List.sort` n'est pas stable : l'index du corps départage les égalités.
  final indexed = [for (var i = 0; i < merchants.length; i++) (i, merchants[i])]
    ..sort((a, b) {
      final byOrder = a.$2.order.compareTo(b.$2.order);
      return byOrder != 0 ? byOrder : a.$1.compareTo(b.$1);
    });
  return [for (final entry in indexed) entry.$2];
}

/// Ordre d'une boutique sans `order` : après toutes celles qui en ont un.
const int _orderLast = 1 << 20;

ShoppingMerchant? _parseMerchant(Object? raw) {
  if (raw is! Map) return null;
  final code = raw['code'];
  final name = raw['name'];
  if (code is! String || name is! String) return null;
  final trimmedCode = code.trim();
  final trimmedName = name.trim();
  if (trimmedCode.isEmpty || trimmedName.isEmpty) return null;
  final startUrl = _safeStartUrl(raw['startUrl']);
  if (startUrl == null) return null;
  final categories = raw['categories'];
  final deliveryDays = raw['deliveryDays'];
  final order = raw['order'];
  return ShoppingMerchant(
    code: trimmedCode,
    name: trimmedName,
    startUrl: startUrl,
    categories: categories is List
        ? [
            for (final c in categories)
              if (c is String && c.trim().isNotEmpty) c.trim(),
          ]
        : const [],
    deliveryDays: deliveryDays is num && deliveryDays >= 1
        ? deliveryDays.toInt()
        : null,
    order: order is num ? order.toInt() : _orderLast,
  );
}

/// Adresse de départ d'une boutique : `https` écrit en toutes lettres (pas
/// de schéma ajouté), avec un hôte, sans espace, sans identifiant
/// (`user:pass@`) ni fragment, et recevable comme un lien saisi dans la
/// vitrine ([checkShoppingSiteUrl] : nom de site public, ni adresse IP ni
/// `localhost`, aucun `\` ni caractère de contrôle, 500 caractères au plus).
/// Sinon `null`.
Uri? _safeStartUrl(Object? raw) {
  if (raw is! String) return null;
  final url = raw.trim();
  if (url.isEmpty || RegExp(r'\s').hasMatch(url)) return null;
  final uri = Uri.tryParse(url);
  if (uri == null ||
      uri.scheme != 'https' ||
      uri.host.isEmpty ||
      uri.userInfo.isNotEmpty ||
      uri.hasFragment) {
    return null;
  }
  return parseShoppingSiteUrl(url);
}
