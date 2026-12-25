/// Decimal-safe money for the app.
///
/// The API sends money as decimal strings ("1250.00", unit costs "300.0000"). The app keeps them as
/// strings and, when it must calculate (line totals, margins), uses [Fixed]: an exact integer count of
/// 1/10000 units. Floating point (`double`) is never used for money.
class Fixed implements Comparable<Fixed> {
  const Fixed._(this.units);

  /// Value × 10 000.
  final BigInt units;

  static final _scale = BigInt.from(10000);
  static final zero = Fixed._(BigInt.zero);
  static final _pattern = RegExp(r'^(-)?(\d+)(?:\.(\d{1,4}))?$');

  factory Fixed.fromInt(int value) => Fixed._(BigInt.from(value) * _scale);

  /// Parses "12", "12.5", "-3.0001". Returns null for anything else (more than 4 decimals, letters…).
  static Fixed? tryParse(String? text) {
    if (text == null) return null;
    final m = _pattern.firstMatch(text.trim());
    if (m == null) return null;
    final whole = BigInt.parse(m.group(2)!);
    final frac = BigInt.parse((m.group(3) ?? '').padRight(4, '0'));
    final units = whole * _scale + frac;
    return Fixed._(m.group(1) != null ? -units : units);
  }

  static Fixed parse(String text) => tryParse(text) ?? (throw FormatException('Not a decimal amount', text));

  Fixed operator +(Fixed o) => Fixed._(units + o.units);
  Fixed operator -(Fixed o) => Fixed._(units - o.units);
  Fixed operator -() => Fixed._(-units);
  Fixed timesInt(int n) => Fixed._(units * BigInt.from(n));

  bool operator <(Fixed o) => units < o.units;
  bool operator >(Fixed o) => units > o.units;
  bool operator <=(Fixed o) => units <= o.units;
  bool operator >=(Fixed o) => units >= o.units;

  bool get isNegative => units < BigInt.zero;
  bool get isZero => units == BigInt.zero;

  /// Rounds half away from zero to [decimals] (0–4) places, like the server.
  Fixed round(int decimals) {
    final step = BigInt.from(10).pow(4 - decimals);
    if (step == BigInt.one) return this;
    final neg = units.isNegative;
    final abs = units.abs();
    var q = abs ~/ step;
    if ((abs % step) * BigInt.two >= step) q += BigInt.one;
    final r = q * step;
    return Fixed._(neg ? -r : r);
  }

  /// "1234.50" with exactly [decimals] places (rounded half away from zero).
  String toFixed(int decimals) {
    final r = round(decimals);
    final abs = r.units.abs();
    final whole = abs ~/ _scale;
    final frac = (abs % _scale).toString().padLeft(4, '0').substring(0, decimals);
    final sign = r.units.isNegative ? '-' : '';
    return decimals == 0 ? '$sign$whole' : '$sign$whole.$frac';
  }

  /// Margin of this price over [cost]: `(price - cost) / price` as a percentage with one decimal,
  /// e.g. "35.0". Null unless this price is above zero. Also null for a zero cost: the server stores
  /// 0 when no cost was entered, and a 100% margin would be misleading.
  String? marginPercentAgainst(Fixed cost) {
    if (units <= BigInt.zero || cost.units == BigInt.zero) return null;
    // percent × 10, rounded half away from zero
    final num = (units - cost.units) * BigInt.from(1000);
    final neg = num.isNegative;
    final a = num.abs();
    final d = units;
    var q = a ~/ d;
    if ((a % d) * BigInt.two >= d) q += BigInt.one;
    final s = q.toString().padLeft(2, '0');
    return '${neg ? '-' : ''}${s.substring(0, s.length - 1)}.${s.substring(s.length - 1)}';
  }

  @override
  int compareTo(Fixed other) => units.compareTo(other.units);

  @override
  bool operator ==(Object other) => other is Fixed && other.units == units;

  @override
  int get hashCode => units.hashCode;

  @override
  String toString() => toFixed(4);
}

/// Cleans what a user typed in an amount field: drops spaces and thousands separators.
/// Returns null when it is not a valid non-negative amount with at most [decimals] places.
String? normalizeAmountInput(String input, {int decimals = 2}) {
  final cleaned = input.replaceAll(RegExp(r'[\s,]'), '');
  if (cleaned.isEmpty) return null;
  final m = RegExp('^\\d{1,12}(\\.\\d{0,$decimals})?\$').firstMatch(cleaned);
  if (m == null) return null;
  return Fixed.parse(cleaned.endsWith('.') ? cleaned.substring(0, cleaned.length - 1) : cleaned).toFixed(decimals);
}

/// "ETB 1,234.50". [amount] is a decimal string from the API.
String formatMoney(String? amount, String currency, {int decimals = 2}) {
  final value = Fixed.tryParse(amount);
  if (value == null) return '—';
  return '$currency ${groupDigits(value.toFixed(decimals))}';
}

/// Adds thousands separators to a plain decimal string: "-1234567.50" → "-1,234,567.50".
String groupDigits(String plain) {
  final neg = plain.startsWith('-');
  final body = neg ? plain.substring(1) : plain;
  final dot = body.indexOf('.');
  final whole = dot < 0 ? body : body.substring(0, dot);
  final frac = dot < 0 ? '' : body.substring(dot);
  final buf = StringBuffer();
  for (var i = 0; i < whole.length; i++) {
    if (i > 0 && (whole.length - i) % 3 == 0) buf.write(',');
    buf.write(whole[i]);
  }
  return '${neg ? '-' : ''}$buf$frac';
}

/// Integer quantities with separators: 12500 → "12,500".
String formatQuantity(int n) => groupDigits(n.toString());
