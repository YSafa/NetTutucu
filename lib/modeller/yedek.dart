import 'dart:convert';
import 'dart:typed_data';

import 'deneme.dart';
import 'net_hesabi.dart';
import 'sinav_sablonu.dart';

/// Yedek dosyası biçiminin sürümü. Veritabanı sürümünden bağımsızdır; dosyanın
/// biçimi değişince bir artırılır ve [yedekOku] eskileri de okumaya devam eder.
const yedekBicimi = 1;

/// Dosyanın bu uygulamaya ait olduğunu gösteren işaret. DEĞİŞTİRİLMEZ.
const _uygulama = 'net_tutucu';

/// Seçilen dosya hiç yüklenemiyorsa verilir; [mesaj] kullanıcıya gösterilir.
class YedekHatasi implements Exception {
  const YedekHatasi(this.mesaj);

  final String mesaj;

  @override
  String toString() => mesaj;
}

/// Kullanıcının eklediği bir sınav ve eklendiği an (sıralama için).
typedef KendiSinavi = ({SinavSablonu sablon, DateTime eklenmeZamani});

/// Denetimden geçemeyen, yüklenmeyecek kayıt.
typedef GecersizKayit = ({bool sinavMi, String ad, String neden});

/// Okunmuş ve her kaydı denetlenmiş yedek.
class Yedek {
  const Yedek({
    this.tarih,
    this.denemeler = const [],
    this.sinavlar = const [],
    this.gecersizler = const [],
  });

  /// Yedeğin alındığı an; dosyada okunamıyorsa null.
  final DateTime? tarih;
  final List<Deneme> denemeler;
  final List<KendiSinavi> sinavlar;
  final List<GecersizKayit> gecersizler;
}

/// Dosyanın adı, alındığı günle: "net-tutucu-2026-12-29.json".
String yedekDosyaAdi(DateTime zaman) {
  String iki(int sayi) => '$sayi'.padLeft(2, '0');
  final gun = zaman.toLocal();
  return 'net-tutucu-${gun.year}-${iki(gun.month)}-${iki(gun.day)}.json';
}

/// Yedek dosyasının içeriği. Kayıtlar veritabanındaki biçimleriyle yazılır;
/// yalnızca orada anahtar olan kimlik burada kaydın içindedir.
Uint8List yedekYaz({
  required DateTime zaman,
  required List<Deneme> denemeler,
  required List<KendiSinavi> sinavlar,
}) => utf8.encode(
  jsonEncode({
    'uygulama': _uygulama,
    'bicim': yedekBicimi,
    'tarih': zaman.toUtc().toIso8601String(),
    'sinavlar': [
      for (final sinav in sinavlar)
        {
          ...sinav.sablon.kaydaCevir(),
          'eklenmeZamani': sinav.eklenmeZamani.toUtc().toIso8601String(),
        },
    ],
    'denemeler': [
      for (final deneme in denemeler)
        {'kimlik': deneme.kimlik, ...deneme.kaydaCevir()},
    ],
  }),
);

