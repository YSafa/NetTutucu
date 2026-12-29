import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:net_tutucu/modeller/deneme.dart';
import 'package:net_tutucu/modeller/net_hesabi.dart';
import 'package:net_tutucu/modeller/sinav_sablonu.dart';
import 'package:net_tutucu/uygulama.dart';
import 'package:net_tutucu/veri/depo.dart';
import 'package:net_tutucu/veri/veritabani.dart';
import 'package:sembast/sembast_memory.dart' show newDatabaseFactoryMemory;

import 'yardimci.dart';

void main() {
  const telefon = Size(360, 740);
  const genisEkran = Size(1280, 800);

  SinavSablonu sablon(String kimlik) =>
      hazirSablonlar.firstWhere((sablon) => sablon.kimlik == kimlik);

  /// Hazır TYT'den farklı bir kopya: tek ders, 50 soru, 3 yanlış 1 doğru.
  const eskiTyt = SinavSablonu(
    kimlik: 'tyt',
    ad: 'TYT',
    yanlisKurali: 3,
    bolumler: [
      Bolum('Türkçe', [Ders('tyt_turkce', 'Türkçe', 50)]),
    ],
  );

  /// Aynı gün eklenmiş deneme; [dakika] eklenme sırasını belirler.
  /// Kimliği adıdır, sonuçları [sayilar]: ders kimliği → (doğru, yanlış).
  Deneme deneme(
    String ad, {
    SinavSablonu? kopya,
    int dakika = 0,
    String? yayin,
    Map<String, (int, int)> sayilar = const {},
  }) {
    final kullanilan = kopya ?? sablon('tyt');
    return Deneme(
      kimlik: ad,
      ad: ad,
      yayin: yayin,
      tarih: DateTime(2026, 12, 20),
      eklenmeZamani: DateTime.utc(2026, 12, 20, 9, dakika),
      sablon: kullanilan,
      sonuclar: [
        for (final ders in kullanilan.dersler)
          DersSonucu(
            ders,
            dogru: sayilar[ders.kimlik]?.$1 ?? 0,
            yanlis: sayilar[ders.kimlik]?.$2 ?? 0,
          ),
      ],
    );
  }

  /// Denemeleri kaydeder ve Geçmiş sekmesini açar.
  Future<Depo> gecmisiAc(
    WidgetTester tester,
    List<Deneme> denemeler, {
    Size boyut = telefon,
  }) async {
    final depo = await uygulamayiAc(tester, boyut);
    await tester.runAsync(() async {
      for (final deneme in denemeler) {
        await depo.denemeKaydet(deneme);
      }
    });
    await tester.pumpAndSettle();
    await dokun(tester, find.text('Geçmiş'));
    return depo;
  }

  List<String> adlar(Depo depo) => [
    for (final deneme in depo.seciliSinavinDenemeleri) deneme.ad,
  ];

  Finder kutu(String ad) => find.byKey(ValueKey(ad));

  Future<void> yaz(WidgetTester tester, String ad, String metin) async {
    await tester.ensureVisible(kutu(ad));
    await tester.enterText(kutu(ad), metin);
    await tester.pumpAndSettle();
  }

  Future<void> formuAc(WidgetTester tester, String ad) async {
    await dokun(tester, find.text(ad));
    await dokun(tester, find.text('Düzenle'));
    expect(find.text('Denemeyi düzenle'), findsOneWidget);
  }

  Future<void> sil(WidgetTester tester, String ad) async {
    await dokun(tester, find.text(ad));
    await dokun(tester, find.text('Sil'));
    await dokun(tester, find.text('Denemeyi sil'));
  }

  const soru = 'Formdan çıkılsın mı?';

  /// Detay tablosunun satırları, hücre metinleriyle.
  List<List<String>> detay(WidgetTester tester) => [
    for (final satir in tester.widget<Table>(find.byType(Table)).children)
      [
        for (final hucre in satir.children)
          switch (hucre) {
            Text(:final data) => data!,
            Padding(child: Text(:final data)) => data!,
            _ => fail('Beklenmeyen hücre: $hucre'),
          },
      ],
  ];

  group('liste', () {
    testWidgets('geniş ekranda tablo, en yeni üstte', (tester) async {
      await gecmisiAc(tester, boyut: genisEkran, [
        deneme('Eski', yayin: '345', sayilar: {'tyt_turkce': (30, 2)}),
        deneme('Yeni', dakika: 5),
      ]);
      for (final baslik in ['Deneme adı', 'Yayın', 'Tarih', 'Toplam net']) {
        expect(find.text(baslik), findsOneWidget);
      }
      expect(find.text('345'), findsOneWidget);
      expect(find.text('—'), findsOneWidget); // yayını olmayan
      expect(find.text('29,5'), findsOneWidget);
      expect(
        tester.getCenter(find.text('Yeni')).dy,
        lessThan(tester.getCenter(find.text('Eski')).dy),
      );
    });

    testWidgets('telefonda tablo başlığı yok, uzun adlar taşmaz', (
      tester,
    ) async {
      final uzun = List.filled(8, 'Uzun deneme').join(' ');
      await gecmisiAc(tester, [deneme(uzun, yayin: uzun.toUpperCase())]);
      expect(find.text('Toplam net'), findsNothing);
      expect(find.text(uzun), findsOneWidget);
      expect(find.text(uzun.toUpperCase()), findsOneWidget);
      expect(find.text('20 Ara 2026'), findsOneWidget);
    });
  });

  group('detay', () {
    for (final (ad, boyut) in [
      ('telefon', telefon),
      ('geniş ekran', genisEkran),
    ]) {
      testWidgets('$ad: bütün sınavlarda taşmadan açılır', (tester) async {
        final depo = await gecmisiAc(tester, boyut: boyut, [
          for (final hazir in hazirSablonlar)
            deneme('Deneme ${hazir.kimlik}', kopya: hazir),
        ]);
        for (final hazir in hazirSablonlar) {
          depo.sinavSec(hazir);
          await tester.pumpAndSettle();
          await dokun(tester, find.text('Deneme ${hazir.kimlik}'));
          expect(find.byType(Table), findsOneWidget);
        }
      });
    }

    testWidgets('bölüm ve derslerin doğru, yanlış, boş ve neti', (
      tester,
    ) async {
      await gecmisiAc(tester, [
        deneme(
          'TYT 1',
          sayilar: {
            'tyt_turkce': (30, 8),
            'tyt_fizik': (5, 2),
            'tyt_kimya': (4, 1),
          },
        ),
      ]);
      await dokun(tester, find.text('TYT 1'));
      final satirlar = detay(tester);
      expect(satirlar.first, ['Ders', 'Doğru', 'Yanlış', 'Boş', 'Net']);
      // Tek dersli bölüm tek satır; ad iki kez yazılmaz.
      expect(satirlar.where((satir) => satir[0] == 'Türkçe'), [
        ['Türkçe', '30', '8', '2', '28'],
      ]);
      expect(satirlar.sublist(satirlar.length - 4), [
        ['Fen', '9', '3', '8', '8,25'],
        ['Fizik', '5', '2', '0', '4,5'],
        ['Kimya', '4', '1', '2', '3,75'],
        ['Biyoloji', '0', '0', '6', '0'],
      ]);

      await dokun(tester, find.text('TYT 1')); // ikinci dokunuş kapatır
      expect(find.byType(Table), findsNothing);
    });

    testWidgets('YDS\'de "net" yerine "doğru sayısı" yazar', (tester) async {
      final depo = await gecmisiAc(tester, boyut: genisEkran, [
        deneme(
          'YDS 1',
          kopya: sablon('yds'),
          sayilar: {'yds_yabanci_dil': (60, 15)},
        ),
      ]);
      depo.sinavSec(sablon('yds'));
      await tester.pumpAndSettle();
      expect(find.text('Toplam doğru sayısı'), findsOneWidget);
      await dokun(tester, find.text('YDS 1'));
      expect(detay(tester), [
        ['Ders', 'Doğru', 'Yanlış', 'Boş', 'Doğru sayısı'],
        ['Yabancı Dil', '60', '15', '5', '60'],
      ]);
      expect(find.textContaining('Net'), findsOneWidget); // yalnızca marka
    });
  });

  group('düzenleme', () {
    testWidgets('kimlik, sınav, eklenme zamanı ve şablon kopyası korunur', (
      tester,
    ) async {
      final ilk = deneme(
        'Eski kopya',
        kopya: eskiTyt,
        dakika: 7,
        yayin: '345',
        sayilar: {'tyt_turkce': (40, 3)},
      );
      final depo = await gecmisiAc(tester, [ilk]);
      await formuAc(tester, 'Eski kopya');

      // Form kopyanın tek dersiyle ve kayıtlı değerlerle dolu gelir.
      expect(find.text('50 soru'), findsNWidgets(2)); // ders ve toplam
      expect(kutu('tyt_fizik_doğru'), findsNothing);
      expect(find.text('345'), findsOneWidget);
      expect(find.text('20 Ara 2026'), findsOneWidget);
      expect(tester.widget<Text>(kutu('toplam')).data, '39');

      // 47 + 3, güncel şablonun 40 sorusunu aşar ama kopyanın 50 sorusuna sığar.
      await yaz(tester, 'ad', 'Yeni ad');
      await yaz(tester, 'yayin', '');
      await yaz(tester, 'tyt_turkce_doğru', '47');
      expect(tester.widget<Text>(kutu('toplam')).data, '46');
      await dokun(tester, find.text('Değişiklikleri kaydet'));
      expect(find.text('Deneme güncellendi.'), findsOneWidget);

      final yeni = depo.seciliSinavinDenemeleri.single;
      expect(yeni.kaydaCevir(), {
        ...ilk.kaydaCevir(),
        'ad': 'Yeni ad',
        'yayin': null,
        'sonuclar': {
          'tyt_turkce': {'dogru': 47, 'yanlis': 3},
        },
      });
      expect(yeni.kimlik, ilk.kimlik);
      expect(yeni.eklenmeZamani, ilk.eklenmeZamani);
      expect(find.text('Yeni ad'), findsOneWidget);
      expect(find.text('Eski kopya'), findsNothing);
    });

    testWidgets('değişiklik yoksa sormadan, varsa sorarak çıkılır', (
      tester,
    ) async {
      final depo = await gecmisiAc(tester, [
        deneme('TYT 1', yayin: '345', sayilar: {'tyt_turkce': (30, 0)}),
      ]);
      await formuAc(tester, 'TYT 1');
      await dokun(tester, find.text('Vazgeç'));
      expect(find.text(soru), findsNothing);
      expect(find.text('Denemeyi düzenle'), findsNothing);

      // Boş ile 0 aynıdır: iki yönde de değişiklik sayılmaz.
      await dokun(tester, find.text('Düzenle'));
      await yaz(tester, 'tyt_turkce_yanlış', '0');
      await yaz(tester, 'tyt_fizik_doğru', '0');
      // Değiştirilip eski haline getirilen de değişiklik sayılmaz.
      await yaz(tester, 'ad', 'TYT 2');
      await yaz(tester, 'ad', 'TYT 1');
      await dokun(tester, find.byType(BackButton));
      expect(find.text(soru), findsNothing);
      expect(find.text('Denemeyi düzenle'), findsNothing);

      // Dolu bir kutuyu boşaltmak ise değişikliktir.
      await dokun(tester, find.text('Düzenle'));
      await yaz(tester, 'tyt_turkce_doğru', '');
      await dokun(tester, find.byType(BackButton));
      expect(find.text(soru), findsOneWidget);
      await dokun(tester, find.text('Kaydetmeden çık'));
      expect(depo.seciliSinavinDenemeleri.single.toplamNet, 30);
    });

    testWidgets('yeni denemede yalnızca 0 yazılmışsa çıkarken sorulmaz', (
      tester,
    ) async {
      await gecmisiAc(tester, []);
      await dokun(tester, find.text('Deneme ekle'));
      await yaz(tester, 'tyt_turkce_doğru', '0');
      await dokun(tester, find.text('Vazgeç'));
      expect(find.text(soru), findsNothing);
      expect(find.text('Ders sonuçları'), findsNothing);
    });

    testWidgets('hepsi 0 olan denemenin adı düzeltilebilir', (tester) async {
      final depo = await gecmisiAc(tester, [deneme('Yanlis ad')]);
      await formuAc(tester, 'Yanlis ad');
      await yaz(tester, 'ad', 'Doğru ad');
      await dokun(tester, find.text('Değişiklikleri kaydet'));
      expect(find.text('En az bir dersin sonucunu gir.'), findsNothing);
      final kayit = depo.seciliSinavinDenemeleri.single;
      expect((kayit.kimlik, kayit.ad), ('Yanlis ad', 'Doğru ad'));
    });
  });

  group('düzenleme adresi', () {
    /// Uygulamayı web'de sayfa yenilenmiş gibi doğrudan [adres]te açar.
    Future<void> adresteAc(WidgetTester tester, String adres) async {
      tester.view.physicalSize = telefon;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.defaultRouteNameTestValue = adres;
      addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
      final depo = (await tester.runAsync(() async {
        final depo = await bosDepo();
        await depo.gorunenleriSec({'tyt'});
        await depo.denemeKaydet(deneme('TYT 1'));
        return depo;
      }))!;
      await tester.pumpWidget(NetTutucuUygulamasi(depo: depo));
      await tester.pumpAndSettle();
    }

    testWidgets('var olan denemenin formunu açar', (tester) async {
      await adresteAc(tester, Adresler.denemeDuzenle('TYT%201'));
      expect(find.text('Denemeyi düzenle'), findsOneWidget);
      expect(find.text('TYT 1'), findsOneWidget);
    });

    for (final (ad, adres) in [
      ('silinmiş deneme', Adresler.denemeDuzenle('yok')),
      ('kimliksiz adres', '/deneme-duzenle'),
    ]) {
      testWidgets('$ad: "bulunamadı" yazar, Geçmiş\'e döner', (tester) async {
        await adresteAc(tester, adres);
        expect(find.text('Bu deneme bulunamadı'), findsOneWidget);

        await dokun(tester, find.text('Geçmiş\'e dön'));
        expect(find.text('Bu deneme bulunamadı'), findsNothing);
        expect(
          find.text('Denemelerini incele ve ders sonuçlarına ulaş.'),
          findsOneWidget,
        );
        expect(find.byType(BackButton), findsNothing);
      });
    }
  });

  group('silme', () {
    // Aynı gün eklenmiş üç deneme; ortadaki silinip geri alınacak.
    List<Deneme> uc() => [
      deneme('Bir', dakika: 1),
      deneme('İki', dakika: 2, sayilar: {'tyt_turkce': (20, 1)}),
      deneme('Üç', dakika: 3),
    ];

    testWidgets('onayda adı yazar; vazgeçince silinmez', (tester) async {
      final depo = await gecmisiAc(tester, uc());
      await dokun(tester, find.text('İki'));
      await dokun(tester, find.text('Sil'));
      expect(find.text('"İki" geçmişten silinecek.'), findsOneWidget);
      await dokun(tester, find.text('Vazgeç'));
      expect(adlar(depo), ['Bir', 'İki', 'Üç']);
      expect(find.text('Geri al'), findsNothing);
    });

    testWidgets('geri alınca aynı kimlikle aynı yerine döner', (tester) async {
      final denemeler = uc();
      final depo = await gecmisiAc(tester, denemeler);
      await sil(tester, 'İki');
      expect(adlar(depo), ['Bir', 'Üç']);
      expect(find.text('İki'), findsNothing);

      await dokun(tester, find.text('Geri al'));
      expect(adlar(depo), ['Bir', 'İki', 'Üç']);
      final donen = depo.seciliSinavinDenemeleri[1];
      expect(donen.kimlik, denemeler[1].kimlik);
      expect(donen.kaydaCevir(), denemeler[1].kaydaCevir());

      // Ekranda da ortada: en yeni üstte.
      double y(String ad) => tester.getCenter(find.text(ad)).dy;
      expect(y('Üç'), lessThan(y('İki')));
      expect(y('İki'), lessThan(y('Bir')));
    });

    testWidgets('"Geri al" kısa süre sonra kendiliğinden kaybolur', (
      tester,
    ) async {
      final depo = await gecmisiAc(tester, uc());
      await sil(tester, 'İki');
      await tester.pump(const Duration(seconds: 4));
      expect(find.text('Geri al'), findsOneWidget);
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(find.text('Geri al'), findsNothing);
      expect(adlar(depo), ['Bir', 'Üç']);
    });

    testWidgets('başka sınava geçilse de deneme kendi sınavına döner', (
      tester,
    ) async {
      final depo = await gecmisiAc(tester, [
        ...uc(),
        deneme('LGS 1', kopya: sablon('lgs')),
      ]);
      await sil(tester, 'İki');
      depo.sinavSec(sablon('lgs'));
      await tester.pumpAndSettle();
      await dokun(tester, find.text('Geri al'));

      // Seçili sınav ve listesi değişmez.
      expect(depo.seciliSablon.kimlik, 'lgs');
      expect(adlar(depo), ['LGS 1']);
      expect(find.text('LGS 1'), findsOneWidget);
      expect(find.text('İki'), findsNothing);

      depo.sinavSec(sablon('tyt'));
      await tester.pumpAndSettle();
      expect(adlar(depo), ['Bir', 'İki', 'Üç']);
      expect(find.text('İki'), findsOneWidget);
    });
  });

  test('düzenleme, silme ve geri alma kapatıp açınca da kalır', () async {
    final fabrika = newDatabaseFactoryMemory();
    var db = await veritabaniniFabrikadanAc(fabrika, 'a');
    var depo = await Depo.ac(db);

    Future<void> kapatAc() async {
      await db.close();
      db = await veritabaniniFabrikadanAc(fabrika, 'a');
      depo = await Depo.ac(db);
    }

    // Tarihi ve eklenme zamanı aynı üç deneme: sıra kimlikle belirlenir.
    final denemeler = [deneme('a'), deneme('b'), deneme('c')];
    for (final deneme in denemeler) {
      await depo.denemeKaydet(deneme);
    }
    await depo.denemeSil(denemeler[1]);
    await kapatAc();
    expect(adlar(depo), ['a', 'c']);
    expect(depo.denemeBul('b'), isNull);

    await depo.denemeKaydet(denemeler[1]);
    await kapatAc();
    expect(adlar(depo), ['a', 'b', 'c']);

    // Aynı kimlikle kaydetmek ikinci bir kayıt açmaz.
    await depo.denemeKaydet(
      Deneme.kayittan('b', {...denemeler[1].kaydaCevir(), 'ad': 'yeni'}),
    );
    await kapatAc();
    expect(adlar(depo), ['a', 'yeni', 'c']);
  });
}
