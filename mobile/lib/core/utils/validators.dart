import '../l10n/generated/app_localizations.dart';
import 'money.dart';

/// Form validators. Rules mirror the backend (`backend/src/validators/authValidators.js`)
/// so most mistakes are caught before a request is sent.
class Validators {
  const Validators(this.l);

  final AppLocalizations l;

  static final _email = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
  static final _code = RegExp(r'^\d{6}$');
  static final _phone = RegExp(r'^\+?[0-9 ()-]{7,32}$');

  String? required(String? v) => (v == null || v.trim().isEmpty) ? l.fieldRequired : null;

  String? email(String? v) {
    final value = v?.trim() ?? '';
    if (value.isEmpty) return l.fieldRequired;
    if (value.length > 254 || !_email.hasMatch(value)) return l.invalidEmail;
    return null;
  }

  String? password(String? v) {
    if (v == null || v.isEmpty) return l.fieldRequired;
    if (v.length < 8) return l.passwordTooShort;
    return null;
  }

  String? Function(String?) confirm(String Function() original) => (v) {
    if (v == null || v.isEmpty) return l.fieldRequired;
    return v == original() ? null : l.passwordsDoNotMatch;
  };

  String? name(String? v) {
    final value = v?.trim() ?? '';
    if (value.isEmpty) return l.fieldRequired;
    return value.length < 2 ? l.invalidName : null;
  }

  String? code(String? v) {
    final value = v?.trim() ?? '';
    if (value.isEmpty) return l.fieldRequired;
    return _code.hasMatch(value) ? null : l.invalidCode;
  }

  /// Optional phone number.
  String? phone(String? v) {
    final value = v?.trim() ?? '';
    if (value.isEmpty) return null;
    return _phone.hasMatch(value) ? null : l.invalidPhone;
  }

  static final _skuCode = RegExp(r'^[\w\-./ ]+$');

  /// Money amount (2 decimals). Empty is allowed unless [isRequired].
  String? Function(String?) amount({bool isRequired = true, int decimals = 2}) => (v) {
    final value = v?.trim() ?? '';
    if (value.isEmpty) return isRequired ? l.fieldRequired : null;
    return normalizeAmountInput(value, decimals: decimals) == null ? (decimals > 2 ? l.invalidUnitCost : l.invalidAmount) : null;
  };

  /// Whole number between [min] and 1 000 000. Empty is allowed unless [isRequired].
  String? Function(String?) quantity({bool isRequired = false, int min = 0}) => (v) {
    final value = v?.trim().replaceAll(',', '') ?? '';
    if (value.isEmpty) return isRequired ? l.fieldRequired : null;
    final n = int.tryParse(value);
    return (n == null || n < min || n > 1000000) ? l.invalidQuantity : null;
  };

  /// SKU or barcode: letters, digits and - _ . / (max 64). Empty is allowed.
  String? productCode(String? v) {
    final value = v?.trim() ?? '';
    if (value.isEmpty) return null;
    return (value.length > 64 || !_skuCode.hasMatch(value)) ? l.invalidProductCode : null;
  }
}
