import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:sembast/sembast.dart';

import '../modeller/deneme.dart';
import '../modeller/sinav_sablonu.dart';
import '../modeller/yedek.dart';
import '../modeller/yukleme_plani.dart';

/// Uygulamanın teması: cihazın ayarını izler veya elle seçilir.
/// Adları kaydedilir, DEĞİŞTİRİLMEZ.
enum TemaSecimi { cihaz, acik, koyu }

/// Hazırlanmış yedek dosyası ve içindekilerin sayısı.
typedef HazirYedek = ({
  DateTime zaman,
  Uint8List baytlar,
  int denemeSayisi,
  int sinavSayisi,

  /// Okunamadığı için yedeğe girmeyen kayıtlar.
  int okunamayanSayisi,

  /// Yedeğe giren ama ders sayıları hatalı olduğu için geri yüklenemeyecek
  /// denemeler.
  int gecersizSayisi,
});

/// Veritabanından okunan kayıtlar; okunamayanların yalnızca kimliği bilinir.
typedef _Okunan = ({
  List<Deneme> denemeler,
  List<KendiSinavi> sinavlar,
  Set<String> okunamayanDenemeler,
  Set<String> okunamayanSinavlar,
});

/// Uygulamanın kayıtlı verisi: denemeler, kullanıcının sınavları ve ayarlar.
///
/// Açılışta her şeyi belleğe okur; değişiklikleri veritabanına yazar ve
/// ekranlara haber verir.
class Depo extends ChangeNotifier {
  Depo._(this._db);

  static final _denemeKayitlari = stringMapStoreFactory.store('denemeler');

  /// Kullanıcının eklediği sınavlar; hazır sınavlar kaydedilmez.
  static final _sinavKayitlari = stringMapStoreFactory.store('sinavlar');

  static final _ayarlar = StoreRef<String, Object>('ayarlar');
  static final _seciliSinavKaydi = _ayarlar.record('seciliSinav');
  static final _gorunenlerKaydi = _ayarlar.record('gorunenSinavlar');
  static final _temaKaydi = _ayarlar.record('tema');

  static final _sonYedekKaydi = _ayarlar.record('sonYedek');

  /// Onaylanmış ama yazılması bitmemiş yükleme (bkz. [yedekYukle]).
  static final _bekleyenYukleme = StoreRef<String, Map<String, Object?>>(
    'bekleyenYukleme',
  ).record('yukleme');

  static Future<Depo> ac(Database db) async {
    try {
      await _bekleyeniYaz(db); // önceki açılışta yarıda kalan yükleme varsa
    } catch (hata, iz) {
      // Yükleme bitirilemese de eski kayıtlar açılsın.
      debugPrint('Bekleyen yükleme bitirilemedi: $hata\n$iz');
    }
    final depo = Depo._(db);
    await depo._yukle();
    return depo;
  }

  /// Denemeleri ve kullanıcının sınavlarını veritabanından okur.
  static Future<_Okunan> _oku(DatabaseClient db) async {
    // Bozuk tek bir kayıt uygulamanın açılmasını engellemesin. Okunamayan
    // kayıt silinmez; sayısı Geçmiş'te yazar.
    Future<(List<T>, Set<String>)> oku<T>(
      StoreRef<String, Map<String, Object?>> kayitlar,
      T Function(String kimlik, Map<String, Object?> kayit) cevir,
    ) async {
      final okunanlar = <T>[];
      final okunamayanlar = <String>{};
      for (final kayit in await kayitlar.find(db)) {
        try {
          okunanlar.add(cevir(kayit.key, kayit.value));
        } catch (hata, iz) {
          okunamayanlar.add(kayit.key);
          debugPrint('Kayıt okunamadı (${kayit.key}): $hata\n$iz');
        }
      }
      return (okunanlar, okunamayanlar);
    }

    final (denemeler, okunamayanDenemeler) = await oku(
      _denemeKayitlari,
      Deneme.kayittan,
    );
    denemeler.sort(Deneme.sirala);

    // Eklenme sırasıyla; anahtarlar rastgele olduğundan sıra vermez.
    final (sinavlar, okunamayanSinavlar) = await oku<KendiSinavi>(
      _sinavKayitlari,
      (_, kayit) => (
        sablon: SinavSablonu.kayittan(kayit),
        eklenmeZamani: DateTime.parse(kayit['eklenmeZamani'] as String),
      ),
    );
    sinavlar.sort((a, b) => a.eklenmeZamani.compareTo(b.eklenmeZamani));

    // Sınavı bulunamayan deneme (sınav kaydı bozuldu veya başka sekmede
    // silindi) hiçbir yerde görünmezdi. Sınav, en yeni denemedeki kopyadan
    // geri gelir.
    final bilinenler = {
      for (final hazir in hazirSablonlar) hazir.kimlik,
      for (final sinav in sinavlar) sinav.sablon.kimlik,
    };
    for (final deneme in denemeler.reversed) {
      if (bilinenler.add(deneme.sablon.kimlik)) {
        sinavlar.add((
          sablon: deneme.sablon,
          eklenmeZamani: deneme.eklenmeZamani,
        ));
      }
    }
    return (
      denemeler: denemeler,
      sinavlar: sinavlar,
      okunamayanDenemeler: okunamayanDenemeler,
      okunamayanSinavlar: okunamayanSinavlar,
    );
  }

