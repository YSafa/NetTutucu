import 'dart:math';

import 'deneme.dart';
import 'sinav_sablonu.dart';

// Grafiğin ve ana sayfanın hesapları. Ekranlardan bağımsızdır; burada
// yuvarlama yapılmaz.

/// Grafikte neyin çizildiği.
enum GrafikTuru { toplam, bolum, ders }

/// Değerlerin nasıl gösterildiği.
enum GrafikOlcusu { net, yuzde }

/// Grafikteki bir çizgi: toplam, bir bölüm veya bir ders.
class GrafikCizgisi {
  /// Bütün sınavın çizgisi. Her denemenin kendi şablonundaki bütün dersler
  /// sayılır.
  const GrafikCizgisi.toplam() : ad = 'Toplam', sira = 0, _dersler = null;

  const GrafikCizgisi._(this.ad, this.sira, List<String> dersler)
    : _dersler = dersler;

  final String ad;

  /// Şablondaki sırası. Çizginin rengi buna bağlıdır; başka çizgiler açılıp
  /// kapansa da rengi değişmez.
  final int sira;

  /// Çizgiye giren derslerin kimlikleri; toplamda null. Bölümlerin kimliği
  /// olmadığı için bölüm de derslerinin kimliğiyle tanınır.
  final List<String>? _dersler;

  bool get toplamMi => _dersler == null;

  /// Çizgiyi ada bakmadan tanıtan anahtar.
  String get anahtar => _dersler?.join('+') ?? 'toplam';

  /// Denemenin bu çizgideki değeri. Denemenin şablonunda derslerden biri
  /// bile yoksa null; o nokta 0 değil, boş bırakılır.
  double? deger(Deneme deneme, GrafikOlcusu olcu) {
    final dersler = _dersler;
    final net = dersler == null ? deneme.toplamNet : deneme.netBul(dersler);
    if (net == null || olcu == GrafikOlcusu.net) return net;
    final soru = soruSayisi(deneme.sablon);
    return soru > 0 ? net * 100 / soru : null;
  }

  /// Çizgideki derslerin [sablon] içindeki toplam soru sayısı.
  int soruSayisi(SinavSablonu sablon) {
    final dersler = _dersler;
    if (dersler == null) return sablon.soruSayisi;
    return sablon.dersler
        .where((ders) => dersler.contains(ders.kimlik))
        .fold(0, (toplam, ders) => toplam + ders.soruSayisi);
  }
}

/// Sınavda seçilebilecek grafik türleri. Aynı çizgiyi iki kez sunmaz: tek
/// dersli sınavda yalnızca toplam; tek bölümlü veya her bölümü tek dersli
/// sınavda bölüm seçeneği yoktur.
List<GrafikTuru> grafikTurleri(SinavSablonu sablon) => [
  GrafikTuru.toplam,
  if (sablon.dersler.length > 1) ...[
    if (sablon.bolumler.length > 1 &&
        sablon.bolumler.any((bolum) => bolum.dersler.length > 1))
      GrafikTuru.bolum,
    GrafikTuru.ders,
  ],
];

/// Türün bütün çizgileri, şablondaki sırayla.
List<GrafikCizgisi> grafikCizgileri(SinavSablonu sablon, GrafikTuru tur) =>
    switch (tur) {
      GrafikTuru.toplam => const [GrafikCizgisi.toplam()],
      GrafikTuru.bolum => [
        for (final (sira, bolum) in sablon.bolumler.indexed)
          GrafikCizgisi._(bolum.ad, sira, [
            for (final ders in bolum.dersler) ders.kimlik,
          ]),
      ],
      GrafikTuru.ders => [
        for (final (sira, ders) in sablon.dersler.indexed)
          GrafikCizgisi._(ders.ad, sira, [ders.kimlik]),
      ],
    };

/// Neti hesaplanabilen denemeler, aynı sırayla. Geçersizler grafiğe ve
/// ortalamaya katılmaz.
List<Deneme> gecerliDenemeler(Iterable<Deneme> denemeler) => [
  for (final deneme in denemeler)
    if (deneme.toplamNet != null) deneme,
];

/// Her değer için kendisi ve önceki ikisinin ortalaması. İlk iki yerde üç
/// değer olmadığından null.
List<double?> son3Ortalamalari(List<double?> degerler) => [
  for (var i = 0; i < degerler.length; i++)
    switch (i < 2 ? const <double?>[] : degerler.sublist(i - 2, i + 1)) {
      [final a?, final b?, final c?] => (a + b + c) / 3,
      _ => null,
    },
];

