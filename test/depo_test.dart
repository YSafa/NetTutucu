import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:net_tutucu/modeller/deneme.dart';
import 'package:net_tutucu/modeller/net_hesabi.dart';
import 'package:net_tutucu/modeller/sinav_sablonu.dart';
import 'package:net_tutucu/veri/depo.dart';
import 'package:net_tutucu/veri/kimlik.dart';
import 'package:net_tutucu/veri/veritabani.dart';
import 'package:sembast/sembast_io.dart';
import 'package:sembast/sembast_memory.dart';

import 'yardimci.dart';

SinavSablonu sablon(String kimlik) =>
    hazirSablonlar.firstWhere((sablon) => sablon.kimlik == kimlik);

/// Her dersi aynı doğru/yanlışla doldurulmuş deneme.
Deneme deneme(
  String ad, {
  String sinav = 'tyt',
  DateTime? tarih,
  DateTime? eklenme,
  int dogru = 3,
  int yanlis = 1,
}) => Deneme(
  kimlik: yeniKimlik(),
  ad: ad,
  tarih: tarih ?? DateTime(2026, 12, 29),
  eklenmeZamani: eklenme ?? DateTime.utc(2026, 12, 29, 12),
  sablon: sablon(sinav),
  sonuclar: [
    for (final ders in sablon(sinav).dersler)
      DersSonucu(ders, dogru: dogru, yanlis: yanlis),
  ],
);

List<String> adlar(Depo depo) => [
  for (final deneme in depo.seciliSinavinDenemeleri) deneme.ad,
];

