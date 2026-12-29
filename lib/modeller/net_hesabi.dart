import 'sinav_sablonu.dart';

/// Girilen sayılar geçersizse verilir; [mesaj] kullanıcıya gösterilebilir.
class GecersizSonucHatasi implements Exception {
  const GecersizSonucHatasi(this.mesaj);

  final String mesaj;

  @override
  String toString() => mesaj;
}

/// Bir derste yapılan doğru ve yanlış sayısı.
class DersSonucu {
  const DersSonucu(this.ders, {required this.dogru, required this.yanlis});

  final Ders ders;
  final int dogru;
  final int yanlis;

  /// Cevaplanmamış soru sayısı.
  int get bos => ders.soruSayisi - dogru - yanlis;

  /// Sayılar geçersizse [GecersizSonucHatasi] verir.
  void denetle() {
    if (dogru < 0 || yanlis < 0) {
      throw GecersizSonucHatasi(
        '${ders.ad}: doğru ve yanlış sayısı negatif olamaz.',
      );
    }
    if (dogru + yanlis > ders.soruSayisi) {
      throw GecersizSonucHatasi(
        '${ders.ad}: doğru ve yanlış toplamı ${ders.soruSayisi} soruyu aşamaz.',
      );
    }
  }
}

/// Verilen derslerin toplam netini hesaplar. Tek ders, bir bölüm veya bütün
/// sınav için kullanılabilir. Sonuç yuvarlanmaz ve eksi olabilir.
///
/// [yanlisKurali]: kaç yanlışın bir doğruyu götürdüğü; 0 ise götürmez.
double netHesapla(Iterable<DersSonucu> sonuclar, {required int yanlisKurali}) {
  // Önce doğru ve yanlışlar toplanır, bölme en sonda bir kez yapılır;
  // böylece LGS'deki üçte birlik küsuratlarda hata birikmez.
  var dogru = 0;
  var yanlis = 0;
  for (final sonuc in sonuclar) {
    sonuc.denetle();
    dogru += sonuc.dogru;
    yanlis += sonuc.yanlis;
  }
  if (yanlisKurali == 0) return dogru.toDouble();
  return dogru - yanlis / yanlisKurali;
}
