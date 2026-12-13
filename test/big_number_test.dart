import 'package:flutter_test/flutter_test.dart';
import 'package:raise_pick/core/big_number.dart';

void main() {
  group('BigNumber', () {
    test('normalizes', () {
      final n = BigNumber(12345);
      expect(n.exponent, 4);
      expect(n.mantissa, closeTo(1.2345, 1e-9));
      expect(BigNumber(0).isZero, isTrue);
    });

    test('arithmetic', () {
      expect((BigNumber(150) + BigNumber(50)).toDouble(), closeTo(200, 1e-9));
      expect((BigNumber(150) - BigNumber(50)).toDouble(), closeTo(100, 1e-9));
      expect((BigNumber(1e200) * BigNumber(1e200)).exponent, 400);
      expect((BigNumber(1e10) / BigNumber(1e4)).toDouble(), closeTo(1e6, 1e-3));
      // 차이가 매우 크면 작은 수는 무시
      expect(BigNumber(1e300) + BigNumber(1), BigNumber(1e300));
    });

    test('pow beyond double range', () {
      final n = BigNumber.pow(10, 500);
      expect(n.exponent, 500);
      expect(n.mantissa, closeTo(1, 1e-6));
      expect(BigNumber.pow(1.15, 3000).exponent, greaterThan(180));
    });

    test('comparison', () {
      expect(BigNumber(5) < BigNumber(6), isTrue);
      expect(BigNumber.pow(10, 400) > BigNumber(1e300), isTrue);
      expect(BigNumber.zero < BigNumber(1), isTrue);
      expect(BigNumber(-1) < BigNumber.zero, isTrue);
      expect(BigNumber(3) >= BigNumber(3), isTrue);
    });

    test('clamp and subtraction below zero', () {
      final r = (BigNumber(5) - BigNumber(10)).clampMinZero();
      expect(r.isZero, isTrue);
    });

    test('format', () {
      expect(BigNumber(0).format(), '0');
      expect(BigNumber(999).format(), '999');
      expect(BigNumber(1500).format(), '1.5K');
      expect(BigNumber(12340).format(), '12.3K');
      expect(BigNumber(2.5e6).format(), '2.5M');
      expect(BigNumber(1e9).format(), '1B');
      expect(BigNumber(1e12).format(), '1T');
      expect(BigNumber(1e15).format(), '1aa');
      expect(BigNumber(4.56e18).format(), '4.56ab');
      expect(BigNumber(999999).format(), '1M');
    });

    test('serialize round trip', () {
      for (final n in [
        BigNumber.zero,
        BigNumber(42),
        BigNumber(1.234e56),
        BigNumber.pow(7, 900),
      ]) {
        expect(BigNumber.parse(n.serialize()), n);
      }
    });
  });
}
