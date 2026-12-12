import 'dart:math' as math;

/// 방치형 게임용 큰 수. `mantissa × 10^exponent` 형태로 저장한다.
///
/// mantissa 는 0 이거나 [1, 10) 범위로 정규화된다. 음수는 지원하지만
/// 게임 로직에서는 주로 0 이상만 사용한다.
class BigNumber implements Comparable<BigNumber> {
  final double mantissa;
  final int exponent;

  const BigNumber._(this.mantissa, this.exponent);

  static const BigNumber zero = BigNumber._(0, 0);
  static const BigNumber one = BigNumber._(1, 0);

  factory BigNumber(num value) => BigNumber.fromParts(value.toDouble(), 0);

  factory BigNumber.fromParts(double mantissa, int exponent) {
    if (mantissa == 0 || mantissa.isNaN) return zero;
    if (mantissa.isInfinite) {
      throw ArgumentError('BigNumber cannot hold infinity');
    }
    final shift = (math.log(mantissa.abs()) / math.ln10).floor();
    var m = mantissa / math.pow(10.0, shift);
    var e = exponent + shift;
    // 부동소수 오차 보정 (9.9999999999 → 1e+1 등)
    if (m.abs() >= 10 - 1e-9) {
      m /= 10;
      e += 1;
    } else if (m.abs() < 1) {
      m *= 10;
      e -= 1;
    }
    return BigNumber._(m, e);
  }

  /// log10 값으로부터 생성 (예: 10^123.4)
  factory BigNumber.fromLog10(double log10) {
    final e = log10.floor();
    return BigNumber.fromParts(math.pow(10.0, log10 - e).toDouble(), e);
  }

  /// `base^power` 를 오버플로 없이 계산한다.
  static BigNumber pow(num base, num power) {
    if (base <= 0) {
      if (power == 0) return one;
      return zero;
    }
    return BigNumber.fromLog10(power * math.log(base) / math.ln10);
  }

  bool get isZero => mantissa == 0;
  bool get isNegative => mantissa < 0;

  /// log10(|x|). 0 이면 -infinity.
  double get log10 => isZero
      ? double.negativeInfinity
      : exponent + math.log(mantissa.abs()) / math.ln10;

  /// double 로 변환. 범위를 넘으면 infinity.
  double toDouble() {
    if (isZero) return 0;
    if (exponent > 308) return mantissa > 0 ? double.infinity : double.negativeInfinity;
    if (exponent < -308) return 0;
    return mantissa * math.pow(10.0, exponent);
  }

  BigNumber operator +(BigNumber other) {
    if (isZero) return other;
    if (other.isZero) return this;
    final diff = exponent - other.exponent;
    if (diff > 17) return this;
    if (diff < -17) return other;
    if (diff >= 0) {
      return BigNumber.fromParts(
          mantissa + other.mantissa / math.pow(10.0, diff), exponent);
    }
    return BigNumber.fromParts(
        mantissa / math.pow(10.0, -diff) + other.mantissa, other.exponent);
  }

  BigNumber operator -() => BigNumber._(-mantissa, exponent);

  BigNumber operator -(BigNumber other) => this + (-other);

  BigNumber operator *(BigNumber other) {
    if (isZero || other.isZero) return zero;
    return BigNumber.fromParts(
        mantissa * other.mantissa, exponent + other.exponent);
  }

  BigNumber operator /(BigNumber other) {
    if (other.isZero) throw ArgumentError('Division by zero');
    if (isZero) return zero;
    return BigNumber.fromParts(
        mantissa / other.mantissa, exponent - other.exponent);
  }

  BigNumber times(num factor) => this * BigNumber(factor);
  BigNumber dividedBy(num divisor) => this / BigNumber(divisor);

  /// 0 미만이면 0 으로 고정.
  BigNumber clampMinZero() => isNegative ? zero : this;

  BigNumber floor() {
    if (exponent >= 15) return this;
    final d = toDouble();
    return BigNumber(d.floorToDouble());
  }

  static BigNumber max(BigNumber a, BigNumber b) => a >= b ? a : b;
  static BigNumber min(BigNumber a, BigNumber b) => a <= b ? a : b;

  @override
  int compareTo(BigNumber other) {
    if (isNegative != other.isNegative || isZero || other.isZero) {
      return mantissa.compareTo(other.mantissa);
    }
    if (exponent != other.exponent) {
      final c = exponent.compareTo(other.exponent);
      return isNegative ? -c : c;
    }
    return mantissa.compareTo(other.mantissa);
  }

  bool operator <(BigNumber other) => compareTo(other) < 0;
  bool operator <=(BigNumber other) => compareTo(other) <= 0;
  bool operator >(BigNumber other) => compareTo(other) > 0;
  bool operator >=(BigNumber other) => compareTo(other) >= 0;

  @override
  bool operator ==(Object other) =>
      other is BigNumber &&
      other.exponent == exponent &&
      (other.mantissa - mantissa).abs() < 1e-9;

  @override
  int get hashCode => Object.hash(exponent, (mantissa * 1e6).round());

  // ---------------------------------------------------------------- 표기

  static const List<String> _suffixes = ['', 'K', 'M', 'B', 'T'];

  /// 1000 단위 접미사 이름. 0..4 는 K/M/B/T, 그 이후는 aa, ab, ... zz.
  static String suffixFor(int group) {
    if (group < _suffixes.length) return _suffixes[group];
    final idx = group - _suffixes.length;
    final first = idx ~/ 26;
    final second = idx % 26;
    if (first >= 26) return 'e${group * 3}';
    return String.fromCharCode(97 + first) + String.fromCharCode(97 + second);
  }

  /// 사람이 읽기 좋은 표기: 999, 1.23K, 45.6M, 7.89aa ...
  String format() {
    if (isZero) return '0';
    if (isNegative) return '-${(-this).format()}';
    if (exponent < 3) {
      final v = toDouble();
      if (v < 10 && v != v.roundToDouble()) return v.toStringAsFixed(1);
      return v.floor().toString();
    }
    final group = exponent ~/ 3;
    final value = mantissa * math.pow(10.0, exponent - group * 3);
    final digits = value >= 100 ? 0 : (value >= 10 ? 1 : 2);
    // 반올림으로 1000.0 이 되는 경우 방지
    var text = value.toStringAsFixed(digits);
    if (double.parse(text) >= 1000) {
      return BigNumber.fromParts(1, (group + 1) * 3).format();
    }
    if (text.contains('.')) {
      text = text.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
    }
    return '$text${suffixFor(group)}';
  }

  @override
  String toString() => format();

  // ---------------------------------------------------------------- 저장

  String serialize() => '${mantissa}e$exponent';

  static BigNumber parse(String text) {
    final i = text.lastIndexOf('e');
    if (i <= 0) return BigNumber(double.tryParse(text) ?? 0);
    final m = double.tryParse(text.substring(0, i)) ?? 0;
    final e = int.tryParse(text.substring(i + 1)) ?? 0;
    return BigNumber.fromParts(m, e);
  }
}

extension BigNumberNum on num {
  BigNumber get big => BigNumber(this);
}
