import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:net_tutucu/modeller/deneme.dart';
import 'package:net_tutucu/modeller/sinav_sablonu.dart';
import 'package:net_tutucu/modeller/yedek.dart';
import 'package:net_tutucu/uygulama.dart';
import 'package:net_tutucu/veri/depo.dart';
import 'package:net_tutucu/veri/dosya_islemleri.dart';
import 'package:net_tutucu/veri/veritabani.dart';
import 'package:sembast/sembast_memory.dart' hide Finder;

import 'yardimci.dart';

/// Dosya penceresi açmadan verilen dosyayı "seçen" ve kaydedileni saklayan
/// sahte dosya işlemleri.
class SahteDosya extends DosyaIslemleri {
  SahteDosya({this.secilecek, this.vazgec = false, this.paylasilabilir = true});

  Uint8List? secilecek;
  bool vazgec;
  @override
  final bool paylasilabilir;
  final kaydedilenler = <(String, String, Uint8List)>[];

  bool _al(String yol, String ad, Uint8List baytlar) {
    if (!vazgec) kaydedilenler.add((yol, ad, baytlar));
    return !vazgec;
  }

  @override
  Future<bool> kaydet(String ad, Uint8List baytlar) async =>
      _al('kaydet', ad, baytlar);
  @override
  Future<bool> paylas(String ad, Uint8List baytlar) async =>
      _al('paylaş', ad, baytlar);
  @override
  Future<Uint8List?> sec({required int enBuyuk}) async => secilecek;
}

