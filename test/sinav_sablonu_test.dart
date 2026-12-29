import 'package:flutter_test/flutter_test.dart';
import 'package:net_tutucu/modeller/sinav_sablonu.dart';

// Hazır sınav şablonlarının PLAN.md tablosuna uyduğunu denetler.
void main() {
  // Sınav kimliği: (toplam soru sayısı, yanlış kuralı).
  const beklenen = {
    'tyt': (120, 4),
    'ayt_sayisal': (80, 4),
    'ayt_esit_agirlik': (80, 4),
    'ayt_sozel': (80, 4),
    'ydt': (80, 4),
    'lgs': (90, 3),
    'kpss': (120, 4),
    'ales': (100, 4),
    'dgs': (100, 4),
    'yds': (80, 0),
    'yokdil': (80, 0),
  };

  test('hazır sınavların listesi eksiksiz', () {
    expect(hazirSablonlar.map((s) => s.kimlik), beklenen.keys);
  });

  for (final sablon in hazirSablonlar) {
    test('${sablon.ad}: toplam soru sayısı ve yanlış kuralı doğru', () {
      expect((sablon.soruSayisi, sablon.yanlisKurali), beklenen[sablon.kimlik]);
    });
  }

  test('sınav ve ders kimlikleri benzersiz', () {
    final kimlikler = [
      for (final sablon in hazirSablonlar) ...[
        sablon.kimlik,
        ...sablon.dersler.map((d) => d.kimlik),
      ],
    ];
    // Küme tekrarları atar; tekrar varsa uzunluklar farklı çıkar.
    expect(kimlikler.toSet().length, kimlikler.length);
  });

  test('tek dersli bölümün adı dersiyle aynı', () {
    for (final sablon in hazirSablonlar) {
      for (final bolum in sablon.bolumler) {
        expect(bolum.ad, isNotEmpty);
        if (bolum.dersler.length == 1) {
          expect(bolum.ad, bolum.dersler.single.ad);
        }
      }
    }
  });

  test('TYT bölümleri: Türkçe, Sosyal, Matematik, Fen', () {
    final tyt = hazirSablonlar.firstWhere((s) => s.kimlik == 'tyt');
    expect(tyt.bolumler.map((b) => b.ad), [
      'Türkçe',
      'Sosyal',
      'Matematik',
      'Fen',
    ]);
  });

  test('ad karşılaştırması Türkçe harfleri ve boşlukları tanır', () {
    expect(adAnahtari('  FİZİK  I '), 'fizik ı');
    expect(adAnahtari('Işık'), adAnahtari('IŞIK'));
    expect(adAnahtari('İnkılap'), adAnahtari('İNKILAP'));
    expect(adAnahtari('Sınav'), isNot(adAnahtari('Sinav')));
  });

  test('dersler bölümlere toplanır', () {
    const fizik = Ders('1', 'Fizik', 5);
    const tarih = Ders('2', 'Tarih', 5);
    const kimya = Ders('3', 'Kimya', 5);
    final bolumler = bolumlereTopla([
      (ders: fizik, bolum: ' Fen '),
      (ders: tarih, bolum: '  '),
      (ders: kimya, bolum: 'FEN'),
    ]);
    expect(
      [for (final bolum in bolumler) (bolum.ad, bolum.dersler.length)],
      [('Fen', 2), ('Tarih', 1)],
    );
    expect(bolumler.first.dersler, [fizik, kimya]);
  });
}
