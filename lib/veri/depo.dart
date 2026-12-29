import 'package:flutter/widgets.dart';
import 'package:sembast/sembast.dart';

import '../modeller/deneme.dart';
import '../modeller/sinav_sablonu.dart';

/// Uygulamanın kayıtlı verisi: denemeler ve seçili sınav.
///
/// Açılışta her şeyi belleğe okur; değişiklikleri veritabanına yazar ve
/// ekranlara haber verir.
class Depo extends ChangeNotifier {
  Depo._(this._db, this._seciliSablon, this._denemeler, this.okunamayanSayisi);

  static final _denemeKayitlari = stringMapStoreFactory.store('denemeler');
  static final _seciliSinavKaydi = StoreRef<String, String>('ayarlar')
      .record('seciliSinav');

  static Future<Depo> ac(Database db) async {
    final seciliKimlik = await _seciliSinavKaydi.get(db);
    final kayitlar = await _denemeKayitlari.find(db);

    // Bozuk tek bir kayıt uygulamanın açılmasını engellemesin. Okunamayan
    // kayıt silinmez; sayısı Geçmiş'te yazar.
    final denemeler = <Deneme>[];
    var okunamayan = 0;
    for (final kayit in kayitlar) {
      try {
        denemeler.add(Deneme.kayittan(kayit.key, kayit.value));
      } catch (hata, iz) {
        okunamayan++;
        debugPrint('Deneme okunamadı (${kayit.key}): $hata\n$iz');
      }
    }

    return Depo._(
      db,
      // Hiç seçim yapılmadıysa listenin ilk sınavı (TYT) gelir.
      hazirSablonlar.firstWhere(
        (sablon) => sablon.kimlik == seciliKimlik,
        orElse: () => hazirSablonlar.first,
      ),
      denemeler..sort(Deneme.sirala),
      okunamayan,
    );
  }

  final Database _db;
  final List<Deneme> _denemeler;

  /// Açılışta okunamayıp atlanan kayıtların sayısı. Hangi sınava ait oldukları
  /// bilinemeyebilir.
  final int okunamayanSayisi;

  SinavSablonu _seciliSablon;
  SinavSablonu get seciliSablon => _seciliSablon;

  /// Üst çubukta seçili sınavın denemeleri, eskiden yeniye.
  List<Deneme> get seciliSinavinDenemeleri => [
    for (final deneme in _denemeler)
      if (deneme.sablon.kimlik == _seciliSablon.kimlik) deneme,
  ];

  /// Sınavı değiştirir; seçim sonraki açılışta hatırlanır.
  Future<void> sinavSec(SinavSablonu sablon) async {
    _seciliSablon = sablon;
    notifyListeners();
    await _seciliSinavKaydi.put(_db, sablon.kimlik);
  }

  /// Kimliği verilen deneme; yoksa null.
  Deneme? denemeBul(String? kimlik) {
    for (final deneme in _denemeler) {
      if (deneme.kimlik == kimlik) return deneme;
    }
    return null;
  }

  /// Denemeyi kaydeder: yeniyse ekler, aynı kimlikte bir deneme varsa onun
  /// yerine geçer. Silineni geri almak da aynı denemeyi yeniden kaydetmektir.
  /// Yazma başarısız olursa hata verir, liste değişmez.
  Future<void> denemeKaydet(Deneme deneme) async {
    await _denemeKayitlari.record(deneme.kimlik).put(_db, deneme.kaydaCevir());
    _denemeler
      ..removeWhere((eski) => eski.kimlik == deneme.kimlik)
      ..add(deneme)
      ..sort(Deneme.sirala);
    notifyListeners();
  }

  /// Denemeyi siler. Yazma başarısız olursa hata verir, liste değişmez.
  Future<void> denemeSil(Deneme deneme) async {
    await _denemeKayitlari.record(deneme.kimlik).delete(_db);
    _denemeler.removeWhere((eski) => eski.kimlik == deneme.kimlik);
    notifyListeners();
  }
}

/// [Depo]'yu bütün ekranlara ulaştırır.
class DepoKapsami extends InheritedNotifier<Depo> {
  const DepoKapsami({super.key, required Depo depo, required super.child})
    : super(notifier: depo);

  /// Depoyu verir ve değiştikçe ekranı yeniden çizdirir (build içinde).
  static Depo izle(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<DepoKapsami>()!.notifier!;

  /// Depoyu bir kez okur (düğmeye basınca veya initState içinde).
  static Depo oku(BuildContext context) =>
      context.getInheritedWidgetOfExactType<DepoKapsami>()!.notifier!;
}
