import 'package:dony/features/handover_confirmation/bloc/pending_screen.dart';
import 'package:dony/features/handover_confirmation/data/models/pending_confirmation.dart';
import 'package:flutter_test/flutter_test.dart';

final _now = DateTime.utc(2026, 11, 28, 12);
const _all = {...PendingConfirmationKind.values};

PendingConfirmation _item(
  String id,
  PendingConfirmationKind kind, {
  String announcementId = 'a1',
  DateTime? snoozedUntil,
}) => PendingConfirmation(
  declarationId: id,
  kind: kind,
  bidId: 'b-$id',
  announcementId: announcementId,
  snoozedUntil: snoozedUntil,
);

void main() {
  test('liste_vide_rend_null', () {
    expect(resolvePendingScreen(const [], supported: _all, now: _now), isNull);
  });

  test('kind_non_pris_en_charge_ignore', () {
    final items = [
      _item('d1', PendingConfirmationKind.confirmDelivery),
      _item('d2', PendingConfirmationKind.askSenderHandover),
    ];
    final screen = resolvePendingScreen(
      items,
      supported: {PendingConfirmationKind.askSenderHandover},
      now: _now,
    );
    expect(screen, SinglePendingScreen(items[1]));
    expect(resolvePendingScreen(items, supported: const {}, now: _now), isNull);
  });

  test('tete_simple_rend_single', () {
    final items = [
      _item('d1', PendingConfirmationKind.confirmDelivery),
      _item('d2', PendingConfirmationKind.confirmDelivery),
    ];
    final screen = resolvePendingScreen(items, supported: _all, now: _now);
    expect(screen, isA<SinglePendingScreen>());
    expect(screen!.kind, PendingConfirmationKind.confirmDelivery);
    expect(screen.bidIds, ['b-d1']);
    expect(screen.declarationIds, ['d1']);
  });

  test('remises_du_meme_trajet_groupees_dans_l_ordre', () {
    final items = [
      _item('d3', PendingConfirmationKind.confirmHandover),
      _item('d9', PendingConfirmationKind.confirmDelivery),
      _item('d1', PendingConfirmationKind.confirmHandover),
      _item('d2', PendingConfirmationKind.confirmHandover),
    ];
    final screen = resolvePendingScreen(items, supported: _all, now: _now);
    expect(screen, isA<HandoverGroupScreen>());
    final group = screen! as HandoverGroupScreen;
    expect(group.announcementId, 'a1');
    expect(group.items.map((i) => i.declarationId), ['d3', 'd1', 'd2']);
    expect(group.bidIds, ['b-d3', 'b-d1', 'b-d2']);
    expect(group.kind, PendingConfirmationKind.confirmHandover);
  });

  test('remise_d_un_autre_trajet_non_groupee', () {
    final items = [
      _item('d1', PendingConfirmationKind.confirmHandover),
      _item(
        'd2',
        PendingConfirmationKind.confirmHandover,
        announcementId: 'a2',
      ),
    ];
    final group =
        resolvePendingScreen(items, supported: _all, now: _now)!
            as HandoverGroupScreen;
    expect(group.items.map((i) => i.declarationId), ['d1']);
  });

  test('question_reportee_non_bloquante', () {
    final items = [
      _item(
        'd1',
        PendingConfirmationKind.askSenderHandover,
        snoozedUntil: _now.add(const Duration(hours: 1)),
      ),
    ];
    expect(resolvePendingScreen(items, supported: _all, now: _now), isNull);
  });

  test('question_reportee_laisse_passer_la_suivante', () {
    final items = [
      _item(
        'd1',
        PendingConfirmationKind.askTravelerDelivery,
        snoozedUntil: _now.add(const Duration(hours: 1)),
      ),
      _item('d2', PendingConfirmationKind.confirmDelivery),
    ];
    final screen = resolvePendingScreen(items, supported: _all, now: _now);
    expect(screen, SinglePendingScreen(items[1]));
  });

  test('question_dont_le_report_est_passe_revient', () {
    final items = [
      _item(
        'd1',
        PendingConfirmationKind.askSenderHandover,
        snoozedUntil: _now.subtract(const Duration(minutes: 1)),
      ),
    ];
    expect(
      resolvePendingScreen(items, supported: _all, now: _now),
      SinglePendingScreen(items.single),
    );
  });

  test('report_ne_masque_pas_une_confirmation', () {
    final items = [
      _item(
        'd1',
        PendingConfirmationKind.confirmDelivery,
        snoozedUntil: _now.add(const Duration(hours: 5)),
      ),
    ];
    expect(
      resolvePendingScreen(items, supported: _all, now: _now),
      SinglePendingScreen(items.single),
    );
  });
}
