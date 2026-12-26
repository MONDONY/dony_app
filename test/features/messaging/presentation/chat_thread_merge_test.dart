import 'package:dony/features/messaging/data/models/message_model.dart';
import 'package:dony/features/messaging/presentation/chat_deal.dart';
import 'package:dony/features/messaging/presentation/chat_thread_merge.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

MessageModel _message(String id, DateTime at) =>
    MessageModel(id: id, senderId: 'u', type: MessageType.text, sentAt: at);

ChatDealItem _item(String id, [DateTime? at, String? after]) => ChatDealItem(
  id: id,
  at: at,
  afterMessageId: after,
  builder: (_) => const SizedBox.shrink(),
);

/// Du plus ancien au plus récent, comme on lit le fil.
List<String> _read(List<ChatThreadEntry> entries) => [
  for (final entry in entries.reversed)
    switch (entry) {
      ChatMessageEntry(:final message) => message.id,
      ChatDealEntry(:final item) => '[${item.id}]',
    },
];

void main() {
  DateTime at(int hour, [int minute = 0]) =>
      DateTime.utc(2026, 12, 24, hour, minute);

  /// Comme Firestore les sert : le plus récent d'abord.
  List<ChatThreadEntry> merge(
    List<MessageModel> oldestFirst,
    List<ChatDealItem> items,
  ) => mergeChatThread(oldestFirst.reversed.toList(), items);

  test('sans élément : les messages tels quels', () {
    final entries = merge([_message('a', at(8)), _message('b', at(9))], []);
    expect(_read(entries), ['a', 'b']);
    expect(entries.first.at, at(9));
  });

  test('les prix se glissent entre les messages, dans l ordre du temps', () {
    final entries = merge(
      [_message('a', at(9)), _message('b', at(11))],
      [_item('demande', at(8)), _item('prix', at(10)), _item('accord', at(12))],
    );
    expect(_read(entries), ['[demande]', 'a', '[prix]', 'b', '[accord]']);
  });

  test('à la même date, l élément passe avant le message', () {
    final entries = merge(
      [_message('payé', at(10))],
      [_item('accord', at(10))],
    );
    expect(_read(entries), ['[accord]', 'payé']);
  });

  test('sans date : après l élément d avant ; le premier, tout en haut', () {
    expect(
      _read(
        merge(
          [_message('a', at(9)), _message('b', at(11))],
          [_item('demande', at(8)), _item('rappel'), _item('prix', at(10))],
        ),
      ),
      ['[demande]', '[rappel]', 'a', '[prix]', 'b'],
    );
    final undated = merge([_message('a', at(9))], [_item('demande')]);
    expect(_read(undated), ['[demande]', 'a']);
    expect(undated.last.at, isNull);
  });

  test('accroché à un message : juste après lui, même date', () {
    final entries = merge(
      [
        _message('a', at(9)),
        _message('shopping-settled', at(10)),
        _message('b', at(11)),
      ],
      [_item('accord', at(8)), _item('adresse', null, 'shopping-settled')],
    );
    expect(_read(entries), [
      '[accord]',
      'a',
      'shopping-settled',
      '[adresse]',
      'b',
    ]);
    expect(entries[1].at, at(10));
  });

  test('message absent (ancien back) : l adresse suit l accord, une fois', () {
    final entries = merge(
      [_message('a', at(9)), _message('b', at(11))],
      [_item('accord', at(10)), _item('adresse', null, 'shopping-settled')],
    );
    expect(_read(entries), ['a', '[accord]', '[adresse]', 'b']);
  });

  test('horloge déréglée : les messages gardent leur ordre entre eux', () {
    final entries = merge(
      [_message('a', at(11)), _message('b', at(9))],
      [_item('prix', at(10))],
    );
    expect(_read(entries).where((id) => !id.startsWith('[')).toList(), [
      'a',
      'b',
    ]);
    expect(_read(entries), hasLength(3));
  });

  group('séparateurs de date', () {
    /// Lignes qui commencent un jour, du plus ancien au plus récent.
    List<String> days(List<ChatThreadEntry> entries, {bool local = true}) => [
      for (var i = entries.length - 1; i >= 0; i--)
        if (chatEntryStartsDay(entries, i, local: local))
          _read([entries[i]]).single,
    ];

    test('un par jour, messages et éléments confondus', () {
      final entries = merge(
        [
          _message('a', DateTime(2026, 12, 23, 10)),
          _message('b', DateTime(2026, 12, 24, 10)),
        ],
        [
          _item('demande', DateTime(2026, 12, 23, 9)),
          _item('prix', DateTime(2026, 12, 24, 9)),
        ],
      );
      expect(days(entries), ['[demande]', '[prix]']);
    });

    test('un élément sans date n en ouvre jamais un ; la suite, si', () {
      final entries = merge([_message('a', at(9))], [_item('demande')]);
      expect(days(entries), ['a']);
    });

    test('jour du téléphone, pas celui de l UTC', () {
      // Deux instants du même jour local, écrits l'un en UTC, l'autre non.
      final midnight = DateTime(2026, 12, 24, 0, 30);
      final entries = merge(
        [_message('a', midnight.toUtc())],
        [_item('demande', DateTime(2026, 12, 24, 0, 10))],
      );
      expect(days(entries), ['[demande]']);
    });

    test('hors du fil : jamais', () {
      final entries = merge([_message('a', at(9))], []);
      expect(chatEntryStartsDay(entries, -1, local: true), isFalse);
      expect(chatEntryStartsDay(entries, 5, local: true), isFalse);
    });
  });

  test('un élément ne dit que son identifiant', () {
    expect(_item('prix', at(9)).toString(), 'ChatDealItem(prix)');
  });
}
