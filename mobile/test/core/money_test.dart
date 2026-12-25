import 'package:flutter_test/flutter_test.dart';
import 'package:marginmate/core/utils/money.dart';

void main() {
  group('Fixed', () {
    test('parses decimal strings exactly (no floating point)', () {
      expect(Fixed.parse('0.1') + Fixed.parse('0.2'), Fixed.parse('0.3'));
      expect(Fixed.parse('300.0000').toFixed(2), '300.00');
      expect(Fixed.parse('-12.5').toFixed(4), '-12.5000');
      expect(Fixed.tryParse('1.23456'), isNull, reason: 'more than 4 decimals');
      expect(Fixed.tryParse('12a'), isNull);
      expect(Fixed.tryParse(null), isNull);
    });

    test('rounds half away from zero like the server', () {
      expect(Fixed.parse('100.5714').toFixed(2), '100.57');
      expect(Fixed.parse('0.005').toFixed(2), '0.01');
      expect(Fixed.parse('2.345').toFixed(2), '2.35');
      expect(Fixed.parse('-2.345').toFixed(2), '-2.35');
      expect(Fixed.parse('2.5').toFixed(0), '3');
    });

    test('line totals: quantity × unit cost', () {
      expect(Fixed.parse('330.3333').timesInt(3).round(2).toFixed(2), '991.00');
      expect(Fixed.parse('19.99').timesInt(7).toFixed(2), '139.93');
    });

    test('margin percentage of price over cost', () {
      expect(Fixed.parse('500').marginPercentAgainst(Fixed.parse('330')), '34.0');
      expect(Fixed.parse('300').marginPercentAgainst(Fixed.parse('100')), '66.7');
      expect(Fixed.parse('100').marginPercentAgainst(Fixed.parse('150')), '-50.0');
      expect(Fixed.parse('100').marginPercentAgainst(Fixed.parse('99.99')), '0.0');
      expect(Fixed.zero.marginPercentAgainst(Fixed.parse('10')), isNull);
      expect(Fixed.parse('900').marginPercentAgainst(Fixed.zero), isNull, reason: 'no cost entered yet, not a 100% margin');
    });

    test('comparisons', () {
      expect(Fixed.parse('10.01') > Fixed.parse('10'), isTrue);
      expect(Fixed.parse('10') <= Fixed.parse('10.0000'), isTrue);
    });
  });

  group('input and formatting', () {
    test('normalizeAmountInput accepts what people type', () {
      expect(normalizeAmountInput('1,250'), '1250.00');
      expect(normalizeAmountInput(' 249.5 '), '249.50');
      expect(normalizeAmountInput('12.'), '12.00');
      expect(normalizeAmountInput('12.345'), isNull);
      expect(normalizeAmountInput('12.3456', decimals: 4), '12.3456');
      expect(normalizeAmountInput('-5'), isNull, reason: 'negative amounts are not allowed');
      expect(normalizeAmountInput(''), isNull);
      expect(normalizeAmountInput('abc'), isNull);
    });

    test('formatMoney groups thousands and keeps 2 decimals', () {
      expect(formatMoney('1234567.5', 'ETB'), 'ETB 1,234,567.50');
      expect(formatMoney('0', 'ETB'), 'ETB 0.00');
      expect(formatMoney('-950.00', 'USD'), 'USD -950.00');
      expect(formatMoney(null, 'ETB'), '—');
      expect(formatQuantity(12500), '12,500');
      expect(formatQuantity(-3), '-3');
    });
  });
}
