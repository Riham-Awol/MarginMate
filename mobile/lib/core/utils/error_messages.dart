import '../l10n/generated/app_localizations.dart';
import '../network/api_exception.dart';

/// Turns an error into a message in the user's language. Server text is never shown
/// directly because it is English-only and may be technical.
String errorMessage(AppLocalizations l, Object error) {
  if (error is! ApiException) return l.errorGeneric;
  return switch (error.code) {
    ApiException.network || ApiException.timeout => l.errorNetwork,
    ApiException.sessionExpired || 'UNAUTHENTICATED' => l.errorSessionExpired,
    'INVALID_CREDENTIALS' => l.errorInvalidCredentials,
    'EMAIL_IN_USE' => l.errorEmailInUse,
    'INVALID_CODE' => _codeMessage(l, error),
    'RATE_LIMITED' => l.errorTooManyRequests,
    'ACCOUNT_DISABLED' => l.errorAccountDisabled,
    'VALIDATION_ERROR' => l.errorValidation,
    'PLAN_LIMIT_REACHED' || 'FEATURE_NOT_IN_PLAN' => l.errorPlanLimit,
    'INVALID_PASSWORD' => l.errorPasswordIncorrect,
    'EMAIL_NOT_VERIFIED' => l.errorEmailNotVerified,
    'VERSION_CONFLICT' => l.errorConflict,
    'ALREADY_VERIFIED' => l.errorAlreadyVerified,
    _ => l.errorGeneric,
  };
}

String _codeMessage(AppLocalizations l, ApiException e) {
  final details = e.details;
  final remaining = details is Map<String, dynamic> ? details['attemptsRemaining'] : null;
  return remaining is int ? l.errorInvalidCodeAttempts(remaining) : l.errorInvalidCode;
}
