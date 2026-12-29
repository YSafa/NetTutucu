import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:net_tutucu/modeller/deneme.dart';
import 'package:net_tutucu/modeller/sinav_sablonu.dart';
import 'package:net_tutucu/modeller/yedek.dart';
import 'package:net_tutucu/modeller/yukleme_plani.dart';
import 'package:net_tutucu/veri/depo.dart';
import 'package:net_tutucu/veri/veritabani.dart';
import 'package:sembast/sembast_io.dart';
import 'package:sembast/sembast_memory.dart';

import 'yardimci.dart';

// Yedek dosyasının biçimi, denetimi ve kayıtlarla birleştirilmesi.
void main() {
  final bugun = DateTime(2026, 12, 29);
  final denemeDeposu = stringMapStoreFactory.store('denemeler');
  final sinavDeposu = stringMapStoreFactory.store('sinavlar');

  /// Veritabanıyla birlikte açılan boş depo.
  Future<(Depo, Database)> depoAc() async {
    final db = await veritabaniniFabrikadanAc(newDatabaseFactoryMemory(), 'a');
    return (await Depo.ac(db), db);
  }

  /// Veritabanındaki bütün kayıtlar; değişiklik olup olmadığına bakmak için.
  Future<String> icerik(Database db) async => jsonEncode({
    for (final ad in ['denemeler', 'sinavlar', 'ayarlar', 'bekleyenYukleme'])
      ad: {
        for (final kayit in await StoreRef<String, Object?>(ad).find(db))
          kayit.key: kayit.value,
      },
  });

  Yedek oku(List<int> baytlar) => yedekOku(baytlar, bugun: bugun);
  Yedek metinOku(Object? icerik) => oku(utf8.encode(jsonEncode(icerik)));

  /// Yedeği yükler; [al] true ise farklı kayıtların hepsinde yedektekini alır.
  Future<YuklemePlani> yukle(Depo depo, Yedek yedek, {bool al = false}) async {
    final plan = await depo.yuklemePlani(yedek);
    await depo.yedekYukle(
      yedek,
      plan,
      alinacaklar: al
          ? {...plan.farkliDenemeler, ...plan.farkliSinavlar}
          : const {},
    );
    return plan;
  }

  final tyt1 = ornekDeneme(
    'Şığ Çöğüş İÜ 😀',
    kimlik: 'd1',
    yayin: 'Öğrenci Yayınları',
    sayilar: {'tyt_turkce': (30, 7), 'tyt_fizik': (4, 2)},
  );
  final okul1 = ornekDeneme(
    'Okul 1',
    kimlik: 'd2',
    dakika: 1,
    kopya: kendiSinavi,
    sayilar: {'d-fizik': (8, 2)},
  );

  /// İki deneme ve bir kendi sınavı olan cihazın yedeği.
  Future<Uint8List> ornekYedek() async {
    final (depo, _) = await depoAc();
    await depo.gorunenleriSec({'tyt'});
    await depo.sinavKaydet(kendiSinavi);
    await depo.denemeKaydet(tyt1);
    await depo.denemeKaydet(okul1);
    return (await depo.yedekHazirla()).baytlar;
  }

  Map<String, Object?> dosya({
    List<Object?> denemeler = const [],
    List<Object?> sinavlar = const [],
  }) => {
    'uygulama': 'net_tutucu',
    'bicim': 1,
    'tarih': '2026-12-29T09:00:00.000Z',
    'sinavlar': sinavlar,
    'denemeler': denemeler,
  };

  Map<String, Object?> denemeKaydi(Deneme deneme) => {
    'kimlik': deneme.kimlik,
    ...deneme.kaydaCevir(),
  };

  Map<String, Object?> sinavKaydi(SinavSablonu sinav) => {
    ...sinav.kaydaCevir(),
    'eklenmeZamani': '2026-12-01T10:00:00.000Z',
  };

  SinavSablonu sinav(String kimlik, String ad, {int kural = 4}) => SinavSablonu(
    kimlik: kimlik,
    ad: ad,
    yanlisKurali: kural,
    bolumler: kendiSinavi.bolumler,
  );

  group('dosya', () {
    test('adı alındığı günü taşır', () {
      expect(
        yedekDosyaAdi(DateTime(2026, 12, 29, 23, 59)),
        'net-tutucu-2026-12-29.json',
      );
      expect(yedekDosyaAdi(DateTime(2027, 1, 5)), 'net-tutucu-2027-01-05.json');
    });

    test('biçim sürümünü, tarihi, denemeleri ve sınavları içerir', () async {
      final icerik = jsonDecode(utf8.decode(await ornekYedek())) as Map;
      expect(icerik.keys, [
        'uygulama',
        'bicim',
        'tarih',
        'sinavlar',
        'denemeler',
      ]);
      expect(icerik['bicim'], 1);
      expect(DateTime.parse(icerik['tarih'] as String).isUtc, isTrue);
      expect(icerik['denemeler'], [denemeKaydi(tyt1), denemeKaydi(okul1)]);
      final kayitliSinav = (icerik['sinavlar'] as List).single as Map;
      expect(kayitliSinav['ad'], 'Okul Sınavı');
      expect(kayitliSinav['eklenmeZamani'], isA<String>());
    });

    // Bu metin DEĞİŞTİRİLMEZ: kullanıcıların elindeki 1. biçim yedekler ileride
    // de yüklenebilmeli.
    test('1. biçimdeki yedek okunur', () {
      const metin =
          '{"uygulama":"net_tutucu","bicim":1,'
          '"tarih":"2026-12-29T09:00:00.000Z","sinavlar":[{"kimlik":"k1",'
          '"ad":"Okul","yanlisKurali":3,"bolumler":[{"ad":"Fen","dersler":'
          '[{"kimlik":"f","ad":"Fizik","soruSayisi":10}]}],'
          '"eklenmeZamani":"2026-12-01T10:00:00.123456Z"}],"denemeler":['
          '{"kimlik":"d1","ad":"Işık 1","yayin":null,"tarih":"2026-12-20",'
          '"eklenmeZamani":"2026-12-20T09:00:00.000Z","sablon":{"kimlik":"k1",'
          '"ad":"Okul","yanlisKurali":3,"bolumler":[{"ad":"Fen","dersler":'
          '[{"kimlik":"f","ad":"Fizik","soruSayisi":10}]}]},'
          '"sonuclar":{"f":{"dogru":7,"yanlis":3}}}]}';
      final yedek = oku(utf8.encode(metin));
      expect(yedek.gecersizler, isEmpty);
      expect(yedek.sinavlar.single.sablon.ad, 'Okul');
      expect(yedek.denemeler.single.ad, 'Işık 1');
      expect(yedek.denemeler.single.toplamNet, 6);
    });

    test('okunamayan kayıt yedeğe girmez, sayısı söylenir', () async {
      final (depo, db) = await depoAc();
      await depo.denemeKaydet(tyt1);
      await denemeDeposu.record('bozuk').put(db, {'ad': 5});
      await sinavDeposu.record('bozuk').put(db, {'ad': 5});
      // Okunabilen ama Türkçe sayısı eksik deneme.
      final eksik = denemeKaydi(ornekDeneme('Eksik'));
      (eksik['sonuclar'] as Map).remove('tyt_turkce');
      await denemeDeposu.record('eksik').put(db, eksik);

      final hazir = await depo.yedekHazirla();
      expect(hazir.denemeSayisi, 2);
      expect(hazir.okunamayanSayisi, 2);
      expect(hazir.gecersizSayisi, 1);
      final yedek = oku(hazir.baytlar);
      expect(yedek.denemeler.single.kimlik, 'd1');
      expect(yedek.gecersizler.single.ad, 'Eksik');
      // Okunamayan kayıtlar silinmedi.
      expect(await denemeDeposu.count(db), 3);
      expect(await sinavDeposu.count(db), 1);
    });
  });

  group('yüklenemeyen dosya', () {
    Matcher hata(String parca) => throwsA(
      isA<YedekHatasi>().having((h) => h.mesaj, 'mesaj', contains(parca)),
    );
    const degil = 'yedeği değil', bozuk = 'bozuk', yeni = 'güncelle';

    test('başka dosyalar', () {
      expect(() => oku([]), hata(degil));
      expect(() => oku([0x89, 0x50, 0x4e, 0x47, 0xff]), hata(degil)); // resim
      expect(() => oku(utf8.encode('merhaba')), hata(degil));
      for (final icerik in [
        null,
        5,
        <Object>[],
        {'ad': 'x'},
      ]) {
        expect(() => metinOku(icerik), hata(degil));
      }
    });

    test('yarım kalmış yedek, nereden kesilirse kesilsin', () async {
      final baytlar = await ornekYedek();
      // Türkçe harfin ortasından kesilenler de bunların arasında.
      for (var uzunluk = 30; uzunluk < baytlar.length; uzunluk++) {
        expect(() => oku(baytlar.sublist(0, uzunluk)), hata(bozuk));
      }
    });

    test('bozuk biçim', () {
      for (final bicim in [null, '1', 0]) {
        expect(() => metinOku({...dosya(), 'bicim': bicim}), hata(bozuk));
      }
      for (final alan in ['denemeler', 'sinavlar']) {
        expect(() => metinOku({...dosya(), alan: null}), hata(bozuk));
        expect(() => metinOku(dosya()..remove(alan)), hata(bozuk));
      }
    });

    test('daha yeni biçim', () {
      expect(
        () => metinOku({'uygulama': 'net_tutucu', 'bicim': 2}),
        hata(yeni),
      );
    });
  });

  group('kayıt denetimi', () {
    /// tyt1'in bir alanı değiştirilmiş kaydı.
    Map<String, Object?> bozukDeneme(String alan, Object? deger) => {
      ...denemeKaydi(tyt1),
      alan: deger,
    };
    Map<String, Object?> turkce(Object? sonuc) => bozukDeneme('sonuclar', {
      ...tyt1.kaydaCevir()['sonuclar']! as Map,
      'tyt_turkce': sonuc,
    });
    Map<String, Object?> ders(Object? soru, {String ad = 'Fizik'}) => {
      'kimlik': 'f$ad',
      'ad': ad,
      'soruSayisi': soru,
    };
    Map<String, Object?> kopya(Map<String, Object?> degisen) =>
        bozukDeneme('sablon', {...kendiSinavi.kaydaCevir(), ...degisen});

    for (final (ad, kayit, neden) in <(String, Object?, String)>[
      ('kayıt değil', 5, 'okunamıyor'),
      ('kimlik yok', bozukDeneme('kimlik', null), 'kimliği yok'),
      ('ad boş', bozukDeneme('ad', '  '), 'adı yok'),
      ('yayın sayı', bozukDeneme('yayin', 5), 'yayın adı yok'),
      ('tarih yok', bozukDeneme('tarih', null), 'tarihi okunamıyor'),
      ('31 Şubat', bozukDeneme('tarih', '2026-02-31'), 'tarihi okunamıyor'),
      ('ileri tarih', bozukDeneme('tarih', '2026-12-30'), 'ileride'),
      ('çok eski tarih', bozukDeneme('tarih', '1999-12-31'), '2000'),
      ('eklenme', bozukDeneme('eklenmeZamani', 'dün'), 'eklenme zamanı'),
      ('sınav yok', bozukDeneme('sablon', null), 'sınav bilgisi yok'),
      ('sonuç yok', bozukDeneme('sonuclar', null), 'eksik'),
      ('ders eksik', turkce(null), 'Türkçe: doğru veya yanlış sayısı eksik'),
      ('sayı yazı', turkce({'dogru': '5', 'yanlis': 0}), 'eksik'),
      ('eksi sayı', turkce({'dogru': -1, 'yanlis': 0}), 'negatif'),
      ('sayı fazla', turkce({'dogru': 39, 'yanlis': 2}), '40 soruyu aşamaz'),
      ('eksi kural', kopya({'yanlisKurali': -4}), 'yanlış kuralı'),
      ('ders yok', kopya({'bolumler': <Object>[]}), 'dersi yok'),
      (
        'soru 0',
        kopya({
          'bolumler': [
            {
              'ad': 'Fen',
              'dersler': [ders(0)],
            },
          ],
        }),
        'soru sayısı',
      ),
      (
        'ders iki kez',
        kopya({
          'bolumler': [
            {
              'ad': 'Fen',
              'dersler': [ders(5), ders(5, ad: 'FİZİK')],
            },
          ],
        }),
        'iki kez',
      ),
    ]) {
      test('$ad: yüklenmez, nedeni yazılır, ötekiler yüklenir', () async {
        final yedek = metinOku(
          dosya(denemeler: [kayit, denemeKaydi(ornekDeneme('Sağlam'))]),
        );
        expect(yedek.gecersizler.single.neden, contains(neden));
        expect(yedek.gecersizler.single.sinavMi, isFalse);
        final (depo, db) = await depoAc();
        await yukle(depo, yedek);
        expect(await denemeDeposu.findKeys(db), ['Sağlam']);
      });
    }

    test('bugünün tarihi geçerlidir', () {
      final yedek = metinOku(
        dosya(denemeler: [bozukDeneme('tarih', '2026-12-29')]),
      );
      expect(yedek.denemeler, hasLength(1));
    });

    test('dosyada iki kez geçen kaydın ikincisi yüklenmez', () {
      final yedek = metinOku(
        dosya(denemeler: [denemeKaydi(tyt1), denemeKaydi(tyt1)]),
      );
      expect(yedek.denemeler, hasLength(1));
      expect(yedek.gecersizler.single.neden, contains('ikinci kez'));
    });

    test('geçersiz sınavlar', () {
      final yedek = metinOku(
        dosya(
          sinavlar: [
            {...sinavKaydi(kendiSinavi), 'ad': ''},
            {...sinavKaydi(kendiSinavi), 'yanlisKurali': 2},
            {...sinavKaydi(kendiSinavi), 'kimlik': 'tyt'},
            {...sinavKaydi(kendiSinavi), 'eklenmeZamani': null},
          ],
        ),
      );
      expect(yedek.sinavlar, isEmpty);
      expect(yedek.gecersizler, hasLength(4));
      expect(yedek.gecersizler.first.ad, 'Adsız sınav (1. sırada)');
      expect(yedek.gecersizler.every((kayit) => kayit.sinavMi), isTrue);
    });

    test('hazır sınavların hepsi denetimden geçer', () {
      final yedek = metinOku(
        dosya(
          denemeler: [
            for (final hazir in hazirSablonlar)
              denemeKaydi(ornekDeneme(hazir.ad, kopya: hazir)),
          ],
        ),
      );
      expect(yedek.gecersizler, isEmpty);
      expect(yedek.denemeler, hasLength(hazirSablonlar.length));
    });
  });

  group('birleştirme', () {
    test('boş uygulamaya yüklenir, tekrar açınca da aynıdır', () async {
      final (depo, db) = await depoAc();
      await depo.temaSec(TemaSecimi.koyu);
      final plan = await yukle(depo, oku(await ornekYedek()));
      expect(plan.yeniDenemeler, hasLength(2));
      expect(plan.yeniSinavlar, hasLength(1));

      for (final okunan in [depo, await Depo.ac(db)]) {
        expect(okunan.denemeBul('d1')!.kaydaCevir(), tyt1.kaydaCevir());
        expect(okunan.denemeBul('d2')!.kaydaCevir(), okul1.kaydaCevir());
        expect(
          okunan.kendiSinavlari.single.kaydaCevir(),
          kendiSinavi.kaydaCevir(),
        );
        expect(okunan.gorunenSinavlar.map((sinav) => sinav.kimlik), [
          'tyt',
          'kendi-1',
        ]);
        expect(okunan.tema, TemaSecimi.koyu);
        expect(okunan.sonYedek, isNull); // yüklemek yedek almak değildir
      }
    });

    test('aynı yedek ikinci kez yüklenince hiçbir şey değişmez', () async {
      final (depo, db) = await depoAc();
      final yedek = oku(await ornekYedek());
      await yukle(depo, yedek);
      final onceki = await icerik(db);

      final plan = await yukle(depo, yedek, al: true);
      expect(plan.yeniDenemeler, isEmpty);
      expect(plan.yeniSinavlar, isEmpty);
      expect(plan.farkliDenemeler, isEmpty);
      expect(plan.farkliSinavlar, isEmpty);
      expect((plan.ayniDenemeSayisi, plan.ayniSinavSayisi), (2, 1));
      expect(await icerik(db), onceki);
    });

    test('özet hesaplanınca hiçbir şey değişmez', () async {
      final (depo, db) = await depoAc();
      await depo.denemeKaydet(ornekDeneme('Eski', kimlik: 'd1'));
      final onceki = await icerik(db);
      await depo.yuklemePlani(oku(await ornekYedek()));
      expect(await icerik(db), onceki);
    });

    test('mevcut kayıtlar silinmez, gizli sınav görünür olur', () async {
      final (depo, _) = await depoAc();
      await depo.gorunenleriSec({'lgs'});
      final eski = ornekDeneme('Eski', kopya: sablon('lgs'));
      await depo.denemeKaydet(eski);
      await yukle(depo, oku(await ornekYedek()));
      expect(depo.denemeBul('Eski')!.kaydaCevir(), eski.kaydaCevir());
      expect(depo.gorunenSinavlar.map((sinav) => sinav.kimlik), [
        'tyt',
        'lgs',
        'kendi-1',
      ]);
      expect(depo.seciliSablon.kimlik, 'lgs');
    });

    test('içeriği farklı kayıt: varsayılan korur, istenirse alır', () async {
      final yedek = oku(await ornekYedek());
      for (final al in [false, true]) {
        final (depo, _) = await depoAc();
        final yerel = ornekDeneme('Bu cihazdaki', kimlik: 'd1');
        await depo.denemeKaydet(yerel);
        final plan = await yukle(depo, yedek, al: al);
        final farkli = plan.farkliDenemeler.single;
        expect(farkli.buCihazdaki!.ad, 'Bu cihazdaki');
        expect(denemeFarklari(farkli.buCihazdaki!, farkli.yedekteki), [
          'ad',
          'yayın',
          'doğru/yanlış sayıları',
        ]);
        expect(
          depo.denemeBul('d1')!.kaydaCevir(),
          (al ? tyt1 : yerel).kaydaCevir(),
        );
        expect(depo.denemeBul('d2'), isNotNull); // yeni olan yine eklendi
      }
    });

    test('okunamayan kaydın üstüne sormadan yazılmaz', () async {
      final (depo, db) = await depoAc();
      await denemeDeposu.record('d1').put(db, {'ad': 5});
      final yedek = oku(await ornekYedek());
      final plan = await yukle(depo, yedek);
      expect(plan.farkliDenemeler.single.buCihazdaki, isNull);
      expect(await denemeDeposu.record('d1').get(db), {'ad': 5});

      await yukle(depo, yedek, al: true);
      expect(depo.denemeBul('d1')!.ad, tyt1.ad);
      expect(depo.okunamayanSayisi, 0);
    });

    test('eklenme zamanının mikrosaniyesi fark sayılmaz', () async {
      Deneme deneme(int mikro) => Deneme(
        kimlik: 'd',
        ad: 'D',
        tarih: DateTime(2026, 12, 20),
        eklenmeZamani: DateTime.utc(2026, 12, 20, 9, 0, 0, 5, mikro),
        sablon: tyt1.sablon,
        sonuclar: tyt1.sonuclar,
      );
      expect(denemeFarklari(deneme(0), deneme(456)), isEmpty);
    });

    test('özetten sonra kayıtlar değiştiyse yüklenmez', () async {
      final (depo, db) = await depoAc();
      final yedek = oku(await ornekYedek());
      final plan = await depo.yuklemePlani(yedek);
      // Başka sekmede aynı kimlikli deneme değişmiş gibi.
      await denemeDeposu
          .record('d1')
          .put(db, ornekDeneme('Araya giren').kaydaCevir());
      final onceki = await icerik(db);
      await expectLater(depo.yedekYukle(yedek, plan), throwsStateError);
      expect(await icerik(db), onceki);
    });
  });

  group('kendi sınavları', () {
    test(
      'aynı adlı başka sınavın üstüne yazılmaz, " (yedek)" eklenir',
      () async {
        final (depo, db) = await depoAc();
        await depo.gorunenleriSec({'tyt'});
        await depo.sinavKaydet(sinav('yerel', 'OKUL  sınavı'));
        final yedek = oku(await ornekYedek());
        final plan = await yukle(depo, yedek);
        expect(plan.adiDegisenler, ['Okul Sınavı (yedek)']);
        expect(depo.kendiSinavlari.map((sinav) => (sinav.kimlik, sinav.ad)), [
          ('yerel', 'OKUL  sınavı'),
          ('kendi-1', 'Okul Sınavı (yedek)'),
        ]);
        // Deneme kendi sınavını bulur, içindeki kopya değişmez.
        expect(depo.denemeSayisi(kendiSinavi), 1);
        expect(depo.denemeBul('d2')!.kaydaCevir(), okul1.kaydaCevir());

        // Aynı yedek yeniden: ad farkı bizim eklediğimiz ek, sorulmaz.
        final onceki = await icerik(db);
        final ikinci = await yukle(depo, yedek, al: true);
        expect(ikinci.ayniSinavSayisi, 1);
        expect(await icerik(db), onceki);

        // Bu cihazın yedeği ilk cihaza dönünce de sorulmaz.
        final (ilk, _) = await depoAc();
        await yukle(ilk, yedek);
        final donen = await ilk.yuklemePlani(
          oku((await depo.yedekHazirla()).baytlar),
        );
        expect(donen.farkliSinavlar, isEmpty);
        expect(donen.yeniSinavlar.single.sablon.ad, 'OKUL  sınavı (yedek)');
      },
    );

    test('hazır sınavla ve "(yedek)" adıyla da çakışmaz', () async {
      final (depo, _) = await depoAc();
      await depo.sinavKaydet(sinav('a', 'Okul'));
      await depo.sinavKaydet(sinav('b', 'Okul (yedek)'));
      final yedek = metinOku(
        dosya(
          sinavlar: [
            sinavKaydi(sinav('c', 'okul')),
            sinavKaydi(sinav('d', 'tyt')),
          ],
        ),
      );
      final plan = await yukle(depo, yedek);
      expect(plan.adiDegisenler, ['okul (yedek 2)', 'tyt (yedek)']);
    });

    test('farklı sınav: varsayılan korur, istenirse alır', () async {
      final yedek = metinOku(
        dosya(sinavlar: [sinavKaydi(sinav('kendi-1', 'Yeni ad', kural: 3))]),
      );
      for (final al in [false, true]) {
        final (depo, _) = await depoAc();
        await depo.gorunenleriSec({'tyt'});
        await depo.sinavKaydet(kendiSinavi);
        await depo.denemeKaydet(okul1);
        final plan = await yukle(depo, yedek, al: al);
        final farkli = plan.farkliSinavlar.single;
        expect(
          sinavFarklari(farkli.buCihazdaki!.sablon, farkli.yedekteki.sablon),
          ['ad', 'yanlış kuralı'],
        );
        expect(depo.kendiSinavlari.single.ad, al ? 'Yeni ad' : 'Okul Sınavı');
        // Kayıtlı denemenin kopyası ve neti değişmez.
        expect(depo.denemeBul('d2')!.toplamNet, 7.5);
      }
    });

    test('sınavı geçersiz olan deneme, sınavını kopyasından getirir', () async {
      final (depo, db) = await depoAc();
      final yedek = metinOku(
        dosya(
          denemeler: [denemeKaydi(okul1)],
          sinavlar: [
            {...sinavKaydi(kendiSinavi), 'yanlisKurali': 9},
          ],
        ),
      );
      final plan = await yukle(depo, yedek);
      expect(yedek.gecersizler, hasLength(1));
      expect(plan.yeniSinavlar.single.sablon.ad, 'Okul Sınavı');
      expect(depo.gorunenSinavlar.single.kimlik, 'kendi-1');
      expect(await sinavDeposu.count(db), 1);
    });
  });

  test('son yedek tarihi saklanır', () async {
    final (depo, db) = await depoAc();
    expect(depo.sonYedek, isNull);
    final zaman = DateTime(2026, 12, 29, 1, 30);
    await depo.yedekAlindi(zaman);
    expect((await Depo.ac(db)).sonYedek!.isAtSameMomentAs(zaman), isTrue);
  });

  test('yükleme nerede kesilirse kesilsin ya hepsi ya hiçbiri', () async {
    final klasor = await Directory.systemTemp.createTemp('net_tutucu');
    addTearDown(() => klasor.delete(recursive: true));
    final dosya = File('${klasor.path}/a.db');
    final yedek = oku(await ornekYedek());

    // Bu cihazda d1 farklı; yedekteki alınacak.
    var db = await veritabaniniFabrikadanAc(databaseFactoryIo, dosya.path);
    final depo = await Depo.ac(db);
    await depo.gorunenleriSec({'lgs'});
    await depo.denemeKaydet(ornekDeneme('Eski', kimlik: 'd1'));
    await depo.denemeKaydet(ornekDeneme('Başka', kopya: sablon('lgs')));
    final eskiHal = await icerik(db);
    final eskiUzunluk = await dosya.length();
    await yukle(depo, yedek, al: true);
    final yeniHal = await icerik(db);
    await db.close();
    final baytlar = await dosya.readAsBytes();
    expect(baytlar.length, greaterThan(eskiUzunluk));

    // Uygulama yazma sırasında kapanmış gibi: dosyanın yalnızca başı var.
    final gorulenler = <String>{};
    // Her satırın başı, ortası ve sonunun iki yanı denenir.
    final kesimler = <int>{eskiUzunluk, baytlar.length};
    var satirBasi = eskiUzunluk;
    for (var i = eskiUzunluk; i < baytlar.length; i++) {
      if (baytlar[i] != 10) continue;
      kesimler.addAll([satirBasi + 1, (satirBasi + i) ~/ 2, i - 1, i, i + 1]);
      satirBasi = i + 1;
    }
    expect(kesimler.length, greaterThan(20));
    for (final uzunluk in kesimler) {
      final yarim = File('${klasor.path}/$uzunluk.db');
      await yarim.writeAsBytes(baytlar.sublist(0, uzunluk));
      db = await veritabaniniFabrikadanAc(databaseFactoryIo, yarim.path);
      await Depo.ac(db);
      final hal = await icerik(db);
      expect(hal, anyOf(eskiHal, yeniHal), reason: '$uzunluk bayt');
      gorulenler.add(hal);
      await db.close();
    }
    expect(gorulenler, {eskiHal, yeniHal});
  });
}
