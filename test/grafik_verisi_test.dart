import 'package:flutter_test/flutter_test.dart';
import 'package:net_tutucu/bilesenler/bicim.dart';
import 'package:net_tutucu/modeller/deneme.dart';
import 'package:net_tutucu/modeller/grafik_verisi.dart';
import 'package:net_tutucu/modeller/sinav_sablonu.dart';

import 'yardimci.dart';

void main() {
  List<GrafikCizgisi> cizgiler(String sinav, GrafikTuru tur) =>
      grafikCizgileri(sablon(sinav), tur);
  GrafikCizgisi cizgi(String sinav, GrafikTuru tur, String ad) =>
      cizgiler(sinav, tur).firstWhere((cizgi) => cizgi.ad == ad);

  const toplam = GrafikCizgisi.toplam();
  const net = GrafikOlcusu.net;
  const yuzde = GrafikOlcusu.yuzde;

  group('türler', () {
    test('aynı çizgiyi iki kez sunan seçenek çıkmaz', () {
      const hepsi = GrafikTuru.values;
      const bolumsuz = [GrafikTuru.toplam, GrafikTuru.ders];
      const tek = [GrafikTuru.toplam];
      for (final (sinav, beklenen) in [
        ('tyt', hepsi),
        ('ayt_sayisal', hepsi),
        ('lgs', hepsi),
        ('ales', bolumsuz), // iki bölümün ikisi de tek dersli
        ('ydt', tek),
        ('yds', tek),
      ]) {
        expect(grafikTurleri(sablon(sinav)), beklenen, reason: sinav);
      }
    });
  });

  group('değer', () {
    final deneme = ornekDeneme(
      'A',
      sayilar: {
        'tyt_turkce': (30, 8), // 28
        'tyt_fizik': (4, 2), // 3,5
        'tyt_kimya': (0, 4), // -1
      },
    );

    test('toplam, bölüm ve ders neti', () {
      expect(toplam.deger(deneme, net), 30.5);
      expect(cizgi('tyt', GrafikTuru.bolum, 'Fen').deger(deneme, net), 2.5);
      expect(cizgi('tyt', GrafikTuru.ders, 'Fizik').deger(deneme, net), 3.5);
      expect(cizgi('tyt', GrafikTuru.ders, 'Kimya').deger(deneme, net), -1);
    });

    test('yüzde soru sayısına göre', () {
      expect(toplam.deger(deneme, yuzde), closeTo(30.5 / 120 * 100, 1e-9));
      expect(cizgi('tyt', GrafikTuru.bolum, 'Fen').deger(deneme, yuzde), 12.5);
      expect(cizgi('tyt', GrafikTuru.ders, 'Fizik').deger(deneme, yuzde), 50);
    });

    test('yüzde ve kural denemenin kendi şablonundan gelir', () {
      final eski = ornekDeneme(
        'Eski',
        kopya: eskiTyt, // Türkçe 50 soru, 3 yanlış 1 doğru
        sayilar: {'tyt_turkce': (26, 3)},
      );
      final turkce = cizgi('tyt', GrafikTuru.ders, 'Türkçe');
      expect(turkce.deger(eski, net), 25);
      expect(turkce.deger(eski, yuzde), 50);
      expect(toplam.deger(eski, yuzde), 50);
    });

    test('ders ada değil kimliğe göre bulunur', () {
      const adiDegismis = SinavSablonu(
        kimlik: 'tyt',
        ad: 'TYT',
        yanlisKurali: 4,
        bolumler: [
          Bolum('Dil', [Ders('tyt_turkce', 'Türk Dili', 40)]),
          Bolum('Başka', [Ders('baska', 'Türkçe', 40)]),
        ],
      );
      final eski = ornekDeneme(
        'Eski',
        kopya: adiDegismis,
        sayilar: {'tyt_turkce': (20, 0), 'baska': (5, 0)},
      );
      for (final tur in [GrafikTuru.bolum, GrafikTuru.ders]) {
        expect(cizgi('tyt', tur, 'Türkçe').deger(eski, net), 20);
      }
    });
  });

  group('şablonda eksik ders', () {
    // Fen'de yalnızca Fizik var; Kimya ve Biyoloji yok.
    const eksikFen = SinavSablonu(
      kimlik: 'tyt',
      ad: 'TYT',
      yanlisKurali: 4,
      bolumler: [
        Bolum('Türkçe', [Ders('tyt_turkce', 'Türkçe', 40)]),
        Bolum('Fen', [Ders('tyt_fizik', 'Fizik', 7)]),
      ],
    );
    final eski = ornekDeneme(
      'Eski',
      kopya: eksikFen,
      sayilar: {'tyt_turkce': (20, 0), 'tyt_fizik': (5, 0)},
    );

    for (final olcu in GrafikOlcusu.values) {
      test('${olcu.name}: ders 0 değil boş kalır', () {
        expect(
          cizgi('tyt', GrafikTuru.ders, 'Kimya').deger(eski, olcu),
          isNull,
        );
        expect(
          cizgi('tyt', GrafikTuru.ders, 'Fizik').deger(eski, olcu),
          isNotNull,
        );
      });

      test('${olcu.name}: derslerinden biri eksik bölüm boş kalır', () {
        expect(cizgi('tyt', GrafikTuru.bolum, 'Fen').deger(eski, olcu), isNull);
        expect(
          cizgi('tyt', GrafikTuru.bolum, 'Türkçe').deger(eski, olcu),
          isNotNull,
        );
      });
    }

    test('toplam denemenin kendi dersleriyle hesaplanır', () {
      expect(toplam.deger(eski, net), 25);
    });
  });

  group('son 3 ortalaması', () {
    test('3 değerden önce boş, sonra kayan ortalama', () {
      expect(son3Ortalamalari([]), isEmpty);
      expect(son3Ortalamalari([1, 2]), [null, null]);
      expect(son3Ortalamalari([10, 20, 60, -20]), [null, null, 30, 20]);
    });
  });

  group('özet', () {
    Deneme netli(String ad, int dogru) =>
        ornekDeneme(ad, sayilar: {'tyt_turkce': (dogru, 0)});
    // 40 soruda 41 doğru.
    final gecersiz = netli('Bozuk', 41);

    test('son net, fark ve ortalama', () {
      final ozet = NetOzeti([netli('1', 10), netli('2', 20), netli('3', 15)]);
      expect((ozet.sonNet, ozet.fark, ozet.ortalama), (15, -5, 15));
    });

    test('az denemede fark ve ortalama yok', () {
      final bos = NetOzeti([]);
      expect((bos.sonNet, bos.fark, bos.ortalama), (null, null, null));
      final tek = NetOzeti([netli('1', 10)]);
      expect((tek.sonNet, tek.fark, tek.ortalama), (10, null, null));
      final iki = NetOzeti([netli('1', 10), netli('2', 12)]);
      expect((iki.sonNet, iki.fark, iki.ortalama), (12, 2, null));
    });

    test('son deneme geçersizse net ve fark yok, ortalama geçerlilerden', () {
      final ozet = NetOzeti([
        netli('1', 10),
        netli('2', 20),
        netli('3', 15),
        gecersiz,
      ]);
      expect((ozet.sonNet, ozet.fark, ozet.ortalama), (null, null, 15));
    });

    test('önceki geçersizse fark ondan önceki geçerliye göre', () {
      final ozet = NetOzeti([netli('1', 10), gecersiz, netli('3', 15)]);
      expect((ozet.sonNet, ozet.fark, ozet.ortalama), (15, 5, null));
    });
  });

  group('Y ekseni', () {
    (double, double) toplamda(List<double> degerler, [int soru = 120]) {
      final eksen = GrafikEkseni.toplamNet(degerler, soruSayisi: soru);
      return (eksen.alt, eksen.ust);
    }

    test('toplam net en az 20 netlik aralık gösterir', () {
      expect(toplamda([80, 81]), (75, 95));
      expect(toplamda([82.5]), (75, 95));
      expect(toplamda([1, 2]), (0, 20)); // 0'ın altına gereksiz inmez
      expect(toplamda([119, 120]), (100, 120)); // soru sayısını aşmaz
      expect(toplamda([4], 10), (0, 20)); // 20 sorudan kısa sınav
    });

    test('toplam nette geniş aralık olduğu gibi kalır', () {
      expect(toplamda([31, 88]), (30, 90));
    });

    test('toplam nette eksi değerde aşağı uzar', () {
      expect(toplamda([-3, -1]), (-5, 15));
      expect(toplamda([-30, 90]), (-50, 100));
    });

    test('her durumda en az 20 aralık, değerler içeride, işaretler düzgün', () {
      for (var alt = -40.0; alt <= 120; alt += 3.25) {
        for (var ust = alt; ust <= 120; ust += 4.75) {
          final eksen = GrafikEkseni.toplamNet([alt, ust], soruSayisi: 120);
          expect(eksen.ust - eksen.alt, greaterThanOrEqualTo(20));
          expect(eksen.alt, lessThanOrEqualTo(alt));
          expect(eksen.ust, greaterThanOrEqualTo(ust));
          expect(eksen.isaretler.first, eksen.alt);
          expect(eksen.isaretler.last, eksen.ust);
          expect(eksen.isaretler.length, inInclusiveRange(3, 7));
        }
      }
    });

    test('bölüm ve derste 0\'dan en büyük soru sayısına', () {
      final eksen = GrafikEkseni.sifirdan([3, 5], 7);
      expect((eksen.alt, eksen.ust), (0, 7));
      expect(eksen.isaretler, [0, 2, 4, 6, 7]);
      expect(GrafikEkseni.sifirdan([39], 40).isaretler, [0, 10, 20, 30, 40]);
      // Seçili çizginin hiç değeri yoksa da çizilebilir.
      expect(GrafikEkseni.sifirdan([], 40).ust, 40);
    });

    test('yüzdede 0-100', () {
      expect(GrafikEkseni.sifirdan([48, 52], 100).isaretler, [
        0,
        20,
        40,
        60,
        80,
        100,
      ]);
    });

    test('bölüm, ders ve yüzdede eksi değerde aşağı uzar', () {
      final ders = GrafikEkseni.sifirdan([-1.25, 5], 7);
      expect((ders.alt, ders.ust), (-2, 7));
      final yuzdeli = GrafikEkseni.sifirdan([-5, 40], 100);
      expect(yuzdeli.alt, lessThan(-5));
      expect(yuzdeli.ust, 100);
    });
  });

  test('yüzde Türkçe yazılır', () {
    expect(yuzdeYaz(125 / 3), '%41,67');
    expect(yuzdeYaz(-5), '-%5');
    expect(yuzdeYaz(-0.001), '%0');
    expect(yuzdeYaz(null), '—');
  });
}
