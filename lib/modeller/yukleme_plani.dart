import 'dart:convert';

import 'deneme.dart';
import 'sinav_sablonu.dart';
import 'yedek.dart';

/// Kimliği bu cihazda da olan ama içeriği farklı kayıt.
class FarkliKayit<T> {
  const FarkliKayit({required this.buCihazdaki, required this.yedekteki});

  /// Bu cihazdaki kayıt okunamıyorsa null.
  final T? buCihazdaki;
  final T yedekteki;
}

/// Yedek yüklenirse ne olacağı. Yalnızca hesaplar, hiçbir şey yazmaz.
class YuklemePlani {
  const YuklemePlani._({
    required this.yeniDenemeler,
    required this.yeniSinavlar,
    required this.ayniDenemeSayisi,
    required this.ayniSinavSayisi,
    required this.farkliDenemeler,
    required this.farkliSinavlar,
    required this.adiDegisenler,
  });

  final List<Deneme> yeniDenemeler;
  final List<KendiSinavi> yeniSinavlar;
  final int ayniDenemeSayisi, ayniSinavSayisi;
  final List<FarkliKayit<Deneme>> farkliDenemeler;
  final List<FarkliKayit<KendiSinavi>> farkliSinavlar;

  /// Aynı adda başka sınav olduğu için adına " (yedek)" eklenen yeni
  /// sınavların yeni adları.
  final List<String> adiDegisenler;

  /// Yedeği bu cihazdaki kayıtlarla karşılaştırır.
  ///
  /// [sinavlar] kullanıcının bu cihazdaki sınavlarıdır. Okunamayan kayıtların
  /// kimlikleri ayrıca verilir: onların da üstüne sormadan yazılmaz.
  factory YuklemePlani({
    required Yedek yedek,
    required List<Deneme> denemeler,
    required List<KendiSinavi> sinavlar,
    Set<String> okunamayanDenemeler = const {},
    Set<String> okunamayanSinavlar = const {},
  }) {
    // Denemeler
    final yerelDenemeler = {
      for (final deneme in denemeler) deneme.kimlik: deneme,
    };
    final yeniDenemeler = <Deneme>[];
    final farkliDenemeler = <FarkliKayit<Deneme>>[];
    var ayniDeneme = 0;
    for (final gelen in yedek.denemeler) {
      final yerel = yerelDenemeler[gelen.kimlik];
      if (yerel == null && !okunamayanDenemeler.contains(gelen.kimlik)) {
        yeniDenemeler.add(gelen);
      } else if (yerel != null && denemeFarklari(yerel, gelen).isEmpty) {
        ayniDeneme++;
      } else {
        farkliDenemeler.add(FarkliKayit(buCihazdaki: yerel, yedekteki: gelen));
      }
    }

    // Sınavlar
    final yerelSinavlar = {
      for (final sinav in sinavlar) sinav.sablon.kimlik: sinav,
    };
    final gelenSinavlar = [...yedek.sinavlar];
    // Sınavı ne yedekte ne bu cihazda bulunan denemeler (ör. sınavın kaydı
    // geçersizdi) ekranda görünmezdi; sınav en yeni denemedeki kopyadan gelir.
    final bilinenler = {
      for (final hazir in hazirSablonlar) hazir.kimlik,
      ...yerelSinavlar.keys,
      ...okunamayanSinavlar,
      for (final sinav in gelenSinavlar) sinav.sablon.kimlik,
    };
    for (final deneme in [
      ...yeniDenemeler,
    ]..sort((a, b) => Deneme.sirala(b, a))) {
      if (bilinenler.add(deneme.sablon.kimlik)) {
        gelenSinavlar.add((
          sablon: deneme.sablon,
          eklenmeZamani: deneme.eklenmeZamani,
        ));
      }
    }

    // Kullanılan adlar ve hangi sınavın olduğu. İki sınav aynı adı taşıyamaz.
    final adlar = <String, String>{
      for (final hazir in hazirSablonlar) adAnahtari(hazir.ad): hazir.kimlik,
      for (final sinav in sinavlar)
        adAnahtari(sinav.sablon.ad): sinav.sablon.kimlik,
    };
    KendiSinavi adiniAyir(KendiSinavi sinav) {
      final kimlik = sinav.sablon.kimlik;
      final ad = sinav.sablon.ad;
      var yeniAd = ad;
      for (
        var sira = 1;
        (adlar[adAnahtari(yeniAd)] ?? kimlik) != kimlik;
        sira++
      ) {
        yeniAd = sira == 1 ? '$ad (yedek)' : '$ad (yedek $sira)';
      }
      adlar[adAnahtari(yeniAd)] = kimlik;
      if (yeniAd == ad) return sinav;
      return (
        sablon: SinavSablonu(
          kimlik: kimlik,
          ad: yeniAd,
          yanlisKurali: sinav.sablon.yanlisKurali,
          bolumler: sinav.sablon.bolumler,
        ),
        eklenmeZamani: sinav.eklenmeZamani,
      );
    }

    final yeniSinavlar = <KendiSinavi>[];
    final farkliSinavlar = <FarkliKayit<KendiSinavi>>[];
    final adiDegisenler = <String>[];
    var ayniSinav = 0;
    for (final gelen in gelenSinavlar) {
      final kimlik = gelen.sablon.kimlik;
      final yerel = yerelSinavlar[kimlik];
      if (yerel == null && !okunamayanSinavlar.contains(kimlik)) {
        final eklenecek = adiniAyir(gelen);
        yeniSinavlar.add(eklenecek);
        if (eklenecek.sablon.ad != gelen.sablon.ad) {
          adiDegisenler.add(eklenecek.sablon.ad);
        }
      } else if (yerel != null &&
          sinavFarklari(yerel.sablon, gelen.sablon).isEmpty) {
        ayniSinav++;
      } else {
        farkliSinavlar.add(
          FarkliKayit(buCihazdaki: yerel, yedekteki: adiniAyir(gelen)),
        );
      }
    }

    return YuklemePlani._(
      yeniDenemeler: yeniDenemeler,
      yeniSinavlar: yeniSinavlar,
      ayniDenemeSayisi: ayniDeneme,
      ayniSinavSayisi: ayniSinav,
      farkliDenemeler: farkliDenemeler,
      farkliSinavlar: farkliSinavlar,
      adiDegisenler: adiDegisenler,
    );
  }

