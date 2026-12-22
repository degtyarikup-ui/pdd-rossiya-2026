import 'package:pdd_app/data/services/premium_service.dart';
import 'package:pdd_app/l10n/l10n.dart';

extension PremiumTierLabels on PremiumTier {
  String get title => switch (this) {
    PremiumTier.weekly => appL10n.webWeek,
    PremiumTier.monthly => appL10n.mobileMonth,
    PremiumTier.threeMonths => appL10n.webQuarter,
    PremiumTier.sixMonths => appL10n.mobileHalfYear,
  };

  String get accessPeriod => switch (this) {
    PremiumTier.weekly => appL10n.checkoutDurationWeek,
    PremiumTier.monthly => appL10n.checkoutDurationMonth,
    PremiumTier.threeMonths => appL10n.checkoutDurationQuarter,
    PremiumTier.sixMonths => appL10n.checkoutDurationHalfYear,
  };

  String get renewalPeriod => switch (this) {
    PremiumTier.weekly => appL10n.paywallEveryWeek,
    PremiumTier.monthly => appL10n.paywallEveryMonth,
    PremiumTier.threeMonths => appL10n.paywallEveryQuarter,
    PremiumTier.sixMonths => appL10n.paywallEveryHalfYear,
  };
}
