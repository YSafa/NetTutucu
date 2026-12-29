import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:net_tutucu/modeller/deneme.dart';
import 'package:net_tutucu/modeller/sinav_sablonu.dart';
import 'package:net_tutucu/uygulama.dart';

import 'yardimci.dart';

// Grafik ekranı ve ana sayfa.
void main() {
  const telefon = Size(360, 740);
  const genisEkran = Size(1280, 800);

  /// Türkçe'si [dogru] olan TYT denemesi; toplam neti de odur.
  Deneme netli(String ad, int dogru, {int dakika = 0, String? kimlik}) =>
      ornekDeneme(
        ad,
        kimlik: kimlik,
        dakika: dakika,
        sayilar: {'tyt_turkce': (dogru, 0)},
      );

  List<Deneme> seri(int sayi) => [
    for (var i = 1; i <= sayi; i++)
      netli('Deneme $i', 10 + i % 20, dakika: i % 60, kimlik: '${1000 + i}'),
  ];

  LineChartData cizim(WidgetTester tester) =>
      tester.widget<LineChart>(find.byType(LineChart)).data;

  /// Çizginin değerleri; boş bırakılan nokta null.
  List<double?> degerler(LineChartBarData cizgi) => [
    for (final nokta in cizgi.spots) nokta.isNull() ? null : nokta.y,
  ];

  Finder sutun(String kimlik) => find.byKey(ValueKey('sutun_$kimlik'));
  Finder bilgide(String metin) => find.descendant(
    of: find.byKey(const ValueKey('grafik_bilgileri')),
    matching: find.textContaining(metin, findRichText: true),
  );

  group('grafik', () {
    testWidgets('hiç deneme yoksa boş ekran', (tester) async {
      await uygulamayiAc(tester, telefon, adres: Adresler.grafik);
      expect(find.byType(LineChart), findsNothing);
      expect(find.textContaining('Kayıtlı TYT denemen yok.'), findsOneWidget);
      expect(find.text('Deneme ekle'), findsOneWidget);
    });

    testWidgets('tek denemede tek nokta, ortalama yok', (tester) async {
      await uygulamayiAc(
        tester,
        telefon,
        adres: Adresler.grafik,
        denemeler: [netli('Tek', 30)],
      );
      expect(degerler(cizim(tester).lineBarsData.single), [30]);
      expect(find.text('Son 3 ortalaması'), findsNothing);
    });

    testWidgets('yalnızca seçili sınav, tarih ve eklenme sırasıyla', (
      tester,
    ) async {
      await uygulamayiAc(
        tester,
        telefon,
        adres: Adresler.grafik,
        denemeler: [
          netli('B', 20, dakika: 2),
          netli('A', 10, dakika: 1),
          ornekDeneme('YDS 1', kopya: sablon('yds')),
        ],
      );
      expect(degerler(cizim(tester).lineBarsData.single), [10, 20]);
    });

    testWidgets('son 3 ortalaması 3 denemede çıkar, kapatılabilir', (
      tester,
    ) async {
      await uygulamayiAc(
        tester,
        telefon,
        adres: Adresler.grafik,
        denemeler: [
          netli('1', 10, dakika: 1),
          netli('2', 20, dakika: 2),
          netli('3', 33, dakika: 3),
        ],
      );
      expect(cizim(tester).lineBarsData.map(degerler), [
        [null, null, 21],
        [10, 20, 33],
      ]);
      await dokun(tester, find.text('Son 3 ortalaması'));
      expect(cizim(tester).lineBarsData, hasLength(1));
    });

    testWidgets('bölüm ve derste birden çok çizgi seçilir', (tester) async {
      await uygulamayiAc(
        tester,
        telefon,
        adres: Adresler.grafik,
        denemeler: [netli('1', 10)],
      );
      await dokun(tester, find.text('Bölüm'));
      expect(cizim(tester).lineBarsData, hasLength(4));
      expect(cizim(tester).maxY, 40);

      await dokun(tester, find.text('Ders'));
      expect(cizim(tester).lineBarsData, hasLength(1)); // ilk ders
      await dokun(tester, find.text('Fizik'));
      await dokun(tester, find.text('Kimya'));
      expect(cizim(tester).lineBarsData, hasLength(3));
      final fizikRengi = cizim(tester).lineBarsData[1].color;

      // Türkçe kapanınca eksen Fizik ve Kimya'nın 7 sorusuna iner; kalan
      // çizginin rengi değişmez.
      await dokun(tester, find.text('Türkçe'));
      expect(cizim(tester).lineBarsData, hasLength(2));
      expect((cizim(tester).minY, cizim(tester).maxY), (0, 7));
      expect(cizim(tester).lineBarsData.first.color, fizikRengi);

      // Son çizgi kapatılamaz.
      await dokun(tester, find.text('Fizik'));
      await dokun(tester, find.text('Kimya'));
      expect(cizim(tester).lineBarsData, hasLength(1));
    });

    testWidgets('şablonda olmayan ders grafikte boş kalır', (tester) async {
      await uygulamayiAc(
        tester,
        telefon,
        adres: Adresler.grafik,
        denemeler: [
          ornekDeneme(
            'Yeni 1',
            dakika: 1,
            sayilar: {'tyt_fizik': (4, 0), 'tyt_kimya': (2, 0)},
          ),
          ornekDeneme('Eski', dakika: 2, kopya: eskiTyt), // yalnızca Türkçe
          ornekDeneme('Yeni 2', dakika: 3, sayilar: {'tyt_fizik': (6, 0)}),
        ],
      );
      await dokun(tester, find.text('Bölüm'));
      expect(degerler(cizim(tester).lineBarsData.last), [6, null, 6]);

      await dokun(tester, sutun('Eski'));
      expect(bilgide('Fen bu denemede eksik'), findsOneWidget);
    });

    testWidgets('yüzdede eksen 0-100', (tester) async {
      await uygulamayiAc(
        tester,
        telefon,
        adres: Adresler.grafik,
        denemeler: [netli('1', 30)],
      );
      expect(cizim(tester).maxY - cizim(tester).minY, 20); // net: dar aralık
      await dokun(tester, find.text('Yüzde'));
      expect((cizim(tester).minY, cizim(tester).maxY), (0, 100));
      expect(degerler(cizim(tester).lineBarsData.single), [25]);
      expect(find.text('%100'), findsOneWidget);
    });

    testWidgets('eksi net eksenin içinde kalır', (tester) async {
      await uygulamayiAc(
        tester,
        telefon,
        adres: Adresler.grafik,
        denemeler: [
          ornekDeneme('Eksi', sayilar: {'tyt_turkce': (0, 30)}),
        ],
      );
      expect(degerler(cizim(tester).lineBarsData.single), [-7.5]);
      expect(cizim(tester).minY, lessThanOrEqualTo(-7.5));
    });

    testWidgets('noktanın uzağına dokununca da en yakın deneme seçilir', (
      tester,
    ) async {
      const uzunAd = 'Çok Uzun Yayınevi Türkiye Geneli Büyük Deneme Sınavı 12';
      await uygulamayiAc(
        tester,
        telefon,
        adres: Adresler.grafik,
        denemeler: [
          netli('1', 10, dakika: 1),
          ornekDeneme(
            uzunAd,
            kimlik: 'uzun',
            dakika: 2,
            yayin: 'Örnek Yayın',
            sayilar: {'tyt_turkce': (30, 1)},
          ),
        ],
      );
      expect(find.byKey(const ValueKey('grafik_bilgileri')), findsNothing);
      expect(cizim(tester).extraLinesData.verticalLines, isEmpty);

      // Sütunun sol üst köşesi; nokta ortada ve daha aşağıda.
      await tester.tapAt(tester.getTopLeft(sutun('uzun')) + const Offset(3, 3));
      await tester.pumpAndSettle();
      for (final metin in [uzunAd, 'Örnek Yayın', '20 Ara 2026', '29,75']) {
        expect(bilgide(metin), findsOneWidget, reason: metin);
      }

      // Seçili nokta grafikte de belli: çizgi çekilir, nokta büyür.
      expect(cizim(tester).extraLinesData.verticalLines.single.x, 1);
      final cizgi = cizim(tester).lineBarsData.single;
      FlDotCirclePainter nokta(int sira) =>
          cizgi.dotData.getDotPainter(cizgi.spots[sira], 0, cizgi, sira)
              as FlDotCirclePainter;
      expect(nokta(1).radius, greaterThan(nokta(0).radius));
    });

    for (final (ad, adres) in [
      ('grafik', Adresler.grafik),
      ('ana sayfa', Adresler.anaIskelet),
    ]) {
      testWidgets('$ad: seçili denemeye yeniden dokununca bilgiler kapanır', (
        tester,
      ) async {
        await uygulamayiAc(
          tester,
          telefon,
          adres: adres,
          denemeler: [
            netli('1', 10, dakika: 1, kimlik: 'x'),
            netli('2', 25, dakika: 2, kimlik: 'y'),
          ],
        );
        const ipucu = 'Bilgilerini görmek için bir denemeye dokun.';

        // Başka denemeye geçince kapanmaz, onun bilgileri gelir.
        await dokun(tester, sutun('x'));
        await dokun(tester, sutun('y'));
        expect(bilgide('net 25'), findsOneWidget);
        expect(find.text(ipucu), findsNothing);

        await dokun(tester, sutun('y'));
        expect(find.byKey(const ValueKey('grafik_bilgileri')), findsNothing);
        expect(find.text(ipucu), findsOneWidget);
        expect(cizim(tester).extraLinesData.verticalLines, isEmpty);

        // Kapandıktan sonra yeniden açılabilir.
        await dokun(tester, sutun('y'));
        expect(bilgide('net 25'), findsOneWidget);
      });
    }

    testWidgets('aynı adlı denemeler ayrı nokta kalır', (tester) async {
      await uygulamayiAc(
        tester,
        telefon,
        adres: Adresler.grafik,
        denemeler: [
          netli('Aynı', 10, dakika: 1, kimlik: 'x'),
          netli('Aynı', 25, dakika: 2, kimlik: 'y'),
        ],
      );
      expect(degerler(cizim(tester).lineBarsData.single), [10, 25]);
      await dokun(tester, sutun('x'));
      expect(bilgide('net 10'), findsOneWidget);
      await dokun(tester, sutun('y'));
      expect(bilgide('net 25'), findsOneWidget);
    });

    testWidgets('çok denemede en yeniler görünür, Y ekseni kaymaz', (
      tester,
    ) async {
      await uygulamayiAc(
        tester,
        telefon,
        adres: Adresler.grafik,
        denemeler: seri(30),
      );
      // Açılışta en sağdaki (en yeni) deneme ekranın içinde.
      expect(tester.getRect(sutun('1030')).right, lessThanOrEqualTo(360));
      expect(tester.getRect(sutun('1001')).left, lessThan(0));

      // İlki eksendeki sayı; sonrakiler deneme adlarının numarası olabilir.
      final isaret = find.text('${cizim(tester).maxY.toInt()}').first;
      final yeri = tester.getTopLeft(isaret);
      await tester.drag(sutun('1029'), const Offset(300, 0));
      await tester.pumpAndSettle();
      expect(tester.getRect(sutun('1030')).left, greaterThan(360));
      expect(tester.getTopLeft(isaret), yeri);
    });

    for (final (ad, boyut) in [
      ('telefon', telefon),
      ('geniş ekran', genisEkran),
    ]) {
      testWidgets('$ad: bütün sınavlarda taşmadan çizilir', (tester) async {
        // Taşma olursa test kendiliğinden kırılır.
        for (final sinav in hazirSablonlar) {
          await uygulamayiAc(
            tester,
            boyut,
            adres: Adresler.grafik,
            sinav: sinav.kimlik,
            denemeler: [
              for (var i = 0; i < 4; i++)
                ornekDeneme('Uzun adlı deneme $i', kopya: sinav, dakika: i),
            ],
          );
          expect(find.byType(LineChart), findsOneWidget);
          final tekDers = sinav.dersler.length == 1;
          expect(
            find.text('Toplam'),
            tekDers ? findsNothing : findsOneWidget,
            reason: sinav.ad,
          );
          if (!tekDers) await dokun(tester, find.text('Ders'));
          await dokun(tester, find.text('Yüzde'));
          await dokun(tester, sutun('Uzun adlı deneme 3'));
          await tester.pumpWidget(const SizedBox()); // sonraki sınav için
        }
      });
    }

    testWidgets('sınav değişince grafik de değişir', (tester) async {
      final depo = await uygulamayiAc(
        tester,
        telefon,
        adres: Adresler.grafik,
        denemeler: [
          netli('1', 10),
          ornekDeneme('Y', kopya: sablon('yds')),
        ],
      );
      await dokun(tester, find.text('Ders'));
      await tester.runAsync(() => depo.sinavSec(sablon('yds')));
      await tester.pumpAndSettle();
      expect(degerler(cizim(tester).lineBarsData.single), [0]);
      expect(find.text('Doğru sayısı'), findsOneWidget);
      expect(find.text('Net'), findsNothing);
    });
  });

  group('ana sayfa', () {
    Finder kartta(String kart, String metin) => find.descendant(
      of: find.byKey(ValueKey(kart)),
      matching: find.text(metin),
    );

    testWidgets('deneme yoksa boş ekran', (tester) async {
      await uygulamayiAc(tester, telefon);
      expect(find.textContaining('Henüz TYT denemen yok.'), findsOneWidget);
      expect(find.text('Deneme ekle'), findsOneWidget);
      expect(find.byType(LineChart), findsNothing);
    });

    for (final boyut in [telefon, genisEkran]) {
      testWidgets('${boyut.width.toInt()}: son net, fark, ortalama, grafik', (
        tester,
      ) async {
        await uygulamayiAc(
          tester,
          boyut,
          denemeler: [
            for (final (sira, net) in [5, 6, 7, 8, 10, 20, 33].indexed)
              netli('Deneme $sira', net, dakika: sira),
          ],
        );
        expect(kartta('son_deneme', '33'), findsOneWidget);
        expect(kartta('son_deneme', 'Öncekinden 13 fazla'), findsOneWidget);
        expect(kartta('son_3_ortalamasi', '21'), findsOneWidget);
        // Küçük grafikte son 6 deneme.
        expect(degerler(cizim(tester).lineBarsData.single), [
          6,
          7,
          8,
          10,
          20,
          33,
        ]);
      });
    }

    testWidgets('az denemede fark ve ortalama yerine açıklama', (tester) async {
      await uygulamayiAc(tester, telefon, denemeler: [netli('1', 10)]);
      expect(
        kartta('son_deneme', 'Karşılaştıracak önceki deneme yok.'),
        findsOneWidget,
      );
      expect(kartta('son_3_ortalamasi', '—'), findsOneWidget);
      expect(
        kartta('son_3_ortalamasi', 'En az 3 deneme gerekir.'),
        findsOneWidget,
      );
    });

    for (final sinav in ['yds', 'yokdil']) {
      testWidgets('$sinav: "net" yerine "doğru sayısı"', (tester) async {
        await uygulamayiAc(
          tester,
          telefon,
          sinav: sinav,
          denemeler: [ornekDeneme('1', kopya: sablon(sinav))],
        );
        expect(kartta('son_deneme', 'doğru sayısı'), findsOneWidget);
        expect(kartta('son_3_ortalamasi', 'doğru sayısı'), findsOneWidget);
        expect(find.text('Toplam doğru sayısı'), findsOneWidget);
        expect(find.textContaining(RegExp(r'\bnet\b')), findsNothing);
      });
    }
  });
}
