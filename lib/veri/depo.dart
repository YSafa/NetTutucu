import 'package:flutter/widgets.dart';
import 'package:sembast/sembast.dart';

import '../modeller/deneme.dart';
import '../modeller/sinav_sablonu.dart';

/// Uygulamanın teması: cihazın ayarını izler veya elle seçilir.
/// Adları kaydedilir, DEĞİŞTİRİLMEZ.
enum TemaSecimi { cihaz, acik, koyu }

/// Uygulamanın kayıtlı verisi: denemeler, kullanıcının sınavları ve ayarlar.
///
/// Açılışta her şeyi belleğe okur; değişiklikleri veritabanına yazar ve
/// ekranlara haber verir.
class Depo extends ChangeNotifier {
  Depo._(
    this._db, {
    required this._denemeler,
    required this._kendiSinavlari,
    required this._gorunenler,
    required this._seciliKimlik,
    required this._tema,
    required this.okunamayanSayisi,
  });

  static final _denemeKayitlari = stringMapStoreFactory.store('denemeler');

  /// Kullanıcının eklediği sınavlar; hazır sınavlar kaydedilmez.
  static final _sinavKayitlari = stringMapStoreFactory.store('sinavlar');

  static final _ayarlar = StoreRef<String, Object>('ayarlar');
  static final _seciliSinavKaydi = _ayarlar.record('seciliSinav');
  static final _gorunenlerKaydi = _ayarlar.record('gorunenSinavlar');
  static final _temaKaydi = _ayarlar.record('tema');

  static Future<Depo> ac(Database db) async {
    // Bozuk tek bir kayıt uygulamanın açılmasını engellemesin. Okunamayan
    // kayıt silinmez; sayısı Geçmiş'te yazar.
    var okunamayan = 0;
    Future<List<T>> oku<T>(
      StoreRef<String, Map<String, Object?>> kayitlar,
      T Function(String kimlik, Map<String, Object?> kayit) cevir,
    ) async {
      final okunanlar = <T>[];
      for (final kayit in await kayitlar.find(db)) {
        try {
          okunanlar.add(cevir(kayit.key, kayit.value));
        } catch (hata, iz) {
          okunamayan++;
          debugPrint('Kayıt okunamadı (${kayit.key}): $hata\n$iz');
        }
      }
      return okunanlar;
    }

    final denemeler = await oku(_denemeKayitlari, Deneme.kayittan);
    denemeler.sort(Deneme.sirala);

    // Eklenme sırasıyla; anahtarlar rastgele olduğundan sıra vermez.
    final kayitliSinavlar = await oku(
      _sinavKayitlari,
      (_, kayit) => (
        eklenme: kayit['eklenmeZamani'] as String,
        sablon: SinavSablonu.kayittan(kayit),
      ),
    );
    kayitliSinavlar.sort((a, b) => a.eklenme.compareTo(b.eklenme));
    final kendiSinavlari = [for (final kayit in kayitliSinavlar) kayit.sablon];

    // Sınavı bulunamayan deneme (sınav kaydı bozuldu veya başka sekmede
    // silindi) hiçbir yerde görünmezdi. Sınav, en yeni denemedeki kopyadan
    // geri gelir.
    final bilinenler = {
      for (final sinav in hazirSablonlar.followedBy(kendiSinavlari))
        sinav.kimlik,
    };
    for (final deneme in denemeler.reversed) {
      if (bilinenler.add(deneme.sablon.kimlik)) {
        kendiSinavlari.add(deneme.sablon);
      }
    }

    final kayitliGorunenler = await _gorunenlerKaydi.get(db);
    var gorunenler = {
      if (kayitliGorunenler is List)
        for (final kimlik in kayitliGorunenler)
          if (kimlik is String && bilinenler.contains(kimlik)) kimlik,
    };
    // Seçim yapılmamış ama deneme var (önceki sürümden gelen kullanıcı):
    // denemesi olan sınavlar seçili sayılır, ilk açılış ekranı çıkmaz.
    // Kaydedilir ki denemeler sonradan silinse de seçim kalsın.
    if (gorunenler.isEmpty && denemeler.isNotEmpty) {
      gorunenler = {for (final deneme in denemeler) deneme.sablon.kimlik};
      await _gorunenlerKaydi.put(db, gorunenler.toList());
    }

    final seciliKimlik = await _seciliSinavKaydi.get(db);
    final tema = await _temaKaydi.get(db);
    return Depo._(
      db,
      denemeler: denemeler,
      kendiSinavlari: kendiSinavlari,
      gorunenler: gorunenler,
      seciliKimlik: seciliKimlik is String ? seciliKimlik : null,
      tema: TemaSecimi.values.firstWhere(
        (secenek) => secenek.name == tema,
        orElse: () => TemaSecimi.cihaz,
      ),
      okunamayanSayisi: okunamayan,
    );
  }

  final Database _db;
  final List<Deneme> _denemeler;
  final List<SinavSablonu> _kendiSinavlari;

  /// Sınav seçicide görünen sınavların kimlikleri.
  Set<String> _gorunenler;
  String? _seciliKimlik;

  /// Açılışta okunamayıp atlanan kayıtların sayısı. Hangi sınava ait oldukları
  /// bilinemeyebilir.
  final int okunamayanSayisi;

  TemaSecimi _tema;
  TemaSecimi get tema => _tema;

  Future<void> temaSec(TemaSecimi tema) async {
    _tema = tema;
    notifyListeners();
    await _temaKaydi.put(_db, tema.name);
  }

  // ---- Sınavlar ----

