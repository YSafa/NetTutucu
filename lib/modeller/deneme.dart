import 'net_hesabi.dart';
import 'sinav_sablonu.dart';

/// Kaydedilmiş bir deneme sınavı.
///
/// Net burada saklanmaz; her seferinde doğru/yanlış sayılarından ve denemenin
/// kendi şablon kopyasından hesaplanır. Böylece kayıtta yuvarlama olmaz ve
/// hazır şablon sonradan değişse de eski netler aynı kalır.
class Deneme {
  Deneme({
    required this.kimlik,
    required this.ad,
    this.yayin,
    required DateTime tarih,
    required DateTime eklenmeZamani,
    required this.sablon,
    required this.sonuclar,
  }) : tarih = DateTime.utc(tarih.year, tarih.month, tarih.day),
       eklenmeZamani = eklenmeZamani.toUtc();

  /// Rastgele ve benzersiz kimlik (bkz. `yeniKimlik`).
  final String kimlik;
  final String ad;

  /// İsteğe bağlı; girilmediyse null.
  final String? yayin;

  /// Denemenin günü. Saat taşımaz; verilen tarihin saati atılır.
  /// UTC olması yalnızca yaz saati gibi kaymaları önlemek içindir.
  final DateTime tarih;

  /// Kaydın eklendiği an. Aynı günkü denemeleri sıralamaya yarar.
  final DateTime eklenmeZamani;

  /// Şablonun deneme kaydedildiği andaki kopyası.
  final SinavSablonu sablon;
  final List<DersSonucu> sonuclar;

  double get toplamNet =>
      netHesapla(sonuclar, yanlisKurali: sablon.yanlisKurali);

  /// Eskiden yeniye sıralar: önce tarih, aynı günse eklenme zamanı.
  /// O da aynıysa kimlik; böylece silinip geri alınan deneme hep aynı yere
  /// döner.
  static int sirala(Deneme a, Deneme b) {
    final gun = a.tarih.compareTo(b.tarih);
    if (gun != 0) return gun;
    final eklenme = a.eklenmeZamani.compareTo(b.eklenmeZamani);
    return eklenme != 0 ? eklenme : a.kimlik.compareTo(b.kimlik);
  }

  /// Veritabanına yazılacak hali. Kimlik burada yok; kaydın anahtarıdır.
  ///
  /// DİKKAT: Buradaki adlar veya biçim değişirse `veritabaniSurumu` artırılıp
  /// eski kayıtlar `veritabani.dart` içinde yeni biçime çevrilmeli.
  Map<String, Object?> kaydaCevir() => {
    'ad': ad,
    'yayin': yayin,
    // Yalnızca gün: "2026-12-29". Saat dilimi değişse de kaymaz.
    'tarih': tarih.toIso8601String().substring(0, 10),
    'eklenmeZamani': eklenmeZamani.toIso8601String(),
    'sablon': sablon.kaydaCevir(),
    // Sonuçlar dersin adına değil kimliğine bağlanır.
    'sonuclar': {
      for (final sonuc in sonuclar)
        sonuc.ders.kimlik: {'dogru': sonuc.dogru, 'yanlis': sonuc.yanlis},
    },
  };

  factory Deneme.kayittan(String kimlik, Map<String, Object?> kayit) {
    final sablon = SinavSablonu.kayittan(kayit['sablon'] as Map);
    final sonuclar = kayit['sonuclar'] as Map;
    return Deneme(
      kimlik: kimlik,
      ad: kayit['ad'] as String,
      yayin: kayit['yayin'] as String?,
      tarih: DateTime.parse(kayit['tarih'] as String),
      eklenmeZamani: DateTime.parse(kayit['eklenmeZamani'] as String),
      sablon: sablon,
      sonuclar: [
        for (final ders in sablon.dersler)
          DersSonucu(
            ders,
            dogru: (sonuclar[ders.kimlik] as Map)['dogru'] as int,
            yanlis: (sonuclar[ders.kimlik] as Map)['yanlis'] as int,
          ),
      ],
    );
  }
}