  /// Her şeyi veritabanından belleğe alır.
  Future<void> _yukle() async {
    final okunan = await _oku(_db);
    final denemeler = okunan.denemeler;
    final kendiSinavlari = [for (final sinav in okunan.sinavlar) sinav.sablon];
    final bilinenler = {
      for (final sinav in hazirSablonlar.followedBy(kendiSinavlari))
        sinav.kimlik,
    };

    final kayitliGorunenler = await _gorunenlerKaydi.get(_db);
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
      await _gorunenlerKaydi.put(_db, gorunenler.toList());
    }

    final seciliKimlik = await _seciliSinavKaydi.get(_db);
    final tema = await _temaKaydi.get(_db);
    final sonYedek = await _sonYedekKaydi.get(_db);

    _denemeler = denemeler;
    _kendiSinavlari = kendiSinavlari;
    _gorunenler = gorunenler;
    _seciliKimlik = seciliKimlik is String ? seciliKimlik : null;
    _tema = TemaSecimi.values.firstWhere(
      (secenek) => secenek.name == tema,
      orElse: () => TemaSecimi.cihaz,
    );
    _sonYedek = sonYedek is String ? DateTime.tryParse(sonYedek) : null;
    _okunamayanSayisi =
        okunan.okunamayanDenemeler.length + okunan.okunamayanSinavlar.length;
  }

  final Database _db;
  var _denemeler = <Deneme>[];
  var _kendiSinavlari = <SinavSablonu>[];

  /// Sınav seçicide görünen sınavların kimlikleri.
  var _gorunenler = <String>{};
  String? _seciliKimlik;

  /// Açılışta okunamayıp atlanan kayıtların sayısı. Hangi sınava ait oldukları
  /// bilinemeyebilir.
  int get okunamayanSayisi => _okunamayanSayisi;
  int _okunamayanSayisi = 0;

  TemaSecimi _tema = TemaSecimi.cihaz;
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

  // ---- Yedek ----

  DateTime? _sonYedek;

  /// Bu cihazda en son yedek alınan an; hiç alınmadıysa null.
  DateTime? get sonYedek => _sonYedek;

  /// Dosya kaydedildikten veya paylaşıldıktan sonra çağrılır.
  Future<void> yedekAlindi(DateTime zaman) async {
    await _sonYedekKaydi.put(_db, zaman.toUtc().toIso8601String());
    _sonYedek = zaman;
    notifyListeners();
  }

  /// Bütün denemeleri ve kullanıcının sınavlarını yedek dosyasına çevirir.
  /// Bellekten değil veritabanından okur: başka sekmede eklenen de girsin.
  Future<HazirYedek> yedekHazirla() async {
    final okunan = await _oku(_db);
    final zaman = DateTime.now();
    return (
      zaman: zaman,
      baytlar: yedekYaz(
        zaman: zaman,
        denemeler: okunan.denemeler,
        sinavlar: okunan.sinavlar,
      ),
      denemeSayisi: okunan.denemeler.length,
      sinavSayisi: okunan.sinavlar.length,
      okunamayanSayisi:
          okunan.okunamayanDenemeler.length + okunan.okunamayanSinavlar.length,
      gecersizSayisi: okunan.denemeler
          .where((deneme) => deneme.toplamNet == null)
          .length,
    );
  }

  /// Yedek yüklenirse ne olacağını hesaplar; hiçbir şey değiştirmez.
  Future<YuklemePlani> yuklemePlani(Yedek yedek) => _planla(_db, yedek);

  static Future<YuklemePlani> _planla(DatabaseClient db, Yedek yedek) async {
    final okunan = await _oku(db);
    return YuklemePlani(
      yedek: yedek,
      denemeler: okunan.denemeler,
      sinavlar: okunan.sinavlar,
      okunamayanDenemeler: okunan.okunamayanDenemeler,
      okunamayanSinavlar: okunan.okunamayanSinavlar,
    );
  }

  /// Yedekteki yeni kayıtları ekler; farklı olanlardan yalnızca
  /// [alinacaklar]'ın yerine yedektekini yazar. Hiçbir kaydı silmez.
  ///
  /// [plan] kullanıcının onayladığı özettir. Kayıtlar o arada değiştiyse
  /// (başka sekmede) veya yazma başarısız olursa hata verir, hiçbir şey
  /// değişmez.
  Future<void> yedekYukle(
    Yedek yedek,
    YuklemePlani plan, {
    Set<FarkliKayit> alinacaklar = const {},
  }) async {
    final denemeler = [
      ...plan.yeniDenemeler,
      for (final kayit in plan.farkliDenemeler)
        if (alinacaklar.contains(kayit)) kayit.yedekteki,
    ];
    final sinavlar = [
      ...plan.yeniSinavlar,
      for (final kayit in plan.farkliSinavlar)
        if (alinacaklar.contains(kayit)) kayit.yedekteki,
    ];
    if (denemeler.isEmpty && sinavlar.isEmpty) return;

    // Android'de veritabanı, işlemi dosyaya satır satır ekler; uygulama tam o
    // sırada kapanırsa satırların bir kısmı yazılmış olabilir. Bu yüzden
    // yüklenecek her şey önce tek satırlık bir kayda yazılır: o satır yarım
    // kalırsa hiçbir şey yüklenmez, tamamsa kalanı sonraki açılışta biter.
    await _db.transaction((islem) async {
      if ((await _planla(islem, yedek)).imza != plan.imza) {
        throw StateError('Kayıtlar özet gösterildikten sonra değişti.');
      }
      await _bekleyenYukleme.put(islem, {
        'denemeler': {
          for (final deneme in denemeler) deneme.kimlik: deneme.kaydaCevir(),
        },
        'sinavlar': {
          for (final sinav in sinavlar)
            sinav.sablon.kimlik: {
              ...sinav.sablon.kaydaCevir(),
              'eklenmeZamani': sinav.eklenmeZamani.toUtc().toIso8601String(),
            },
        },
        // Gelen denemelerin sınavları ve yeni sınavlar seçicide görünsün.
        'gorunenler': {
          for (final deneme in denemeler) deneme.sablon.kimlik,
          for (final sinav in plan.yeniSinavlar) sinav.sablon.kimlik,
        }.toList(),
        // Hiç sınav değiştirilmediyse görünenlerin ilki seçilidir; yeni
        // görünenler gelince üst çubuk kendiliğinden başka sınava geçmesin.
        'secili': ilkAcilis ? null : seciliSablon.kimlik,
      });
    });
    try {
      await _bekleyeniYaz(_db);
    } catch (_) {
      // Kullanıcıya "yüklenemedi" denecek; sonraki açılışta yüklenmesin.
      await _bekleyenYukleme.delete(_db);
      rethrow;
    }
    await _yukle();
    notifyListeners();
  }

  /// Bekleyen yükleme varsa kayıtlarını tek işlemde yazar, sonra onu siler.
  /// Aynı kayıtları yeniden yazmak zararsızdır; yarıda kalırsa baştan yapılır.
  static Future<void> _bekleyeniYaz(Database db) async {
    if (await _bekleyenYukleme.get(db) == null) return;
    await db.transaction((islem) async {
      final yukleme = await _bekleyenYukleme.get(islem);
      if (yukleme == null) return; // başka sekme bitirdi
      for (final (depo, alan) in [
        (_denemeKayitlari, 'denemeler'),
        (_sinavKayitlari, 'sinavlar'),
      ]) {
        for (final MapEntry(key: kimlik, value: kayit)
            in (yukleme[alan] as Map).entries) {
          await depo
              .record(kimlik as String)
              .put(islem, (kayit as Map).cast<String, Object?>());
        }
      }
      final gorunenler = await _gorunenlerKaydi.get(islem);
      await _gorunenlerKaydi.put(
        islem,
        {
          if (gorunenler is List) ...gorunenler,
          ...yukleme['gorunenler'] as List,
        }.toList(),
      );
      if (yukleme['secili'] case final String secili) {
        await _seciliSinavKaydi.put(islem, secili);
      }
    });
    // Ayrı işlemde: aynı işlemde olsaydı silme satırı ötekilerden önce
    // yazılıp yükleme yarım kalabilirdi.
    await _bekleyenYukleme.delete(db);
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
