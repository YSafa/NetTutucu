import 'package:flutter_test/flutter_test.dart';
import 'package:net_tutucu/modeller/net_hesabi.dart';
import 'package:net_tutucu/modeller/sinav_sablonu.dart';

// Net hesabını gerçek sınav şablonlarıyla denetler.
void main() {
  /// Kimliği verilen dersin netini, kendi sınavının kuralıyla hesaplar.
  double dersNeti(String dersKimligi, int dogru, int yanlis) {
    final sablon = hazirSablonlar.firstWhere(
      (s) => s.dersler.any((d) => d.kimlik == dersKimligi),
    );
    final ders = sablon.dersler.firstWhere((d) => d.kimlik == dersKimligi);
    return netHesapla([
      DersSonucu(ders, dogru: dogru, yanlis: yanlis),
    ], yanlisKurali: sablon.yanlisKurali);
  }

  /// Mesajında [parca] geçen geçersiz sonuç hatası bekler.
  Matcher hataVerir(String parca) => throwsA(
    isA<GecersizSonucHatasi>().having((h) => h.mesaj, 'mesaj', contains(parca)),
  );

  group('Ders neti', () {
    test('TYT Türkçe 30 doğru 8 yanlış = 28', () {
      expect(dersNeti('tyt_turkce', 30, 8), 28);
    });

    test('LGS Türkçe 17 doğru 3 yanlış = 16', () {
      expect(dersNeti('lgs_turkce', 17, 3), 16);
    });

    test('YDS 60 doğru 20 yanlış = 60', () {
      expect(dersNeti('yds_yabanci_dil', 60, 20), 60);
    });

    test('küsurat yuvarlanmaz', () {
      expect(dersNeti('tyt_turkce', 30, 5), 28.75);
      expect(dersNeti('lgs_turkce', 17, 1), closeTo(16.6667, 0.0001));
    });

    test('hepsi boşsa 0, yalnızca yanlış varsa eksi olur', () {
      expect(dersNeti('tyt_turkce', 0, 0), 0);
      expect(dersNeti('tyt_turkce', 0, 8), -2);
    });
  });

  group('Geçersiz sayılar', () {
    test('doğru + yanlış soru sayısını aşarsa hata verir', () {
      expect(() => dersNeti('tyt_turkce', 33, 8), hataVerir('40 soruyu'));
    });

    test('doğru + yanlış soru sayısına eşitse kabul edilir', () {
      expect(dersNeti('tyt_turkce', 32, 8), 30);
    });

    test('negatif sayı girilirse hata verir', () {
      expect(() => dersNeti('tyt_turkce', -1, 0), hataVerir('negatif'));
      expect(() => dersNeti('tyt_turkce', 0, -1), hataVerir('negatif'));
    });
  });

  group('Toplam net', () {
    final lgs = hazirSablonlar.firstWhere((s) => s.kimlik == 'lgs');

    test('derslerin küsuratları toplamda hata biriktirmez', () {
      // 6 derste 5 doğru 1 yanlış: 30 - 6/3 = tam 28.
      final sonuclar = [
        for (final ders in lgs.dersler) DersSonucu(ders, dogru: 5, yanlis: 1),
      ];
      expect(netHesapla(sonuclar, yanlisKurali: lgs.yanlisKurali), 28);
    });

    test('derslerden biri geçersizse hata verir', () {
      final sonuclar = [
        for (final ders in lgs.dersler) DersSonucu(ders, dogru: 11, yanlis: 0),
      ];
      expect(
        () => netHesapla(sonuclar, yanlisKurali: lgs.yanlisKurali),
        hataVerir('İnkılap'),
      );
    });
  });
}