void main() {
  group('kimlik', () {
    test('UUID biçiminde ve her seferinde farklı', () {
      final kimlikler = {for (var i = 0; i < 10000; i++) yeniKimlik()};
      expect(kimlikler, hasLength(10000));

      final uuid = RegExp(
        r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
      );
      expect(kimlikler.every(uuid.hasMatch), isTrue);
    });

    test('iki ayrı depodaki kayıtların kimlikleri çakışmaz', () async {
      // Telefon ve web: ikisinin de ilk kaydı aynı kimliği almamalı.
      final telefon = await bosDepo();
      final web = await bosDepo();
      await telefon.denemeKaydet(deneme('Telefon'));
      await web.denemeKaydet(deneme('Web'));
      expect(
        telefon.seciliSinavinDenemeleri.single.kimlik,
        isNot(web.seciliSinavinDenemeleri.single.kimlik),
      );
    });
  });

  group('tarih', () {
    test('saatsiz, yalnızca gün olarak saklanır', () {
      // Gece yarısına yakın saatler UTC'ye çevrilince gün değiştirebilirdi.
      for (final saat in [0, 1, 12, 23]) {
        final kayit = deneme(
          'A',
          tarih: DateTime(2026, 12, 29, saat, 59),
        ).kaydaCevir();
        expect(kayit['tarih'], '2026-12-29');
      }
    });

    test('kayıttan okununca aynı gün gelir', () {
      final ilk = deneme('A', tarih: DateTime(2026, 3, 29, 23, 30));
      final okunan = Deneme.kayittan(ilk.kimlik, ilk.kaydaCevir());
      expect(
        (okunan.tarih.year, okunan.tarih.month, okunan.tarih.day),
        (2026, 3, 29),
      );
      expect(okunan.kaydaCevir(), ilk.kaydaCevir());
    });
  });

  group('sıralama', () {
    test('aynı günkü denemeler eklenme zamanına göre sıralanır', () async {
      final fabrika = newDatabaseFactoryMemory();
      var db = await veritabaniniFabrikadanAc(fabrika, 'a');
      var depo = await Depo.ac(db);

      // Eklenme zamanları bilerek karışık sırada kaydediliyor.
      for (final (ad, dakika) in [
        ('ikinci', 20),
        ('üçüncü', 30),
        ('ilk', 10),
      ]) {
        await depo.denemeKaydet(
          deneme(ad, eklenme: DateTime.utc(2026, 12, 29, 9, dakika)),
        );
      }
      expect(adlar(depo), ['ilk', 'ikinci', 'üçüncü']);

      // Kapatıp açınca da aynı sıra.
      await db.close();
      db = await veritabaniniFabrikadanAc(fabrika, 'a');
      depo = await Depo.ac(db);
      expect(adlar(depo), ['ilk', 'ikinci', 'üçüncü']);
    });

    test('deneme tarihi, eklenme zamanından önce gelir', () async {
      final depo = await bosDepo();
      await depo.denemeKaydet(
        deneme('yeni', eklenme: DateTime.utc(2026, 12, 29, 9)),
      );
      // Geçmiş tarihli deneme sonradan eklendi.
      await depo.denemeKaydet(
        deneme(
          'eski',
          tarih: DateTime(2026, 12, 1),
          eklenme: DateTime.utc(2026, 12, 29, 10),
        ),
      );
      expect(adlar(depo), ['eski', 'yeni']);
    });
  });

  group('kalıcı kayıt', () {
    test('dosyaya yazılan deneme ve seçili sınav yeniden okunur', () async {
      final klasor = await Directory.systemTemp.createTemp('net_tutucu_test');
      addTearDown(() => klasor.delete(recursive: true));
      final yol = '${klasor.path}/$veritabaniAdi.db';

      var db = await veritabaniniFabrikadanAc(databaseFactoryIo, yol);
      var depo = await Depo.ac(db);
      expect(depo.seciliSablon.kimlik, 'tyt'); // ilk açılış
      await depo.sinavSec(sablon('lgs'));
      final eklenen = deneme('LGS 1', sinav: 'lgs');
      await depo.denemeKaydet(eklenen);
      await db.close();

      db = await veritabaniniFabrikadanAc(databaseFactoryIo, yol);
      depo = await Depo.ac(db);
      expect(depo.seciliSablon.kimlik, 'lgs');
      final okunan = depo.seciliSinavinDenemeleri.single;
      expect(okunan.kimlik, eklenen.kimlik);
      expect(okunan.kaydaCevir(), eklenen.kaydaCevir());
      // 6 ders × (3 doğru − 1/3): yuvarlanmadan 16.
      expect(okunan.toplamNet, 16);
      await db.close();
    });

    test('yalnızca seçili sınavın denemeleri verilir', () async {
      final depo = await bosDepo();
      await depo.denemeKaydet(deneme('TYT 1'));
      await depo.denemeKaydet(deneme('YDS 1', sinav: 'yds'));
      expect(adlar(depo), ['TYT 1']);
      await depo.sinavSec(sablon('yds'));
      expect(adlar(depo), ['YDS 1']);
    });

    test('daha yeni sürümle yazılmış veritabanı açılmaz, bozulmaz', () async {
      final fabrika = newDatabaseFactoryMemory();
      final yeni = await fabrika.openDatabase(
        'a',
        version: veritabaniSurumu + 1,
      );
      await yeni.close();
      await expectLater(
        veritabaniniFabrikadanAc(fabrika, 'a'),
        throwsStateError,
      );
      final sonra = await fabrika.openDatabase('a');
      expect(sonra.version, veritabaniSurumu + 1);
    });

    // Bu kayıt sürüm 1'in biçimidir ve DEĞİŞTİRİLMEZ. Test kırılırsa
    // kullanıcıların eski kayıtları da okunamıyor demektir: sürümü artırıp
    // veritabani.dart içinde eski kaydı yeni biçime çevir.
    test('sürüm 1 kaydı okunur; net kendi şablon kopyasından gelir', () async {
      final fabrika = newDatabaseFactoryMemory();
      final eski = await fabrika.openDatabase('a', version: 1);
      await stringMapStoreFactory
          .store('denemeler')
          .record('3f2b8c1e-5d7a-4e90-a1b2-c3d4e5f60718')
          .put(eski, {
            'ad': 'Eski deneme',
            'yayin': null,
            'tarih': '2026-12-29',
            'eklenmeZamani': '2026-12-29T09:00:00.000Z',
            'sablon': {
              'kimlik': 'tyt',
              'ad': 'TYT',
              // Hazır TYT'den farklı kural ve soru sayısı: kopya kullanılmalı.
              'yanlisKurali': 3,
              'bolumler': [
                {
                  'ad': 'Türkçe',
                  'dersler': [
                    {'kimlik': 'tyt_turkce', 'ad': 'Türkçe', 'soruSayisi': 50},
                  ],
                },
              ],
            },
            'sonuclar': {
              'tyt_turkce': {'dogru': 45, 'yanlis': 3},
            },
          });
      await eski.close();

      final depo = await Depo.ac(await veritabaniniFabrikadanAc(fabrika, 'a'));
      final okunan = depo.seciliSinavinDenemeleri.single;
      expect(okunan.ad, 'Eski deneme');
      expect(okunan.yayin, isNull);
      expect(okunan.toplamNet, 44);
    });
  });

  group('sürüm 1 veritabanı', () {
    Map<String, Object?> eskiKayit(String ad, String sinav, String ders) => {
      'ad': ad,
      'yayin': 'Yayın',
      'tarih': '2026-12-28',
      'eklenmeZamani': '2026-12-28T09:00:00.000Z',
      'sablon': {
        'kimlik': sinav,
        'ad': sinav.toUpperCase(),
        'yanlisKurali': 3,
        'bolumler': [
          {
            'ad': 'Ders',
            'dersler': [
              {'kimlik': ders, 'ad': 'Ders', 'soruSayisi': 40},
            ],
          },
        ],
      },
      'sonuclar': {
        ders: {'dogru': 20, 'yanlis': 6},
      },
    };
    final denemeler = stringMapStoreFactory.store('denemeler');
    final ayarlar = StoreRef<String, Object>('ayarlar');

    test('dosyadan açılır: kayıtlar aynı kalır, denemesi olan sınavlar '
        'seçili sayılır', () async {
      final klasor = await Directory.systemTemp.createTemp('net_tutucu_test');
      addTearDown(() => klasor.delete(recursive: true));
      final yol = '${klasor.path}/$veritabaniAdi.db';
      final kayitlar = {
        'a': eskiKayit('TYT 1', 'tyt', 'tyt_turkce'),
        'b': eskiKayit('LGS 1', 'lgs', 'lgs_turkce'),
        'bozuk': <String, Object?>{'ad': 'Yarım'},
      };
      final eski = await databaseFactoryIo.openDatabase(yol, version: 1);
      for (final MapEntry(key: kimlik, value: kayit) in kayitlar.entries) {
        await denemeler.record(kimlik).put(eski, kayit);
      }
      // Seçili sınavın denemesi yok; seçili sayılmaz.
      await ayarlar.record('seciliSinav').put(eski, 'kpss');
      await eski.close();

      // İkinci açılış da aynı sonucu vermeli.
      for (var acilis = 0; acilis < 2; acilis++) {
        final db = await veritabaniniFabrikadanAc(databaseFactoryIo, yol);
        final depo = await Depo.ac(db);
        expect(db.version, veritabaniSurumu);
        expect(depo.ilkAcilis, isFalse);
        expect(depo.gorunenSinavlar.map((s) => s.kimlik), ['tyt', 'lgs']);
        expect(depo.seciliSablon.kimlik, 'tyt');
        expect(depo.seciliSinavinDenemeleri.single.toplamNet, 18);
        expect(depo.okunamayanSayisi, 1);
        expect(depo.tema, TemaSecimi.cihaz);
        // Kayıtlar, bozuk olan dahil, harfi harfine duruyor.
        expect({
          for (final kayit in await denemeler.find(db)) kayit.key: kayit.value,
        }, kayitlar);
        await db.close();
      }
    });

    test('denemesi yoksa ilk açılış ekranı gelir', () async {
      final fabrika = newDatabaseFactoryMemory();
      final eski = await fabrika.openDatabase('a', version: 1);
      await ayarlar.record('seciliSinav').put(eski, 'lgs');
      await eski.close();
      final depo = await Depo.ac(await veritabaniniFabrikadanAc(fabrika, 'a'));
      expect(depo.ilkAcilis, isTrue);
    });

    test('denemeler silinse de seçim kalır', () async {
      final fabrika = newDatabaseFactoryMemory();
      final eski = await fabrika.openDatabase('a', version: 1);
      await denemeler
          .record('a')
          .put(eski, eskiKayit('LGS 1', 'lgs', 'lgs_turkce'));
      await eski.close();
      var db = await veritabaniniFabrikadanAc(fabrika, 'a');
      var depo = await Depo.ac(db);
      await depo.denemeSil(depo.seciliSinavinDenemeleri.single);
      await db.close();
      db = await veritabaniniFabrikadanAc(fabrika, 'a');
      depo = await Depo.ac(db);
      expect(depo.gorunenSinavlar.single.kimlik, 'lgs');
    });
  });

  group('kendi sınavı ve ayarlar', () {
    late DatabaseFactory fabrika;
    late Database db;
    Future<Depo> ac() async {
      db = await veritabaniniFabrikadanAc(fabrika, 'a');
      return Depo.ac(db);
    }

    Future<Depo> yenidenAc() async {
      await db.close();
      return ac();
    }

    setUp(() => fabrika = newDatabaseFactoryMemory());

    test('sınav, seçim ve tema kalıcı; sınavlar eklenme sırasında', () async {
      var depo = await ac();
      await depo.gorunenleriSec({'yds', 'lgs'});
      expect(depo.seciliSablon.kimlik, 'lgs'); // görünenlerin ilki
      for (final kimlik in ['z', 'b', 'a']) {
        await depo.sinavKaydet(
          SinavSablonu(
            kimlik: kimlik,
            ad: 'Sınav $kimlik',
            yanlisKurali: 3,
            bolumler: kendiSinavi.bolumler,
          ),
        );
        await Future<void>.delayed(const Duration(milliseconds: 2));
      }
      expect(depo.seciliSablon.kimlik, 'a'); // son eklenen seçilir
      await depo.temaSec(TemaSecimi.koyu);

      depo = await yenidenAc();
      expect(depo.kendiSinavlari.map((s) => s.kimlik), ['z', 'b', 'a']);
      expect(depo.gorunenSinavlar.map((s) => s.kimlik), [
        'lgs',
        'yds',
        'z',
        'b',
        'a',
      ]);
      expect(depo.seciliSablon.kimlik, 'a');
      expect(depo.seciliSablon.yanlisKurali, 3);
      expect(depo.tema, TemaSecimi.koyu);

      // Düzenlenen sınav listedeki yerini korur.
      await depo.sinavKaydet(
        const SinavSablonu(
          kimlik: 'z',
          ad: 'Yeni ad',
          yanlisKurali: 0,
          bolumler: [],
        ),
      );
      depo = await yenidenAc();
      expect(depo.kendiSinavlari.first.ad, 'Yeni ad');
    });

    test('seçili sınav gizlenince görünenlerin ilki seçilir', () async {
      final depo = await ac();
      await depo.gorunenleriSec({'tyt', 'lgs', 'yds'});
      await depo.sinavSec(sablon('tyt'));
      await depo.gorunenleriSec({'lgs', 'yds'});
      expect(depo.seciliSablon.kimlik, 'lgs');
      await expectLater(depo.gorunenleriSec({}), throwsArgumentError);
      expect(depo.ilkAcilis, isFalse);
    });

    test(
      'sınav düzenlenince eski denemenin neti ve kopyası değişmez',
      () async {
        var depo = await ac();
        await depo.gorunenleriSec({'tyt'});
        await depo.sinavKaydet(kendiSinavi);
        final eski = ornekDeneme(
          'Eski',
          kopya: kendiSinavi,
          sayilar: {'d-fizik': (8, 2), 'd-mat': (15, 4)},
        );
        await depo.denemeKaydet(eski);
        final kayit = eski.kaydaCevir();

        await depo.sinavKaydet(
          const SinavSablonu(
            kimlik: 'kendi-1',
            ad: 'Başka ad',
            yanlisKurali: 0,
            bolumler: [
              Bolum('Fizik', [Ders('d-fizik', 'Fizik 2', 5)]),
            ],
          ),
        );
        depo = await yenidenAc();
        expect(depo.seciliSablon.ad, 'Başka ad');
        final okunan = depo.seciliSinavinDenemeleri.single;
        expect(okunan.kaydaCevir(), kayit);
        expect(okunan.toplamNet, 21.5);
      },
    );

    test('denemesi olan sınav silinmez, olmayan silinir', () async {
      var depo = await ac();
      await depo.gorunenleriSec({'tyt'});
      await depo.sinavKaydet(kendiSinavi);
      final deneme = ornekDeneme('D', kopya: kendiSinavi);
      await depo.denemeKaydet(deneme);
      expect(await depo.sinavSil(kendiSinavi), isFalse);
      expect(depo.kendiSinavlari, hasLength(1));

      await depo.denemeSil(deneme);
      expect(await depo.sinavSil(kendiSinavi), isTrue);
      expect(depo.seciliSablon.kimlik, 'tyt');
      depo = await yenidenAc();
      expect(depo.kendiSinavlari, isEmpty);
      expect(depo.gorunenSinavlar.single.kimlik, 'tyt');
    });

    test('okunamayan denemesi olan sınav da silinmez', () async {
      var depo = await ac();
      await depo.gorunenleriSec({'tyt'});
      await depo.sinavKaydet(kendiSinavi);
      await stringMapStoreFactory.store('denemeler').record('bozuk').put(db, {
        'sablon': kendiSinavi.kaydaCevir(),
      });
      depo = await yenidenAc();
      expect(depo.denemeSayisi(kendiSinavi), 0);
      expect(depo.okunamayanSayisi, 1);
      expect(await depo.sinavSil(kendiSinavi), isFalse);
    });

    test('görünen tek sınav silinemez', () async {
      final depo = await ac();
      await depo.gorunenleriSec({'tyt'});
      await depo.sinavKaydet(kendiSinavi);
      await depo.gorunenleriSec({'kendi-1'});
      await expectLater(depo.sinavSil(kendiSinavi), throwsStateError);
      expect((await yenidenAc()).kendiSinavlari, hasLength(1));
    });

    test(
      'sınav kaydı bozulursa sınav denemedeki kopyadan geri gelir',
      () async {
        var depo = await ac();
        await depo.gorunenleriSec({'tyt'});
        await depo.sinavKaydet(kendiSinavi);
        await depo.denemeKaydet(ornekDeneme('D', kopya: kendiSinavi));
        await stringMapStoreFactory.store('sinavlar').record('kendi-1').put(
          db,
          {'ad': 5},
        );
        depo = await yenidenAc();
        expect(depo.kendiSinavlari.single.ad, 'Okul Sınavı');
        expect(depo.seciliSablon.kimlik, 'kendi-1');
        expect(adlar(depo), ['D']);
      },
    );
  });
}
