import 'package:dony/features/ratings/bloc/rating_queue_event.dart';
import 'package:flutter_test/flutter_test.dart';

/// Deux évènements de même contenu sont égaux (comparaison des `verify`).
void main() {
  test('égalité par contenu', () {
    RatingQueueEvent load(String source) =>
        RatingQueueLoadRequested(focusBidId: 'b1', source: source);
    expect(load('push'), load('push'));
    expect(load('push'), isNot(load('shell')));
    // ignore: prefer_const_constructors
    expect(RatingQueueStarsChanged(4), const RatingQueueStarsChanged(4));
    expect(
      const RatingQueueStarsChanged(4),
      isNot(const RatingQueueStarsChanged(5)),
    );
    expect(
      const RatingQueueTagToggled('a'),
      isNot(const RatingQueueTagToggled('b')),
    );
    expect(
      const RatingQueueSubmitRequested(comment: 'ok'),
      isNot(const RatingQueueSubmitRequested()),
    );
    expect(const RatingQueueSnoozed().props, isEmpty);
  });
}
