import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:net_tutucu/uygulama.dart';
import 'package:net_tutucu/veri/depo.dart';
import 'package:net_tutucu/veri/veritabani.dart';
import 'package:sembast/sembast_memory.dart' hide Finder;

import 'yardimci.dart';

// Form geçersiz deneme kaydetmez; ama veritabanında yine de bulunursa
// uygulama çökmemeli.
void main() {
  /// Türkçe'nin sayıları [turkce] ile değiştirilmiş kayıt; null ise Türkçe
  /// kayıtta hiç yoktur.
  Map<String, Object?> kayit(String ad, int dakika, Object? turkce) {
    final kayit = ornekDeneme(
      ad,
      dakika: dakika,
      sayilar: {'tyt_fizik': (4, 0)},
    ).kaydaCevir();
    final sonuclar = {...kayit['sonuclar']! as Map<String, Object?>}
      ..remove('tyt_turkce');
    return {
      ...kayit,
      'sonuclar': {...sonuclar, 'tyt_turkce': ?turkce},
    };
  }

  Map<String, int> sayilar(int dogru, int yanlis) => {
    'dogru': dogru,
    'yanlis': yanlis,
  };

  final store = stringMapStoreFactory.store('denemeler');

  /// Kayıtları doğrudan veritabanına yazıp uygulamayı açar.
  Future<(Depo, Database)> ac(
    WidgetTester tester,
    Map<String, Map<String, Object?>> kayitlar, {
    String adres = '/',
  }) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.defaultRouteNameTestValue = adres;
    addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
    final (depo, db) = (await tester.runAsync(() async {
      final db = await veritabaniniFabrikadanAc(
        newDatabaseFactoryMemory(),
        veritabaniAdi,
      );
      for (final MapEntry(key: kimlik, value: deger) in kayitlar.entries) {
        await store.record(kimlik).put(db, deger);
      }
      return (await Depo.ac(db), db);
    }))!;
    await tester.pumpWidget(NetTutucuUygulamasi(depo: depo));
    await tester.pumpAndSettle();
    return (depo, db);
  }

  Finder kartta(String kart, String metin) => find.descendant(
    of: find.byKey(ValueKey(kart)),
    matching: find.text(metin),
  );

  for (final (ad, turkce) in <(String, Object?)>[
    ('soru sayısını aşan', sayilar(41, 0)),
    ('eksi sayılı', sayilar(-1, 0)),
    ('dersi eksik', null),
    ('sayı yerine yazı olan', {'dogru': 'beş', 'yanlis': 0}),
    ('yanlışı eksik', {'dogru': 5}),
  ]) {
    testWidgets('$ad deneme hiçbir ekranı çökertmez', (tester) async {
      await ac(tester, {
        'a': kayit('İlk', 1, sayilar(10, 0)),
        'b': kayit('İkinci', 2, sayilar(20, 0)),
        'bozuk': kayit('Bozuk', 3, turkce),
      });

      // Ana sayfa: son deneme bozuk; iki geçerli deneme ortalamaya yetmez.
      expect(kartta('son_deneme', '—'), findsOneWidget);
      expect(kartta('son_deneme', 'Bozuk'), findsOneWidget);
      expect(find.textContaining('Öncekinden'), findsNothing);
      expect(kartta('son_3_ortalamasi', '—'), findsOneWidget);

      // Grafik: yalnızca geçerli iki deneme (Fizik'ten 4'er net).
      await dokun(tester, find.text('Grafik'));
      final cizgi = tester.widget<LineChart>(find.byType(LineChart)).data;
      expect(cizgi.lineBarsData.single.spots.map((nokta) => nokta.y), [14, 24]);
      expect(find.textContaining('1 deneme geçersiz'), findsOneWidget);
      await dokun(tester, find.text('Bölüm'));
      await dokun(tester, find.text('Ders'));

      // Geçmiş: toplam "—"; detayda sağlam dersin neti görünür.
      await dokun(tester, find.text('Geçmiş'));
      expect(find.text('—'), findsOneWidget);
      await dokun(tester, find.text('Bozuk'));
      expect(find.text('Ders sonuçları'), findsOneWidget);
      final fizik = find.ancestor(
        of: find.text('Fizik'),
        matching: find.byType(Table),
      );
      expect(
        find.descendant(of: fizik, matching: find.text('—')),
        findsAtLeast(2), // Türkçe'nin boş ve net sütunları
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('geçersiz deneme ortalamaya katılmaz', (tester) async {
    await ac(tester, {
      'a': kayit('1', 1, sayilar(10, 0)),
      'b': kayit('2', 2, sayilar(20, 0)),
      'bozuk': kayit('Bozuk', 3, sayilar(99, 0)),
      'c': kayit('4', 4, sayilar(33, 0)),
    });
    expect(kartta('son_deneme', '37'), findsOneWidget);
    expect(kartta('son_deneme', 'Öncekinden 13 fazla'), findsOneWidget);
    expect(kartta('son_3_ortalamasi', '25'), findsOneWidget);
  });

  testWidgets('bütün denemeler geçersizse de ekranlar açılır', (tester) async {
    await ac(tester, {'bozuk': kayit('Bozuk', 1, null)});
    expect(kartta('son_deneme', '—'), findsOneWidget);
    expect(find.byType(LineChart), findsNothing);
    await dokun(tester, find.text('Grafik'));
    expect(find.byType(LineChart), findsNothing);
    expect(find.textContaining('1 deneme geçersiz'), findsOneWidget);
  });

  testWidgets('geçersiz deneme düzenlenip düzeltilebilir', (tester) async {
    final (depo, _) = await ac(tester, {
      'bozuk': kayit('Bozuk', 1, null),
    }, adres: Adresler.denemeDuzenle('bozuk'));
    await tester.enterText(
      find.byKey(const ValueKey('tyt_turkce_doğru')),
      '12',
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Değişiklikleri kaydet'));
    await tester.runAsync(() async {
      await tester.tap(find.text('Değişiklikleri kaydet'));
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await tester.pumpAndSettle();
    expect(depo.denemeBul('bozuk')!.toplamNet, 16);
  });

  testWidgets('okunamayan kayıt atlanır, silinmez, sayısı yazar', (
    tester,
  ) async {
    final saglam = kayit('Sağlam', 1, sayilar(10, 0));
    final (depo, db) = await ac(tester, {
      'a': saglam,
      'b': {...saglam}..remove('ad'),
      'c': {...saglam, 'tarih': 'dün'},
      'd': {...saglam, 'sablon': 5},
      'e': {
        ...saglam,
        'sablon': {...saglam['sablon']! as Map<String, Object?>}
          ..['yanlisKurali'] = -4,
      },
    }, adres: Adresler.gecmis);
    expect(find.text('Sağlam'), findsOneWidget);
    expect(find.text('4 kayıt okunamadı, silinmedi.'), findsOneWidget);
    expect(depo.seciliSinavinDenemeleri, hasLength(1));
    expect(await tester.runAsync(() => store.count(db)), 5);
  });
}
