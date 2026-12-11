import 'package:dony/features/ratings/data/models/rating_request.dart';
import 'package:dony/l10n/l10n.dart';

/// Une case de l'avis : son code (celui du back, `RatingTag.java`), son sens
/// (positive ou négative) et son libellé traduit.
class RatingTagOption {
  const RatingTagOption({
    required this.code,
    required this.negative,
    required this.label,
  });

  final String code;
  final bool negative;
  final String Function(AppLocalizations) label;
}

final _travelerPositive = List<RatingTagOption>.unmodifiable([
  RatingTagOption(
    code: 'ON_TIME',
    negative: false,
    label: (l) => l.ratingTagTravelerOnTime,
  ),
  RatingTagOption(
    code: 'PARCEL_AS_DESCRIBED',
    negative: false,
    label: (l) => l.ratingTagTravelerParcelAsDescribed,
  ),
  RatingTagOption(
    code: 'WELL_PACKED',
    negative: false,
    label: (l) => l.ratingTagTravelerWellPacked,
  ),
  RatingTagOption(
    code: 'REACHABLE',
    negative: false,
    label: (l) => l.ratingTagTravelerReachable,
  ),
  RatingTagOption(
    code: 'PLEASANT',
    negative: false,
    label: (l) => l.ratingTagTravelerPleasant,
  ),
]);

final _travelerNegative = List<RatingTagOption>.unmodifiable([
  RatingTagOption(
    code: 'NO_SHOW',
    negative: true,
    label: (l) => l.ratingTagTravelerNoShow,
  ),
  RatingTagOption(
    code: 'PARCEL_NOT_AS_DESCRIBED',
    negative: true,
    label: (l) => l.ratingTagTravelerParcelNotAsDescribed,
  ),
  RatingTagOption(
    code: 'BADLY_PACKED',
    negative: true,
    label: (l) => l.ratingTagTravelerBadlyPacked,
  ),
  RatingTagOption(
    code: 'UNREACHABLE',
    negative: true,
    label: (l) => l.ratingTagTravelerUnreachable,
  ),
  RatingTagOption(
    code: 'VERY_LATE',
    negative: true,
    label: (l) => l.ratingTagTravelerVeryLate,
  ),
  RatingTagOption(
    code: 'BEHAVIOUR',
    negative: true,
    label: (l) => l.ratingTagTravelerBehaviour,
  ),
]);

final _senderPositive = List<RatingTagOption>.unmodifiable([
  RatingTagOption(
    code: 'ON_TIME',
    negative: false,
    label: (l) => l.ratingTagSenderOnTime,
  ),
  RatingTagOption(
    code: 'GOOD_CONDITION',
    negative: false,
    label: (l) => l.ratingTagSenderGoodCondition,
  ),
  RatingTagOption(
    code: 'REACHABLE',
    negative: false,
    label: (l) => l.ratingTagSenderReachable,
  ),
  RatingTagOption(
    code: 'KEPT_INFORMED',
    negative: false,
    label: (l) => l.ratingTagSenderKeptInformed,
  ),
  RatingTagOption(
    code: 'PLEASANT',
    negative: false,
    label: (l) => l.ratingTagSenderPleasant,
  ),
]);

final _senderNegative = List<RatingTagOption>.unmodifiable([
  RatingTagOption(
    code: 'PARCEL_DAMAGED',
    negative: true,
    label: (l) => l.ratingTagSenderParcelDamaged,
  ),
  RatingTagOption(
    code: 'NOT_DELIVERED',
    negative: true,
    label: (l) => l.ratingTagSenderNotDelivered,
  ),
  RatingTagOption(
    code: 'VERY_LATE',
    negative: true,
    label: (l) => l.ratingTagSenderVeryLate,
  ),
  RatingTagOption(
    code: 'UNREACHABLE',
    negative: true,
    label: (l) => l.ratingTagSenderUnreachable,
  ),
  RatingTagOption(
    code: 'NO_NEWS',
    negative: true,
    label: (l) => l.ratingTagSenderNoNews,
  ),
  RatingTagOption(
    code: 'BEHAVIOUR',
    negative: true,
    label: (l) => l.ratingTagSenderBehaviour,
  ),
]);

/// Les cases proposées à [role] : positives ou négatives selon [negative].
///
/// Le voyageur ([RaterRole.traveler]) note l'expéditeur, l'expéditeur
/// ([RaterRole.sender]) note le voyageur. Les codes doivent rester identiques
/// à ceux du back : il refuse (422 `rating-tags-invalid`) un code inconnu pour
/// le rôle.
List<RatingTagOption> ratingTagOptions(
  RaterRole role, {
  required bool negative,
}) {
  return switch (role) {
    RaterRole.traveler => negative ? _travelerNegative : _travelerPositive,
    RaterRole.sender => negative ? _senderNegative : _senderPositive,
  };
}
