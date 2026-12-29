import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:net_tutucu/tema/renkler.dart';

void main() {
  // "Geri al" gibi mesaj düğmeleri açık temada koyu üstüne koyu kalmıştı.
  for (final (ad, renkler) in [('açık', acikRenkler), ('koyu', koyuRenkler)]) {
    test('$ad temada mesaj düğmesi okunur', () {
      final yazi = renkler.inversePrimary.computeLuminance();
      final zemin = renkler.inverseSurface.computeLuminance();
      final karsitlik = (max(yazi, zemin) + 0.05) / (min(yazi, zemin) + 0.05);
      expect(karsitlik, greaterThan(4.5)); // erişilebilirlik alt sınırı
    });
  }
}
