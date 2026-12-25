import 'package:dony/features/messaging/data/models/message_model.dart';
import 'package:dony/features/messaging/presentation/chat_deal.dart';
import 'package:flutter/foundation.dart';

/// Ligne du fil : un message, ou un élément de l'échange ([ChatDealItem]).
@immutable
sealed class ChatThreadEntry {
  const ChatThreadEntry();

  /// Instant de la ligne, nul pour un élément sans date avant tout le reste.
  DateTime? get at;
}

final class ChatMessageEntry extends ChatThreadEntry {
  const ChatMessageEntry(this.message);

  final MessageModel message;

  @override
  DateTime get at => message.sentAt;
}

final class ChatDealEntry extends ChatThreadEntry {
  const ChatDealEntry(this.item, this.at);

  final ChatDealItem item;

  @override
  final DateTime? at;
}

/// Réunit les [messages] (du plus récent au plus ancien, comme la liste
/// inversée du fil) et les éléments de l'échange (du plus ancien au plus
/// récent), du plus récent au plus ancien.
///
/// Les messages gardent leur ordre entre eux, les éléments le leur : une heure
/// de téléphone déréglée ne mélange pas une conversation. À date égale,
/// l'élément passe avant le message (« Prix accepté », puis « Le transport est
/// payé »). Sans date, un élément suit celui d'avant.
List<ChatThreadEntry> mergeChatThread(
  List<MessageModel> messages, [
  List<ChatDealItem> items = const [],
]) {
  if (items.isEmpty) return [for (final m in messages) ChatMessageEntry(m)];

  final ids = {for (final m in messages) m.id};
  final anchored = <String, List<ChatDealItem>>{};
  final dated = <ChatDealEntry>[];
  DateTime? last;
  for (final item in items) {
    final anchor = item.afterMessageId;
    if (anchor != null && ids.contains(anchor)) {
      (anchored[anchor] ??= []).add(item);
      continue;
    }
    last = item.at ?? last;
    dated.add(ChatDealEntry(item, last));
  }

  final oldestFirst = <ChatThreadEntry>[];
  var next = 0;
  for (final message in messages.reversed) {
    while (next < dated.length && !_isAfter(dated[next].at, message.sentAt)) {
      oldestFirst.add(dated[next++]);
    }
    oldestFirst.add(ChatMessageEntry(message));
    for (final item in anchored[message.id] ?? const <ChatDealItem>[]) {
      oldestFirst.add(ChatDealEntry(item, message.sentAt));
    }
  }
  oldestFirst.addAll(dated.skip(next));
  return oldestFirst.reversed.toList();
}

bool _isAfter(DateTime? at, DateTime other) => at != null && at.isAfter(other);

/// La ligne [index] de [entries] (du plus récent au plus ancien) commence-t-elle
/// un jour ? Le séparateur de date se pose alors au-dessus d'elle.
///
/// [local] : le jour du téléphone, celui qu'écrit le séparateur ; sinon le jour
/// des dates telles qu'elles arrivent.
bool chatEntryStartsDay(
  List<ChatThreadEntry> entries,
  int index, {
  required bool local,
}) {
  if (index < 0 || index >= entries.length) return false;
  final current = entries[index].at;
  if (current == null) return false;
  if (index == entries.length - 1) return true;
  final older = entries[index + 1].at;
  if (older == null) return true;
  final a = local ? current.toLocal() : current;
  final b = local ? older.toLocal() : older;
  return a.year != b.year || a.month != b.month || a.day != b.day;
}