/// Ana sayfadaki özet. [denemeler] eskiden yeniye sıralı olmalıdır.
class NetOzeti {
  factory NetOzeti(List<Deneme> denemeler) {
    final netler = [
      for (final deneme in gecerliDenemeler(denemeler)) deneme.toplamNet!,
    ];
    final sonNet = denemeler.lastOrNull?.toplamNet;
    return NetOzeti._(
      sonNet: sonNet,
      // Son deneme geçerliyse listenin sonundadır; ondan önceki geçerli
      // denemeyle karşılaştırılır.
      fark: sonNet == null || netler.length < 2
          ? null
          : sonNet - netler[netler.length - 2],
      ortalama: son3Ortalamalari(netler).lastOrNull,
    );
  }

  const NetOzeti._({this.sonNet, this.fark, this.ortalama});

  /// Son denemenin neti; deneme yoksa veya geçersizse null.
  final double? sonNet;

  /// Son denemenin bir önceki geçerli denemeden farkı.
  final double? fark;

  /// Son 3 geçerli denemenin ortalaması; 3 deneme yoksa null.
  final double? ortalama;
}

/// Y ekseninin sınırları ve çizgi çekilecek değerler.
class GrafikEkseni {
  const GrafikEkseni(this.alt, this.ust, this.isaretler);

  /// Toplam net: değerlerin çevresini gösterir ama en az [enAzAralik] netlik
  /// yer ayırır; bir iki netlik fark uçurum gibi görünmez.
  factory GrafikEkseni.toplamNet(
    Iterable<double> degerler, {
    required int soruSayisi,
  }) {
    final enKucuk = degerler.reduce(min);
    final enBuyuk = degerler.reduce(max);
    final adim = _adimSec(enKucuk, enBuyuk, enAz: 5);
    var alt = (enKucuk / adim).floor() * adim;
    var ust = (enBuyuk / adim).ceil() * adim;
    // Boşluk sırayla üste ve alta eklenir. Eksen gereksiz yere soru sayısını
    // aşmaz ve değerler eksi değilse 0'ın altına inmez.
    var usteEkle = true;
    while (ust - alt < enAzAralik) {
      final ustteYer = ust + adim <= soruSayisi;
      final alttaYer = alt - adim >= 0;
      if (ustteYer && (usteEkle || !alttaYer) || !alttaYer) {
        ust += adim;
      } else {
        alt -= adim;
      }
      usteEkle = !usteEkle;
    }
    return GrafikEkseni(alt.toDouble(), ust.toDouble(), _isaretle(alt, ust));
  }

  /// Bölüm ve derste [enBuyuk] çizgilerin en büyük soru sayısı, yüzdede 100'dür.
  /// Alt sınır 0'dır; yalnızca eksi değer varsa aşağı uzar.
  factory GrafikEkseni.sifirdan(Iterable<double> degerler, int enBuyuk) {
    final ust = max(1, enBuyuk);
    final enKucuk = degerler.fold(0.0, min);
    final adim = _adimSec(enKucuk, ust.toDouble());
    final alt = (enKucuk / adim).floor() * adim;
    return GrafikEkseni(
      alt.toDouble(),
      ust.toDouble(),
      _isaretle(alt, ust, adim),
    );
  }

  static const enAzAralik = 20;

  final double alt;
  final double ust;

  /// Alttan üste, çizgi çekilip sayı yazılacak değerler.
  final List<int> isaretler;

  /// En çok 6 aralık bırakan yuvarlak adım.
  static int _adimSec(double enKucuk, double enBuyuk, {int enAz = 1}) {
    for (var kat = 1; ; kat *= 10) {
      for (final taban in const [1, 2, 5]) {
        final adim = taban * kat;
        final aralik = (enBuyuk / adim).ceil() - (enKucuk / adim).floor();
        if (adim >= enAz && aralik <= 6) return adim;
      }
    }
  }

  static List<int> _isaretle(int alt, int ust, [int? adim]) {
    final secilen = adim ?? _adimSec(alt.toDouble(), ust.toDouble(), enAz: 5);
    return [
      // En üstteki sayıya çok yakın olan atlanır, yazılar üst üste binmez.
      for (var deger = alt; ust - deger >= secilen / 2; deger += secilen) deger,
      ust,
    ];
  }
}
