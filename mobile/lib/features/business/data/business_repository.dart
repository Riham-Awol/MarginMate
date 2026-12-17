import 'package:uuid/uuid.dart';

import '../../../core/db/app_database.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../auth/data/models.dart';

/// What onboarding collects before creating the business.
class BusinessDraft {
  const BusinessDraft({required this.name, required this.businessType, required this.countryCode, required this.currency, required this.locale});

  final String name;
  final String businessType;
  final String countryCode;
  final String currency;
  final String locale;
}

/// Countries offered during onboarding and their default currency.
/// Keep in sync with backend `src/utils/currency.js`.
const onboardingCountries = <String, String>{
  'ET': 'ETB',
  'KE': 'KES',
  'UG': 'UGX',
  'TZ': 'TZS',
  'RW': 'RWF',
  'NG': 'NGN',
  'GH': 'GHS',
  'ZA': 'ZAR',
  'AE': 'AED',
  'SA': 'SAR',
  'US': 'USD',
  'GB': 'GBP',
};

const supportedCurrencies = ['ETB', 'USD', 'EUR', 'GBP', 'KES', 'UGX', 'TZS', 'RWF', 'NGN', 'GHS', 'ZAR', 'AED', 'SAR'];

const businessTypes = ['CLOTHING', 'COSMETICS', 'PERFUME', 'SHOES_BAGS', 'ELECTRONICS', 'RETAIL_SHOP', 'FOOD', 'HOME_BUSINESS', 'OTHER'];

class BusinessRepository {
  BusinessRepository(this._api, this._db, {Uuid? uuid}) : _uuid = uuid ?? const Uuid();

  final ApiClient _api;
  final AppDatabase _db;
  final Uuid _uuid;

  /// Pending business id, kept across retries so a timed-out request never creates two businesses
  /// (the server treats a repeated id as the same business).
  String? _pendingId;

  Future<BusinessSummary> create(BusinessDraft draft) async {
    final id = _pendingId ??= _uuid.v4();
    final data = await _api.post<Map<String, dynamic>>(
      '/businesses',
      body: {
        'id': id,
        'name': draft.name,
        'businessType': draft.businessType,
        'countryCode': draft.countryCode,
        'baseCurrency': draft.currency,
        'defaultLocale': draft.locale,
      },
    );
    _pendingId = null;
    await _db.upsertBusiness(data, role: 'OWNER');
    await _refreshPaymentMethodsQuietly(id);
    return BusinessSummary(id: data['id'] as String, name: data['name'] as String, baseCurrency: data['baseCurrency'] as String, role: 'OWNER');
  }

  /// Downloads the business profile and payment methods into the local cache.
  Future<void> refresh(String businessId) async {
    final data = await _api.get<Map<String, dynamic>>('/businesses/$businessId');
    await _db.upsertBusiness(data, role: data['myRole'] as String? ?? 'OWNER');
    await refreshPaymentMethods(businessId);
  }

  Future<void> refreshPaymentMethods(String businessId) async {
    final list = await _api.get<List<dynamic>>('/businesses/$businessId/payment-methods', query: {'includeInactive': 'true'});
    await _db.replacePaymentMethods(businessId, [for (final m in list) m as Map<String, dynamic>]);
  }

  Future<void> _refreshPaymentMethodsQuietly(String businessId) async {
    try {
      await refreshPaymentMethods(businessId);
    } on ApiException {
      // Shown from cache later; refreshed again on next start.
    }
  }

  Stream<List<PaymentMethod>> watchPaymentMethods(String businessId) => _db.watchPaymentMethods(businessId);
}
