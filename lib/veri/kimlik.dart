import 'dart:math';

final _rastgele = Random.secure();

/// Rastgele, benzersiz bir kimlik üretir (UUID sürüm 4), ör.
/// "3f2b8c1e-5d7a-4e90-a1b2-c3d4e5f60718".
///
/// Sıra numarası kullanılmaz: telefon ve web ayrı ayrı 1, 2, 3 diye saysaydı
/// yedekler birleşince kimlikler çakışırdı.
String yeniKimlik() {
  final baytlar = List.generate(16, (_) => _rastgele.nextInt(256));
  baytlar[6] = (baytlar[6] & 0x0f) | 0x40; // UUID sürümü: 4
  baytlar[8] = (baytlar[8] & 0x3f) | 0x80; // UUID türü: standart
  final metin = [
    for (final bayt in baytlar) bayt.toRadixString(16).padLeft(2, '0'),
  ].join();
  return [
    metin.substring(0, 8),
    metin.substring(8, 12),
    metin.substring(12, 16),
    metin.substring(16, 20),
    metin.substring(20),
  ].join('-');
}