/// Dosyayı okur ve her kaydı denetler. Geçersiz kayıt ötekileri engellemez,
/// nedeniyle birlikte [Yedek.gecersizler]'e yazılır. Dosyanın kendisi
/// yüklenemiyorsa [YedekHatasi] verir.
///
/// [bugun]: ileri tarihli denemeleri bulmak için cihazın tarihi.
Yedek yedekOku(List<int> baytlar, {required DateTime bugun}) {
  const bozuk = YedekHatasi(
    'Dosya bozuk veya eksik. Yedeği yeniden indirip tekrar dene.',
  );
  const baskaDosya = YedekHatasi(
    'Bu dosya bir Net Tutucu yedeği değil. Adı "net-tutucu-" ile başlayan '
    '.json dosyasını seç.',
  );

  final Object? icerik;
  try {
    icerik = jsonDecode(utf8.decode(baytlar));
  } on FormatException {
    // Yarım inmiş yedek de, resim gibi yazı olmayan dosya da buraya düşer;
    // yedek başındaki işaretten tanınır.
    final isaret = RegExp('"uygulama"\\s*:\\s*"$_uygulama"');
    throw isaret.hasMatch(utf8.decode(baytlar, allowMalformed: true))
        ? bozuk
        : baskaDosya;
  }
  if (icerik is! Map || icerik['uygulama'] != _uygulama) throw baskaDosya;

  final bicim = icerik['bicim'];
  if (bicim is! int || bicim < 1) throw bozuk;
  if (bicim > yedekBicimi) {
    throw const YedekHatasi(
      'Bu yedek, uygulamanın daha yeni bir sürümüyle alınmış. Önce bu '
      'cihazdaki uygulamayı güncelle.',
    );
  }
  final denemeKayitlari = icerik['denemeler'];
  final sinavKayitlari = icerik['sinavlar'];
  if (denemeKayitlari is! List || sinavKayitlari is! List) throw bozuk;

  final gecersizler = <GecersizKayit>[];

  /// Listedeki kayıtları denetler; geçemeyenleri [gecersizler]'e ekler.
  List<T> denetle<T>(
    List kayitlar, {
    required bool sinavMi,
    required (String, T) Function(Map kayit) oku,
  }) {
    final gecenler = <T>[];
    final kimlikler = <String>{};
    for (final (sira, kayit) in kayitlar.indexed) {
      try {
        if (kayit is! Map) throw const _Gecersiz('kayıt okunamıyor');
        final (kimlik, okunan) = oku(kayit);
        if (!kimlikler.add(kimlik)) {
          throw const _Gecersiz('aynı kayıt dosyada ikinci kez geçiyor');
        }
        gecenler.add(okunan);
      } on _Gecersiz catch (hata) {
        final ad = kayit is Map ? kayit['ad'] : null;
        gecersizler.add((
          sinavMi: sinavMi,
          ad: ad is String && ad.trim().isNotEmpty
              ? ad
              : 'Adsız ${sinavMi ? 'sınav' : 'deneme'} (${sira + 1}. sırada)',
          neden: hata.neden,
        ));
      }
    }
    return gecenler;
  }

  final sinavlar = denetle<KendiSinavi>(
    sinavKayitlari,
    sinavMi: true,
    oku: (kayit) {
      final sablon = _sablonDenetle(kayit);
      if (hazirSablonlar.any((hazir) => hazir.kimlik == sablon.kimlik)) {
        throw const _Gecersiz('hazır bir sınavın kimliğini taşıyor');
      }
      final eklenme = _anDenetle(kayit['eklenmeZamani']);
      return (sablon.kimlik, (sablon: sablon, eklenmeZamani: eklenme));
    },
  );
  final denemeler = denetle<Deneme>(
    denemeKayitlari,
    sinavMi: false,
    oku: (kayit) {
      final deneme = _denemeDenetle(kayit, bugun);
      return (deneme.kimlik, deneme);
    },
  );

  final tarih = icerik['tarih'];
  return Yedek(
    tarih: tarih is String ? DateTime.tryParse(tarih) : null,
    denemeler: denemeler,
    sinavlar: sinavlar,
    gecersizler: gecersizler,
  );
}

// ---- Kayıt denetimi ----
//
// Formların izin vermediği hiçbir şey yedekten de girmemeli: bozuk bir kayıt
// ekranı çökertebilir veya yanlış net gösterebilir.

/// Kaydın neden geçersiz olduğu.
class _Gecersiz implements Exception {
  const _Gecersiz(this.neden);

  final String neden;
}

/// Boş olmayan yazı. Formlardaki sınırlar daha düşük; buradaki yalnızca
/// ekranı kilitleyecek kadar uzun yazıyı eler.
String _yaziDenetle(Object? deger, String alan) {
  if (deger is! String || deger.trim().isEmpty) throw _Gecersiz('$alan yok');
  if (deger.length > 2000) throw _Gecersiz('$alan çok uzun');
  return deger;
}

/// Kaydın eklendiği an.
DateTime _anDenetle(Object? deger) {
  final an = deger is String ? DateTime.tryParse(deger) : null;
  if (an == null) throw const _Gecersiz('eklenme zamanı okunamıyor');
  return an;
}

