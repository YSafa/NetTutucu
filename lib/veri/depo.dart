import 'package:flutter/widgets.dart';
import 'package:sembast/sembast.dart';

import '../modeller/deneme.dart';
import '../modeller/sinav_sablonu.dart';

/// Uygulamanın kayıtlı verisi: denemeler ve seçili sınav.
///
/// Açılışta her şeyi belleğe okur; değişiklikleri veritabanına yazar ve
/// ekranlara haber verir.
class Depo extends ChangeNotifier {
  Depo._(this._db, this._seciliSablon, this._denemeler);

  static final _denemeKayitlari = stringMapStoreFactory.store('denemeler');
  static final _seciliSinavKaydi = StoreRef<String, String>('ayarlar')
      .record('seciliSinav');

  static Future<Depo> ac(Database db) async {
    final seciliKimlik = await _seciliSinavKaydi.get(db);
    final kayitlar = await _denemeKayitlari.find(db);
    return Depo._(
      db,
      // Hiç seçim yapılmadıysa listenin ilk sınavı (TYT) gelir.
      hazirSablonlar.firstWhere(
        (sablon) => sablon.kimlik == seciliKimlik,
        orElse: () => hazirSablonlar.first,
      ),
      [for (final kayit in kayitlar) Deneme.kayittan(kayit.key, kayit.value)]
        ..sort(Deneme.sirala),
    );
  }

  final Database _db;
  final List<Deneme> _denemeler;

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

  /// Denemeyi kaydeder. Yazma başarısız olursa hata verir, liste değişmez.
  Future<void> denemeEkle(Deneme deneme) async {
    await _denemeKayitlari.record(deneme.kimlik).put(_db, deneme.kaydaCevir());
    _denemeler
      ..add(deneme)
      ..sort(Deneme.sirala);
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