  /// Kullanıcının eklediği sınavlar, eklenme sırasıyla.
  List<SinavSablonu> get kendiSinavlari => List.unmodifiable(_kendiSinavlari);

  /// Hazır sınavlar ve ardından kullanıcının ekledikleri.
  List<SinavSablonu> get butunSinavlar => [
    ...hazirSablonlar,
    ..._kendiSinavlari,
  ];

  /// Kullanıcının seçtiği, sınav seçicide görünen sınavlar.
  List<SinavSablonu> get gorunenSinavlar => [
    for (final sinav in butunSinavlar)
      if (_gorunenler.contains(sinav.kimlik)) sinav,
  ];

  /// Kullanıcı henüz hiç sınav seçmedi; önce ilk açılış ekranı gösterilir.
  bool get ilkAcilis => _gorunenler.isEmpty;

  /// Üst çubukta seçili sınav. Seçili olan gizlenirse görünenlerin ilki gelir.
  SinavSablonu get seciliSablon {
    final sinavlar = ilkAcilis ? butunSinavlar : gorunenSinavlar;
    return sinavlar.firstWhere(
      (sinav) => sinav.kimlik == _seciliKimlik,
      orElse: () => sinavlar.first,
    );
  }

  /// Sınavı değiştirir; seçim sonraki açılışta hatırlanır.
  Future<void> sinavSec(SinavSablonu sablon) async {
    _seciliKimlik = sablon.kimlik;
    notifyListeners();
    await _seciliSinavKaydi.put(_db, sablon.kimlik);
  }

  /// Sınav seçicide görünecek sınavları belirler; en az biri verilmelidir.
  Future<void> gorunenleriSec(Set<String> kimlikler) async {
    if (kimlikler.isEmpty) throw ArgumentError('En az bir sınav seçilmeli.');
    _gorunenler = {...kimlikler};
    notifyListeners();
    await _gorunenlerKaydi.put(_db, _gorunenler.toList());
  }

  /// Kullanıcının eklediği sınavlardan kimliği verilen; yoksa null.
  SinavSablonu? kendiSinaviBul(String? kimlik) {
    for (final sinav in _kendiSinavlari) {
      if (sinav.kimlik == kimlik) return sinav;
    }
    return null;
  }

  /// Kullanıcının sınavını kaydeder: yeniyse ekler ve seçer, değilse
  /// günceller. Kayıtlı denemelere dokunmaz; onlar kendi şablon kopyasıyla
  /// kalır. Yazma başarısız olursa hata verir, hiçbir şey değişmez.
  Future<void> sinavKaydet(SinavSablonu sinav) async {
    final sira = _kendiSinavlari.indexWhere(
      (eski) => eski.kimlik == sinav.kimlik,
    );
    // İlk açılışta seçimi, bütün sınavlarla birlikte o ekran kaydeder.
    final sec = sira < 0 && !ilkAcilis;
    final gorunenler = {..._gorunenler, if (sec) sinav.kimlik};

    // Hepsi birden yazılır; yarıda kalırsa hiçbiri yazılmaz.
    await _db.transaction((islem) async {
      final kayit = _sinavKayitlari.record(sinav.kimlik);
      final eklenme = (await kayit.get(islem))?['eklenmeZamani'];
      await kayit.put(islem, {
        ...sinav.kaydaCevir(),
        // Düzenlemede ilk eklendiği an korunur.
        'eklenmeZamani': eklenme is String
            ? eklenme
            : DateTime.now().toUtc().toIso8601String(),
      });
      if (!sec) return;
      await _gorunenlerKaydi.put(islem, gorunenler.toList());
      await _seciliSinavKaydi.put(islem, sinav.kimlik);
    });

    if (sira < 0) {
      _kendiSinavlari.add(sinav);
    } else {
      _kendiSinavlari[sira] = sinav;
    }
    if (sec) {
      _gorunenler = gorunenler;
      _seciliKimlik = sinav.kimlik;
    }
    notifyListeners();
  }

  /// Kullanıcının sınavını kalıcı olarak siler. Denemesi varsa silmez, false
  /// döner. Görünen tek sınav silinemez; önce başka biri seçilmelidir.
  Future<bool> sinavSil(SinavSablonu sinav) async {
    final gorunenler = _gorunenler.difference({sinav.kimlik});
    if (gorunenler.isEmpty) throw StateError('Görünen tek sınav silinemez.');

    final silindi = await _db.transaction((islem) async {
      // Bellekteki listeye değil kayıtlara bakılır: okunamayan veya başka
      // sekmede eklenmiş deneme de sayılsın.
      final denemeSayisi = await _denemeKayitlari.count(
        islem,
        filter: Filter.equals('sablon.kimlik', sinav.kimlik),
      );
      if (denemeSayisi > 0) return false;
      await _sinavKayitlari.record(sinav.kimlik).delete(islem);
      await _gorunenlerKaydi.put(islem, gorunenler.toList());
      return true;
    });
    if (!silindi) return false;

    _kendiSinavlari.removeWhere((eski) => eski.kimlik == sinav.kimlik);
    _gorunenler = gorunenler;
    notifyListeners();
    return true;
  }

  // ---- Denemeler ----

  /// Sınavın kayıtlı deneme sayısı.
  int denemeSayisi(SinavSablonu sinav) =>
      _denemeler.where((deneme) => deneme.sablon.kimlik == sinav.kimlik).length;

  /// Üst çubukta seçili sınavın denemeleri, eskiden yeniye.
  List<Deneme> get seciliSinavinDenemeleri {
    final secili = seciliSablon.kimlik;
    return [
      for (final deneme in _denemeler)
        if (deneme.sablon.kimlik == secili) deneme,
    ];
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