/// Deneme tarihi: takvimde olan, 2000'den bugüne kadar bir gün.
void _gunDenetle(Object? deger, DateTime bugun) {
  final gun = deger is String && RegExp(r'^\d{4}-\d\d-\d\d$').hasMatch(deger)
      ? DateTime.tryParse('${deger}T00:00:00Z')
      : null;
  // Dart "2026-02-31"i kabul edip 3 Mart yapıyor; geri yazınca anlaşılır.
  if (gun == null || gun.toIso8601String().substring(0, 10) != deger) {
    throw const _Gecersiz('tarihi okunamıyor');
  }
  // Düzenleme formundaki takvim 2000'den başlar.
  if (gun.year < 2000) throw const _Gecersiz('tarihi 2000 yılından eski');
  if (gun.isAfter(DateTime.utc(bugun.year, bugun.month, bugun.day))) {
    throw const _Gecersiz('tarihi bugünden ileride');
  }
}

SinavSablonu _sablonDenetle(Object? kayit) {
  if (kayit is! Map) throw const _Gecersiz('sınav bilgisi yok');
  _yaziDenetle(kayit['kimlik'], 'sınavın kimliği');
  _yaziDenetle(kayit['ad'], 'sınavın adı');
  if (!const [0, 3, 4].contains(kayit['yanlisKurali'])) {
    throw const _Gecersiz('yanlış kuralı geçersiz');
  }
  final bolumler = kayit['bolumler'];
  if (bolumler is! List || bolumler.isEmpty) {
    throw const _Gecersiz('sınavın dersi yok');
  }
  final kimlikler = <String>{};
  final adlar = <String>{};
  for (final bolum in bolumler) {
    if (bolum is! Map) throw const _Gecersiz('bölüm okunamıyor');
    _yaziDenetle(bolum['ad'], 'bölüm adı');
    final dersler = bolum['dersler'];
    if (dersler is! List || dersler.isEmpty) {
      throw _Gecersiz('${bolum['ad']} bölümünün dersi yok');
    }
    for (final ders in dersler) {
      if (ders is! Map) throw const _Gecersiz('ders okunamıyor');
      final ad = _yaziDenetle(ders['ad'], 'ders adı');
      final kimlik = _yaziDenetle(ders['kimlik'], '$ad dersinin kimliği');
      if (!kimlikler.add(kimlik) || !adlar.add(adAnahtari(ad))) {
        throw _Gecersiz('$ad dersi iki kez geçiyor');
      }
      final soru = ders['soruSayisi'];
      if (soru is! int || soru < 1 || soru > 999) {
        throw _Gecersiz('$ad dersinin soru sayısı geçersiz');
      }
    }
  }
  return SinavSablonu.kayittan(kayit);
}

Deneme _denemeDenetle(Map kayit, DateTime bugun) {
  final kimlik = _yaziDenetle(kayit['kimlik'], 'kimliği');
  _yaziDenetle(kayit['ad'], 'adı');
  final yayin = kayit['yayin'];
  if (yayin != null) _yaziDenetle(yayin, 'yayın adı');
  _gunDenetle(kayit['tarih'], bugun);
  _anDenetle(kayit['eklenmeZamani']);
  final sablon = _sablonDenetle(kayit['sablon']);

  final deneme = Deneme.kayittan(kimlik, kayit.cast<String, Object?>());
  // Sayısı eksik veya yazı olan ders, sonuçlar arasında yer almaz.
  final okunanlar = {for (final sonuc in deneme.sonuclar) sonuc.ders.kimlik};
  for (final ders in sablon.dersler) {
    if (!okunanlar.contains(ders.kimlik)) {
      throw _Gecersiz('${ders.ad}: doğru veya yanlış sayısı eksik');
    }
  }
  for (final sonuc in deneme.sonuclar) {
    try {
      sonuc.denetle();
    } on GecersizSonucHatasi catch (hata) {
      throw _Gecersiz(hata.mesaj);
    }
  }
  return deneme;
}
