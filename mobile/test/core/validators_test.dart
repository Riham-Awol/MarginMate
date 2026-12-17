import 'package:flutter_test/flutter_test.dart';
import 'package:marginmate/core/l10n/generated/app_localizations.dart';
import 'package:marginmate/core/l10n/generated/app_localizations_en.dart';
import 'package:marginmate/core/network/api_exception.dart';
import 'package:marginmate/core/utils/error_messages.dart';
import 'package:marginmate/core/utils/validators.dart';

void main() {
  final AppLocalizations l = AppLocalizationsEn();
  final v = Validators(l);

  group('Validators', () {
    test('email', () {
      expect(v.email(''), l.fieldRequired);
      expect(v.email('hana'), l.invalidEmail);
      expect(v.email('hana@shop'), l.invalidEmail);
      expect(v.email('  hana@example.com '), isNull);
    });

    test('password (min 8, same as backend)', () {
      expect(v.password(''), l.fieldRequired);
      expect(v.password('1234567'), l.passwordTooShort);
      expect(v.password('12345678'), isNull);
    });

    test('confirm password', () {
      final confirm = v.confirm(() => 'secret-pass');
      expect(confirm('other'), l.passwordsDoNotMatch);
      expect(confirm('secret-pass'), isNull);
    });

    test('name needs 2+ characters', () {
      expect(v.name(' a '), l.invalidName);
      expect(v.name('Abebe'), isNull);
    });

    test('code is exactly 6 digits', () {
      expect(v.code('12345'), l.invalidCode);
      expect(v.code('12a456'), l.invalidCode);
      expect(v.code('123456'), isNull);
    });

    test('phone is optional', () {
      expect(v.phone(''), isNull);
      expect(v.phone('+251 911 234 567'), isNull);
      expect(v.phone('call me'), l.invalidPhone);
    });
  });

  group('errorMessage', () {
    test('maps server codes to translated text', () {
      expect(errorMessage(l, const ApiException(code: 'INVALID_CREDENTIALS', message: '')), l.errorInvalidCredentials);
      expect(errorMessage(l, const ApiException(code: 'EMAIL_IN_USE', message: '')), l.errorEmailInUse);
      expect(errorMessage(l, const ApiException(code: 'RATE_LIMITED', message: '')), l.errorTooManyRequests);
      expect(errorMessage(l, const ApiException(code: ApiException.network, message: '')), l.errorNetwork);
      expect(errorMessage(l, const ApiException(code: 'SOMETHING_NEW', message: 'raw server text')), l.errorGeneric);
      expect(errorMessage(l, StateError('x')), l.errorGeneric);
    });

    test('INVALID_CODE shows attempts left when known', () {
      expect(errorMessage(l, const ApiException(code: 'INVALID_CODE', message: '', details: {'attemptsRemaining': 2})), l.errorInvalidCodeAttempts(2));
      expect(errorMessage(l, const ApiException(code: 'INVALID_CODE', message: '')), l.errorInvalidCode);
    });
  });
}