  /// Planın içeriği tek yazı olarak. Özet ekrandayken kayıtlar değiştiyse
  /// (ör. başka sekmede) yeni hesaplanan planınki farklı çıkar.
  String get imza => jsonEncode([
    [for (final deneme in yeniDenemeler) deneme.kimlik],
    [for (final sinav in yeniSinavlar) _sinavKaydi(sinav)],
    [ayniDenemeSayisi, ayniSinavSayisi],
    [
      for (final kayit in farkliDenemeler)
        [kayit.yedekteki.kimlik, kayit.buCihazdaki?.kaydaCevir()],
    ],
    [
      for (final kayit in farkliSinavlar)
        [
          _sinavKaydi(kayit.yedekteki),
          if (kayit.buCihazdaki case final yerel?) _sinavKaydi(yerel),
        ],
    ],
  ]);

  static Map<String, Object?> _sinavKaydi(KendiSinavi sinav) =>
      sinav.sablon.kaydaCevir();
}

/// İki denemenin ayrıldığı yerlerin adları; aynıysa boş.
List<String> denemeFarklari(Deneme a, Deneme b) {
  final kayitA = a.kaydaCevir(), kayitB = b.kaydaCevir();
  bool farkli(String alan) =>
      jsonEncode(kayitA[alan]) != jsonEncode(kayitB[alan]);
  return [
    if (farkli('ad')) 'ad',
    if (farkli('yayin')) 'yayın',
    if (farkli('tarih')) 'tarih',
    if (farkli('sonuclar')) 'doğru/yanlış sayıları',
    if (farkli('sablon')) 'sınavın dersleri veya kuralı',
    // Milisaniyeye kadar bakılır: tarayıcı daha küçüğünü saklamayabilir, aynı
    // deneme telefona dönünce farklı görünürdü.
    if (a.eklenmeZamani.millisecondsSinceEpoch !=
        b.eklenmeZamani.millisecondsSinceEpoch)
      'eklenme zamanı',
  ];
}

/// İki sınavın ayrıldığı yerlerin adları; aynıysa boş.
List<String> sinavFarklari(SinavSablonu a, SinavSablonu b) {
  // " (yedek)" ekini biz koyduk; fark sayılsaydı aynı yedek ikinci kez
  // yüklenince sınav "farklı" çıkardı.
  String eksiz(String ad) =>
      ad.replaceFirst(RegExp(r' \(yedek(?: \d+)?\)$'), '');
  String dersler(SinavSablonu sinav) =>
      jsonEncode([for (final bolum in sinav.bolumler) bolum.kaydaCevir()]);
  return [
    if (eksiz(a.ad) != eksiz(b.ad)) 'ad',
    if (a.yanlisKurali != b.yanlisKurali) 'yanlış kuralı',
    if (dersler(a) != dersler(b)) 'dersler',
  ];
}
