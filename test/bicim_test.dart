import 'package:flutter_test/flutter_test.dart';
import 'package:net_tutucu/bilesenler/bicim.dart';

void main() {
  test('net en fazla iki basamak ve virgülle yazılır', () {
    for (final (net, metin) in [
      (50 / 3, '16,67'),
      (16.5, '16,5'),
      (16.25, '16,25'),
      (17.0, '17'),
      (100.0, '100'),
      (0.0, '0'),
      (-0.25, '-0,25'),
      (-10.0, '-10'),
      (-0.001, '0'),
    ]) {
      expect(netYaz(net), metin);
    }
  });
}
