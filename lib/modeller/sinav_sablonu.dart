/// Sınavdaki tek bir ders.
class Ders {
  const Ders(this.kimlik, this.ad, this.soruSayisi);

  /// Addan bağımsız, değişmeyen kimlik (ör. "tyt_turkce").
  /// Kayıtlar buna bağlanır; ad değişse bile kimlik DEĞİŞTİRİLMEZ.
  final String kimlik;
  final String ad;
  final int soruSayisi;

  // kaydaCevir/kayittan: şablonun kopyası denemeyle birlikte saklanır.
  Map<String, Object?> kaydaCevir() => {
    'kimlik': kimlik,
    'ad': ad,
    'soruSayisi': soruSayisi,
  };

  factory Ders.kayittan(Map kayit) => Ders(
    kayit['kimlik'] as String,
    kayit['ad'] as String,
    kayit['soruSayisi'] as int,
  );
}

/// Derslerin toplandığı bölüm. Tek dersli bölümde ad, dersin adıyla aynıdır.
class Bolum {
  const Bolum(this.ad, this.dersler);

  final String ad;
  final List<Ders> dersler;

  int get soruSayisi =>
      dersler.fold(0, (toplam, ders) => toplam + ders.soruSayisi);

  Map<String, Object?> kaydaCevir() => {
    'ad': ad,
    'dersler': [for (final ders in dersler) ders.kaydaCevir()],
  };

  factory Bolum.kayittan(Map kayit) => Bolum(kayit['ad'] as String, [
    for (final ders in kayit['dersler'] as List) Ders.kayittan(ders as Map),
  ]);
}

/// Bir sınavın bölümlerini, derslerini ve yanlış kuralını tanımlar.
class SinavSablonu {
  const SinavSablonu({
    required this.kimlik,
    required this.ad,
    required this.yanlisKurali,
    required this.bolumler,
  }) : assert(yanlisKurali >= 0);

  /// Addan bağımsız, değişmeyen kimlik (ör. "tyt"). DEĞİŞTİRİLMEZ.
  final String kimlik;
  final String ad;

  /// Kaç yanlışın bir doğruyu götürdüğü; 0 ise yanlış doğruyu götürmez.
  final int yanlisKurali;
  final List<Bolum> bolumler;

  /// Bütün bölümlerin dersleri, sırasıyla.
  Iterable<Ders> get dersler => bolumler.expand((bolum) => bolum.dersler);

  int get soruSayisi =>
      bolumler.fold(0, (toplam, bolum) => toplam + bolum.soruSayisi);

  Map<String, Object?> kaydaCevir() => {
    'kimlik': kimlik,
    'ad': ad,
    'yanlisKurali': yanlisKurali,
    'bolumler': [for (final bolum in bolumler) bolum.kaydaCevir()],
  };

  factory SinavSablonu.kayittan(Map kayit) {
    final yanlisKurali = kayit['yanlisKurali'] as int;
    // Yukarıdaki assert yayınlanan uygulamada çalışmaz; bozuk kayıt burada
    // yakalanmazsa yanlışlar neti artırırdı.
    if (yanlisKurali < 0) {
      throw FormatException('Yanlış kuralı eksi olamaz: $yanlisKurali');
    }
    return SinavSablonu(
      kimlik: kayit['kimlik'] as String,
      ad: kayit['ad'] as String,
      yanlisKurali: yanlisKurali,
      bolumler: [
        for (final bolum in kayit['bolumler'] as List)
          Bolum.kayittan(bolum as Map),
      ],
    );
  }
}

/// İki adın aynı sayılıp sayılmayacağını bulmak için adın sade hali: baştaki,
/// sondaki ve fazladan boşluklar atılır, harfler Türkçe kurala göre küçülür
/// (Dart'ın kendi çevirisi "I" harfini "i" yapıyor).
String adAnahtari(String ad) => ad
    .trim()
    .replaceAll(RegExp(r'\s+'), ' ')
    .replaceAll('I', 'ı')
    .replaceAll('İ', 'i')
    .toLowerCase();

/// Formdaki ders satırlarını bölümlere toplar. Bölüm adı aynı olan dersler,
/// ilkinin yerinde tek bölüm olur. Bölümü boş olan ders kendi adıyla ayrı bir
/// bölümdür.
List<Bolum> bolumlereTopla(Iterable<({Ders ders, String bolum})> satirlar) {
  final bolumler = <Bolum>[];
  final adliBolumler = <String, Bolum>{};
  for (final (:ders, bolum: yazilan) in satirlar) {
    final ad = yazilan.trim();
    if (ad.isEmpty) {
      bolumler.add(Bolum(ders.ad, [ders]));
      continue;
    }
    final bolum = adliBolumler.putIfAbsent(adAnahtari(ad), () {
      final yeni = Bolum(ad, []);
      bolumler.add(yeni);
      return yeni;
    });
    bolum.dersler.add(ders);
  }
  return bolumler;
}

