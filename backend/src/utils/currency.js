// Supported currencies and country defaults. Extend as new markets launch.
export const SUPPORTED_CURRENCIES = Object.freeze({
  ETB: { minorUnits: 2, symbol: 'Br' },
  USD: { minorUnits: 2, symbol: '$' },
  EUR: { minorUnits: 2, symbol: '€' },
  GBP: { minorUnits: 2, symbol: '£' },
  KES: { minorUnits: 2, symbol: 'KSh' },
  UGX: { minorUnits: 0, symbol: 'USh' },
  TZS: { minorUnits: 2, symbol: 'TSh' },
  RWF: { minorUnits: 0, symbol: 'FRw' },
  NGN: { minorUnits: 2, symbol: '₦' },
  GHS: { minorUnits: 2, symbol: 'GH₵' },
  ZAR: { minorUnits: 2, symbol: 'R' },
  AED: { minorUnits: 2, symbol: 'AED' },
  SAR: { minorUnits: 2, symbol: 'SAR' },
});

const COUNTRY_DEFAULTS = Object.freeze({
  ET: { currency: 'ETB', timezone: 'Africa/Addis_Ababa', locale: 'am' },
  KE: { currency: 'KES', timezone: 'Africa/Nairobi', locale: 'en' },
  UG: { currency: 'UGX', timezone: 'Africa/Kampala', locale: 'en' },
  TZ: { currency: 'TZS', timezone: 'Africa/Dar_es_Salaam', locale: 'en' },
  RW: { currency: 'RWF', timezone: 'Africa/Kigali', locale: 'en' },
  NG: { currency: 'NGN', timezone: 'Africa/Lagos', locale: 'en' },
  GH: { currency: 'GHS', timezone: 'Africa/Accra', locale: 'en' },
  ZA: { currency: 'ZAR', timezone: 'Africa/Johannesburg', locale: 'en' },
  AE: { currency: 'AED', timezone: 'Asia/Dubai', locale: 'en' },
  SA: { currency: 'SAR', timezone: 'Asia/Riyadh', locale: 'en' },
  US: { currency: 'USD', timezone: 'America/New_York', locale: 'en' },
  GB: { currency: 'GBP', timezone: 'Europe/London', locale: 'en' },
});

export const SUPPORTED_LOCALES = Object.freeze(['en', 'am']);

export const isSupportedCurrency = (code) => Object.hasOwn(SUPPORTED_CURRENCIES, code);

/** Defaults for a country; unknown countries get UTC and no currency (must be chosen). */
export const countryDefaults = (countryCode) => COUNTRY_DEFAULTS[countryCode] ?? { currency: null, timezone: 'UTC', locale: 'en' };

export function isValidTimezone(tz) {
  try {
    new Intl.DateTimeFormat('en-US', { timeZone: tz });
    return true;
  } catch {
    return false;
  }
}
