import 'package:dony/features/vitrine/data/models/my_vitrine.dart';
import 'package:dony/l10n/generated/app_localizations.dart';

String posterRejectReasonLabel(AppLocalizations l, PosterRejectReason reason) =>
    switch (reason) {
      PosterRejectReason.phoneNumber => l.vitrineReasonPhone,
      PosterRejectReason.link => l.vitrineReasonLink,
      PosterRejectReason.inappropriate => l.vitrineReasonInappropriate,
      PosterRejectReason.blurry => l.vitrineReasonBlurry,
      PosterRejectReason.other => l.vitrineReasonOther,
    };