/// Uygulamayla gelen sınavlar. Kaynak: PLAN.md "Şablonlar" tablosu.
const List<SinavSablonu> hazirSablonlar = [
  SinavSablonu(
    kimlik: 'tyt',
    ad: 'TYT',
    yanlisKurali: 4,
    bolumler: [
      Bolum('Türkçe', [Ders('tyt_turkce', 'Türkçe', 40)]),
      Bolum('Sosyal', [
        Ders('tyt_tarih', 'Tarih', 5),
        Ders('tyt_cografya', 'Coğrafya', 5),
        Ders('tyt_felsefe', 'Felsefe', 5),
        Ders('tyt_din', 'Din/Ek Felsefe', 5),
      ]),
      Bolum('Matematik', [Ders('tyt_matematik', 'Matematik', 40)]),
      Bolum('Fen', [
        Ders('tyt_fizik', 'Fizik', 7),
        Ders('tyt_kimya', 'Kimya', 7),
        Ders('tyt_biyoloji', 'Biyoloji', 6),
      ]),
    ],
  ),
  SinavSablonu(
    kimlik: 'ayt_sayisal',
    ad: 'AYT Sayısal',
    yanlisKurali: 4,
    bolumler: [
      Bolum('Matematik', [Ders('ayt_sayisal_matematik', 'Matematik', 40)]),
      Bolum('Fen', [
        Ders('ayt_sayisal_fizik', 'Fizik', 14),
        Ders('ayt_sayisal_kimya', 'Kimya', 13),
        Ders('ayt_sayisal_biyoloji', 'Biyoloji', 13),
      ]),
    ],
  ),
  SinavSablonu(
    kimlik: 'ayt_esit_agirlik',
    ad: 'AYT Eşit Ağırlık',
    yanlisKurali: 4,
    bolumler: [
      Bolum('Matematik', [Ders('ayt_esit_agirlik_matematik', 'Matematik', 40)]),
      Bolum('Edebiyat-Sosyal 1', [
        Ders('ayt_esit_agirlik_edebiyat', 'Edebiyat', 24),
        Ders('ayt_esit_agirlik_tarih_1', 'Tarih-1', 10),
        Ders('ayt_esit_agirlik_cografya_1', 'Coğrafya-1', 6),
      ]),
    ],
  ),
  SinavSablonu(
    kimlik: 'ayt_sozel',
    ad: 'AYT Sözel',
    yanlisKurali: 4,
    bolumler: [
      Bolum('Edebiyat-Sosyal 1', [
        Ders('ayt_sozel_edebiyat', 'Edebiyat', 24),
        Ders('ayt_sozel_tarih_1', 'Tarih-1', 10),
        Ders('ayt_sozel_cografya_1', 'Coğrafya-1', 6),
      ]),
      Bolum('Sosyal 2', [
        Ders('ayt_sozel_tarih_2', 'Tarih-2', 11),
        Ders('ayt_sozel_cografya_2', 'Coğrafya-2', 11),
        Ders('ayt_sozel_felsefe', 'Felsefe Grubu', 12),
        Ders('ayt_sozel_din', 'Din/Ek Felsefe', 6),
      ]),
    ],
  ),
  SinavSablonu(
    kimlik: 'ydt',
    ad: 'YDT',
    yanlisKurali: 4,
    bolumler: [
      Bolum('Yabancı Dil', [Ders('ydt_yabanci_dil', 'Yabancı Dil', 80)]),
    ],
  ),
  SinavSablonu(
    kimlik: 'lgs',
    ad: 'LGS',
    yanlisKurali: 3,
    bolumler: [
      Bolum('Sözel', [
        Ders('lgs_turkce', 'Türkçe', 20),
        Ders('lgs_inkilap', 'İnkılap', 10),
        Ders('lgs_din', 'Din', 10),
        Ders('lgs_yabanci_dil', 'Yabancı Dil', 10),
      ]),
      Bolum('Sayısal', [
        Ders('lgs_matematik', 'Matematik', 20),
        Ders('lgs_fen', 'Fen', 20),
      ]),
    ],
  ),
  SinavSablonu(
    kimlik: 'kpss',
    ad: 'KPSS',
    yanlisKurali: 4,
    bolumler: [
      Bolum('Genel Yetenek', [
        Ders('kpss_turkce', 'Türkçe', 30),
        Ders('kpss_matematik', 'Matematik', 30),
      ]),
      Bolum('Genel Kültür', [
        Ders('kpss_tarih', 'Tarih', 27),
        Ders('kpss_cografya', 'Coğrafya', 18),
        Ders('kpss_vatandaslik', 'Vatandaşlık', 9),
        Ders('kpss_guncel', 'Güncel', 6),
      ]),
    ],
  ),
  SinavSablonu(
    kimlik: 'ales',
    ad: 'ALES',
    yanlisKurali: 4,
    bolumler: [
      Bolum('Sayısal', [Ders('ales_sayisal', 'Sayısal', 50)]),
      Bolum('Sözel', [Ders('ales_sozel', 'Sözel', 50)]),
    ],
  ),
  SinavSablonu(
    kimlik: 'dgs',
    ad: 'DGS',
    yanlisKurali: 4,
    bolumler: [
      Bolum('Sayısal', [Ders('dgs_sayisal', 'Sayısal', 50)]),
      Bolum('Sözel', [Ders('dgs_sozel', 'Sözel', 50)]),
    ],
  ),
  SinavSablonu(
    kimlik: 'yds',
    ad: 'YDS',
    yanlisKurali: 0,
    bolumler: [
      Bolum('Yabancı Dil', [Ders('yds_yabanci_dil', 'Yabancı Dil', 80)]),
    ],
  ),
  SinavSablonu(
    kimlik: 'yokdil',
    ad: 'YÖKDİL',
    yanlisKurali: 0,
    bolumler: [
      Bolum('Yabancı Dil', [Ders('yokdil_yabanci_dil', 'Yabancı Dil', 80)]),
    ],
  ),
];
