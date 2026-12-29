import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:net_tutucu/modeller/deneme.dart';
import 'package:net_tutucu/modeller/net_hesabi.dart';
import 'package:net_tutucu/modeller/sinav_sablonu.dart';
import 'package:net_tutucu/uygulama.dart';
import 'package:net_tutucu/veri/depo.dart';
import 'package:net_tutucu/veri/veritabani.dart';
import 'package:sembast/sembast_memory.dart' show newDatabaseFactoryMemory;

/// Bellekte duran, diske yazmayan boş bir depo açar.
Future<Depo> bosDepo() async => Depo.ac(
  await veritabaniniFabrikadanAc(newDatabaseFactoryMemory(), veritabaniAdi),
);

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

/// Kimliği [kimlik], o da yoksa adı olan deneme. Hepsi aynı gündedir;
/// [dakika] eklenme sırasını belirler. [sayilar]: ders kimliği →
/// (doğru, yanlış); verilmeyen dersler 0'dır.
Deneme ornekDeneme(
  String ad, {
  String? kimlik,
  SinavSablonu? kopya,
  int dakika = 0,
  String? yayin,
  Map<String, (int, int)> sayilar = const {},
}) {
  final kullanilan = kopya ?? sablon('tyt');
  return Deneme(
    kimlik: kimlik ?? ad,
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

/// Uygulamayı verilen ekran boyutunda açar. [denemeler] önceden kaydedilir,
/// [kendiSinavlari] eklenir ve [sinav] seçilir; [adres] verilirse web'de o adres
/// yenilenmiş gibi açılır. Bütün sınavlar sınav seçicide görünür;
/// [ilkAcilis] true ise hiçbiri seçilmez ve ilk açılış ekranı gelir.
Future<Depo> uygulamayiAc(
  WidgetTester tester,
  Size boyut, {
  List<Deneme> denemeler = const [],
  List<SinavSablonu> kendiSinavlari = const [],
  String? sinav,
  String? adres,
  bool ilkAcilis = false,
}) async {
  if (adres != null) {
    tester.platformDispatcher.defaultRouteNameTestValue = adres;
    addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
  }
  tester.view.physicalSize = boyut;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  // Veritabanı gerçek zamanda açılır; testin sahte saati onu bekletirdi.
  final depo = (await tester.runAsync(() async {
    final depo = await bosDepo();
    if (!ilkAcilis) {
      await depo.gorunenleriSec({
        for (final hazir in hazirSablonlar) hazir.kimlik,
      });
    }
    for (final kendi in kendiSinavlari) {
      await depo.sinavKaydet(kendi);
    }
    for (final deneme in denemeler) {
      await depo.denemeKaydet(deneme);
    }
    // Kendi sınavı eklenince o seçilir; testler TYT ile başlar.
    if (!ilkAcilis) await depo.sinavSec(sablon(sinav ?? 'tyt'));
    return depo;
  }))!;
  await tester.pumpWidget(NetTutucuUygulamasi(depo: depo));
  await tester.pumpAndSettle();
  return depo;
}

Future<void> dokun(WidgetTester tester, Finder hedef) async {
  await tester.ensureVisible(hedef);
  await tester.pumpAndSettle();
  await tester.tap(hedef);
  await tester.pumpAndSettle();
}

/// Dokunur ve gerçek zamanda biten veritabanı yazmasını bekler.
Future<void> dokunVeYaz(WidgetTester tester, Finder hedef) async {
  await tester.ensureVisible(hedef);
  await tester.pumpAndSettle();
  await tester.runAsync(() async {
    await tester.tap(hedef);
    await Future<void>.delayed(const Duration(milliseconds: 50));
  });
  await tester.pumpAndSettle();
}

/// Kullanıcının eklediği örnek sınav: Fen (Fizik, Kimya) ve Matematik.
const kendiSinavi = SinavSablonu(
  kimlik: 'kendi-1',
  ad: 'Okul Sınavı',
  yanlisKurali: 4,
  bolumler: [
    Bolum('Fen', [Ders('d-fizik', 'Fizik', 10), Ders('d-kimya', 'Kimya', 10)]),
    Bolum('Matematik', [Ders('d-mat', 'Matematik', 20)]),
  ],
);