// Ayarlar'daki Yedek kartı, yükleme özeti ve ilk açılıştan geri yükleme.
void main() {
  const telefon = Size(360, 740);

  SahteDosya sahte({
    Uint8List? secilecek,
    bool vazgec = false,
    bool paylasilabilir = true,
  }) {
    final dosya = SahteDosya(
      secilecek: secilecek,
      vazgec: vazgec,
      paylasilabilir: paylasilabilir,
    );
    dosyaIslemleri = dosya;
    addTearDown(() => dosyaIslemleri = const DosyaIslemleri());
    return dosya;
  }

  Uint8List yedek(
    List<Deneme> denemeler, {
    List<SinavSablonu> sinavlar = const [],
  }) => yedekYaz(
    zaman: DateTime(2026, 12, 29),
    denemeler: denemeler,
    sinavlar: [
      for (final sinav in sinavlar)
        (sablon: sinav, eklenmeZamani: DateTime.utc(2026, 12)),
    ],
  );

  final ozet = find.text('Yedek yüklensin mi?');

  testWidgets('yedek kaydedilir, son yedek tarihi görünür', (tester) async {
    final dosya = sahte();
    final depo = await uygulamayiAc(
      tester,
      telefon,
      adres: Adresler.ayarlar,
      denemeler: [ornekDeneme('Şığ 1')],
      kendiSinavlari: [kendiSinavi],
    );
    expect(find.text('Bu cihazda henüz yedek almadın.'), findsOneWidget);

    await dokunVeYaz(tester, find.text('Yedeği kaydet'));
    final (yol, ad, baytlar) = dosya.kaydedilenler.single;
    expect(yol, 'kaydet');
    expect(ad, yedekDosyaAdi(DateTime.now()));
    expect(
      (jsonDecode(utf8.decode(baytlar)) as Map)['denemeler'],
      hasLength(1),
    );
    expect(find.text('Yedek alındı: 1 deneme, 1 sınav.'), findsOneWidget);
    expect(depo.sonYedek, isNotNull);
    expect(find.textContaining('Son yedek: '), findsOneWidget);

    await dokunVeYaz(tester, find.text('Yedeği paylaş'));
    expect(dosya.kaydedilenler.last.$1, 'paylaş');
  });

  testWidgets('vazgeçilirse son yedek tarihi değişmez', (tester) async {
    sahte(vazgec: true);
    final depo = await uygulamayiAc(tester, telefon, adres: Adresler.ayarlar);
    await dokunVeYaz(tester, find.text('Yedeği kaydet'));
    await dokunVeYaz(tester, find.text('Yedeği paylaş'));
    expect(depo.sonYedek, isNull);
    expect(find.textContaining('Yedek alındı'), findsNothing);
  });

  testWidgets('web\'de yalnızca indirilir', (tester) async {
    sahte(paylasilabilir: false);
    await uygulamayiAc(tester, telefon, adres: Adresler.ayarlar);
    expect(find.text('Yedek indir'), findsOneWidget);
    expect(find.text('Yedeği paylaş'), findsNothing);
    await dokunVeYaz(tester, find.text('Yedek indir'));
    expect(find.textContaining('Yedek indiriliyor: '), findsOneWidget);
  });

  testWidgets('okunamayan kayıt varsa sayısı söylenir', (tester) async {
    sahte();
    final depo = (await tester.runAsync(() async {
      final db = await veritabaniniFabrikadanAc(
        newDatabaseFactoryMemory(),
        'a',
      );
      await stringMapStoreFactory.store('denemeler').record('x').put(db, {
        'ad': 5,
      });
      return Depo.ac(db);
    }))!;
    await tester.runAsync(() => depo.gorunenleriSec({'tyt'}));
    tester.platformDispatcher.defaultRouteNameTestValue = Adresler.ayarlar;
    addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
    await tester.pumpWidget(NetTutucuUygulamasi(depo: depo));
    await tester.pumpAndSettle();
    expect(find.textContaining('1 kayıt okunamıyor'), findsOneWidget);
    await dokunVeYaz(tester, find.text('Yedeği kaydet'));
    expect(find.text('Yedekte eksik var'), findsOneWidget);
    expect(
      find.textContaining('1 kayıt okunamadığı için yedeğe girmedi'),
      findsOneWidget,
    );
  });

  testWidgets('ilk açılışta yedekten devam edilir', (tester) async {
    sahte(
      secilecek: yedek(
        [ornekDeneme('Okul 1', kopya: kendiSinavi)],
        sinavlar: [kendiSinavi],
      ),
    );
    final depo = await uygulamayiAc(tester, telefon, ilkAcilis: true);
    await dokunVeYaz(tester, find.text('Yedekten geri yükle'));
    expect(ozet, findsOneWidget);
    expect(find.text('Yeni: 1 deneme, 1 sınav (eklenecek)'), findsOneWidget);
    expect(depo.ilkAcilis, isTrue); // onaydan önce hiçbir şey yazılmaz

    await dokunVeYaz(tester, find.text('Yükle'));
    expect(depo.ilkAcilis, isFalse);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Son deneme'), findsOneWidget);
    expect(depo.seciliSablon.ad, 'Okul Sınavı');
  });

  testWidgets('özet: yeni, aynı, farklı, geçersiz; vazgeçince değişmez', (
    tester,
  ) async {
    sahte(
      secilecek: yedek([
        ornekDeneme('Yeni'),
        ornekDeneme('Aynı'),
        ornekDeneme('Yedekteki', kimlik: 'f', sayilar: {'tyt_turkce': (9, 0)}),
        ornekDeneme('Hatalı', sayilar: {'tyt_turkce': (40, 1)}),
      ]),
    );
    final depo = await uygulamayiAc(
      tester,
      telefon,
      adres: Adresler.ayarlar,
      denemeler: [
        ornekDeneme('Aynı'),
        ornekDeneme('Cihazdaki', kimlik: 'f'),
      ],
    );
    await dokunVeYaz(tester, find.text('Geri yükle'));
    for (final satir in [
      'Yeni: 1 deneme (eklenecek)',
      'Aynı: 1 deneme (atlanacak)',
      'Farklı: 1 deneme (aşağıdan seç)',
      'Geçersiz: 1 deneme (yüklenmeyecek)',
      'Farkı: ad, doğru/yanlış sayıları',
      '• Hatalı: Türkçe: doğru ve yanlış toplamı 40 soruyu aşamaz.',
    ]) {
      expect(find.text(satir), findsOneWidget, reason: satir);
    }
    await dokunVeYaz(tester, find.text('Vazgeç'));
    expect(depo.denemeBul('Yeni'), isNull);

    // Varsayılan: bu cihazdaki kalır.
    await dokunVeYaz(tester, find.text('Geri yükle'));
    await dokunVeYaz(tester, find.text('Yükle'));
    expect(depo.denemeBul('Yeni'), isNotNull);
    expect(depo.denemeBul('Hatalı'), isNull);
    expect(depo.denemeBul('f')!.ad, 'Cihazdaki');

    // Artık yalnızca farklı olan var; seçim yapılmadan yüklenecek şey yok.
    await dokunVeYaz(tester, find.text('Geri yükle'));
    final yukle = find.widgetWithText(TextButton, 'Yükle');
    expect(tester.widget<TextButton>(yukle).enabled, isFalse);
    await dokun(tester, find.text('Yedektekini al'));
    await dokunVeYaz(tester, yukle);
    expect(depo.denemeBul('f')!.ad, 'Yedekteki');
    expect(find.text('1 kayıt yedektekiyle değişti.'), findsOneWidget);

    // Her şey aynı: yalnızca kapatılabilir.
    await tester.pump(const Duration(seconds: 6)); // mesaj düğmeyi örtüyor
    await tester.pumpAndSettle();
    await dokunVeYaz(tester, find.text('Geri yükle'));
    expect(find.text('Yüklenecek yeni bir şey yok.'), findsOneWidget);
    expect(find.text('Yükle'), findsNothing);
    await dokun(tester, find.text('Kapat'));
  });

  testWidgets('başka dosya seçilirse anlaşılır hata çıkar', (tester) async {
    final dosya = sahte(secilecek: utf8.encode('merhaba'));
    await uygulamayiAc(tester, telefon, adres: Adresler.ayarlar);
    await dokunVeYaz(tester, find.text('Geri yükle'));
    expect(find.text('Yedek yüklenemedi'), findsOneWidget);
    expect(find.textContaining('Net Tutucu yedeği değil'), findsOneWidget);
    await dokun(tester, find.text('Tamam'));

    dosya.secilecek = null; // dosya seçmeden kapattı
    await dokunVeYaz(tester, find.text('Geri yükle'));
    expect(find.byType(AlertDialog), findsNothing);
  });
}
