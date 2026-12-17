import '../../../core/l10n/generated/app_localizations.dart';

String businessTypeLabel(AppLocalizations l, String type) => switch (type) {
  'CLOTHING' => l.businessType_CLOTHING,
  'COSMETICS' => l.businessType_COSMETICS,
  'PERFUME' => l.businessType_PERFUME,
  'SHOES_BAGS' => l.businessType_SHOES_BAGS,
  'ELECTRONICS' => l.businessType_ELECTRONICS,
  'RETAIL_SHOP' => l.businessType_RETAIL_SHOP,
  'FOOD' => l.businessType_FOOD,
  'HOME_BUSINESS' => l.businessType_HOME_BUSINESS,
  _ => l.businessType_OTHER,
};

String countryLabel(AppLocalizations l, String code) => switch (code) {
  'ET' => l.country_ET,
  'KE' => l.country_KE,
  'UG' => l.country_UG,
  'TZ' => l.country_TZ,
  'RW' => l.country_RW,
  'NG' => l.country_NG,
  'GH' => l.country_GH,
  'ZA' => l.country_ZA,
  'AE' => l.country_AE,
  'SA' => l.country_SA,
  'US' => l.country_US,
  'GB' => l.country_GB,
  _ => code,
};

String roleLabel(AppLocalizations l, String role) => switch (role) {
  'OWNER' => l.roleOwner,
  'MANAGER' => l.roleManager,
  _ => l.roleStaff,
};
