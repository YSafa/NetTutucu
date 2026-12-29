import 'package:material_ui/material_ui.dart';

import '../bilesenler/bicim.dart';
import '../bilesenler/deneme_ekle_dugmesi.dart';
import '../bilesenler/sayfa.dart';
import '../modeller/deneme.dart';
import '../modeller/net_hesabi.dart';
import '../modeller/sinav_sablonu.dart';
import '../uygulama.dart';
import '../veri/depo.dart';

/// Seçili sınavın kayıtlı denemeleri. Bir denemeye dokununca ders sonuçları
/// satırın altında açılır; düzenleme ve silme de oradadır.
class GecmisEkrani extends StatefulWidget {
  const GecmisEkrani({super.key});

  @override
  State<GecmisEkrani> createState() => _GecmisEkraniState();
}

class _GecmisEkraniState extends State<GecmisEkrani> {
  /// Detayı açık olan denemenin kimliği; aynı anda yalnızca biri açıktır.
  String? _acik;

  Future<void> _sil(Deneme deneme) async {
    final depo = DepoKapsami.oku(context);
    final mesajlar = ScaffoldMessenger.of(context);
    final onay = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Deneme silinsin mi?'),
        content: Text('"${deneme.ad}" geçmişten silinecek.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Vazgeç'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            child: const Text('Denemeyi sil'),
          ),
        ],
      ),
    );
    if (onay != true) return;

    if (!await _dene(
      () => depo.denemeSil(deneme),
      mesajlar,
      'Deneme silinemedi. Tekrar dene.',
    )) {
      return;
    }
    if (mounted) setState(() => _acik = null);

    mesajlar
      // Önceki mesaj beklemesin; "Geri al" hep son silinen içindir.
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: const Text('Deneme silindi.'),
          duration: const Duration(seconds: 6),
          // Düğmeli mesajlar yoksa kendiliğinden kapanmaz.
          persist: false,
          action: SnackBarAction(
            label: 'Geri al',
            // Aynı deneme aynı kimlik ve eklenme zamanıyla yazılır; bu yüzden
            // listedeki eski yerine ve kendi sınavına döner.
            onPressed: () => _dene(
              () => depo.denemeKaydet(deneme),
              mesajlar,
              'Deneme geri alınamadı.',
            ),
          ),
        ),
      );
  }

  /// İşlemi yapar; başarısız olursa kullanıcıya [hataMesaji] gösterir.
  static Future<bool> _dene(
    Future<void> Function() islem,
    ScaffoldMessengerState mesajlar,
    String hataMesaji,
  ) async {
    try {
      await islem();
      return true;
    } catch (hata, iz) {
      FlutterError.reportError(FlutterErrorDetails(exception: hata, stack: iz));
      mesajlar.showSnackBar(SnackBar(content: Text(hataMesaji)));
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final depo = DepoKapsami.izle(context);
    // Depo eskiden yeniye verir; listede en yeni üstte dursun.
    final denemeler = depo.seciliSinavinDenemeleri.reversed.toList();

    return Sayfa(
      baslik: 'Geçmiş',
      aciklama: 'Denemelerini incele ve ders sonuçlarına ulaş.',
      dugmeler: const [DenemeEkleDugmesi()],
      icerik: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          if (depo.okunamayanSayisi > 0)
            Text(
              '${depo.okunamayanSayisi} kayıt okunamadı, silinmedi.',
              style: TextStyle(
                color: Theme.of(context).colorScheme.error,
                fontWeight: FontWeight.w600,
              ),
            ),
          _liste(depo, denemeler),
        ],
      ),
    );
  }

  Widget _liste(Depo depo, List<Deneme> denemeler) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: denemeler.isEmpty
          ? Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 48),
              child: Text(
                'Kayıtlı ${depo.seciliSablon.ad} denemen yok.',
                textAlign: TextAlign.center,
              ),
            )
          : LayoutBuilder(
              builder: (_, sinirlar) {
                // Yer varsa sütunlu tablo, telefonda iki satırlık özet.
                final genis = sinirlar.maxWidth >= 640;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (genis) _TabloBasligi(netBirimi(depo.seciliSablon)),
                    for (final (sira, deneme) in denemeler.indexed) ...[
                      if (genis || sira > 0) const Divider(height: 1),
                      _DenemeSatiri(
                        key: ValueKey(deneme.kimlik),
                        deneme: deneme,
                        genis: genis,
                        acik: deneme.kimlik == _acik,
                        dokunuldu: () => setState(
                          () => _acik = deneme.kimlik == _acik
                              ? null
                              : deneme.kimlik,
                        ),
                      ),
                      if (deneme.kimlik == _acik)
                        _Detay(
                          deneme: deneme,
                          genis: genis,
                          sil: () => _sil(deneme),
                        ),
                    ],
                  ],
                );
              },
            ),
    );
  }
}

/// Tablo başlığı ile satırların sütunları aynı hizada dursun diye
/// genişlikler tek yerde tutulur.
class _TabloSatiri extends StatelessWidget {
  const _TabloSatiri({
    required this.ad,
    required this.yayin,
    required this.tarih,
    required this.net,
    this.ok,
  });

  final Widget ad, yayin, tarih, net;
  final Widget? ok;

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: 16,
      children: [
        Expanded(flex: 3, child: ad),
        Expanded(flex: 2, child: yayin),
        SizedBox(width: 100, child: tarih),
        SizedBox(width: 144, child: net),
        SizedBox(width: 24, child: ok),
      ],
    );
  }
}

class _TabloBasligi extends StatelessWidget {
  const _TabloBasligi(this.birim);

  final String birim;

  @override
  Widget build(BuildContext context) {
    final renkler = Theme.of(context).colorScheme;
    final stil = TextStyle(
      color: renkler.onSurfaceVariant,
      fontWeight: FontWeight.w700,
    );
    return Container(
      color: renkler.surfaceContainerLow,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: _TabloSatiri(
        ad: Text('Deneme adı', style: stil),
        yayin: Text('Yayın', style: stil),
        tarih: Text('Tarih', style: stil),
        net: Text('Toplam $birim', textAlign: TextAlign.end, style: stil),
      ),
    );
  }
}

/// Listedeki tek deneme. Dokununca detayı açılır veya kapanır.
class _DenemeSatiri extends StatelessWidget {
  const _DenemeSatiri({
    super.key,
    required this.deneme,
    required this.genis,
    required this.acik,
    required this.dokunuldu,
  });

  final Deneme deneme;
  final bool genis;
  final bool acik;
  final VoidCallback dokunuldu;

  @override
  Widget build(BuildContext context) {
    final renkler = Theme.of(context).colorScheme;
    final soluk = TextStyle(color: renkler.onSurfaceVariant);
    final tarih = tarihYaz(context, deneme.tarih);
    final yayin = deneme.yayin;

    final ad = Text(
      deneme.ad,
      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
    );
    final net = Text(
      netYaz(deneme.toplamNet),
      textAlign: TextAlign.end,
      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
    );
    final ok = Icon(
      acik ? Icons.expand_less : Icons.expand_more,
      color: renkler.onSurfaceVariant,
    );

    return Semantics(
      button: true,
      expanded: acik,
      child: InkWell(
        onTap: dokunuldu,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          child: genis
              ? _TabloSatiri(
                  ad: ad,
                  yayin: Text(yayin ?? '—', style: soluk),
                  tarih: Text(tarih, style: soluk),
                  net: net,
                  ok: ok,
                )
              : Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 2,
                        children: [
                          ad,
                          if (yayin != null) Text(yayin, style: soluk),
                          Text(tarih, style: soluk),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        net,
                        Text(netBirimi(deneme.sablon), style: soluk),
                      ],
                    ),
                    const SizedBox(width: 8),
                    ok,
                  ],
                ),
        ),
      ),
    );
  }
}

/// Açılan denemenin bölüm ve ders sonuçları, düzenle ve sil düğmeleri.
class _Detay extends StatelessWidget {
  const _Detay({required this.deneme, required this.genis, required this.sil});

  final Deneme deneme;
  final bool genis;
  final VoidCallback sil;

  @override
  Widget build(BuildContext context) {
    final renkler = Theme.of(context).colorScheme;
    final sayiEni = FixedColumnWidth(genis ? 96 : 48);
    return Container(
      color: renkler.secondaryContainer,
      padding: EdgeInsets.symmetric(horizontal: genis ? 20 : 12, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              const Text(
                'Ders sonuçları',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
              Wrap(
                spacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: () => Navigator.pushNamed(
                      context,
                      Adresler.denemeDuzenle(deneme.kimlik),
                    ),
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: const Text('Düzenle'),
                  ),
                  OutlinedButton.icon(
                    onPressed: sil,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: renkler.error,
                    ),
                    icon: const Icon(Icons.delete_outline, size: 18),
                    label: const Text('Sil'),
                  ),
                ],
              ),
            ],
          ),
          Table(
            columnWidths: {
              0: const FlexColumnWidth(),
              1: sayiEni,
              2: sayiEni,
              3: sayiEni,
              4: FixedColumnWidth(genis ? 112 : 56),
            },
            defaultVerticalAlignment: TableCellVerticalAlignment.middle,
            children: [_baslik(renkler), ..._satirlar(renkler)],
          ),
        ],
      ),
    );
  }

  TableRow _baslik(ColorScheme renkler) {
    final stil = TextStyle(color: renkler.onSurfaceVariant);
    final sonSutun = deneme.sablon.yanlisKurali == 0 ? 'Doğru sayısı' : 'Net';
    return TableRow(
      children: [
        Text('Ders', style: stil),
        for (final metin in ['Doğru', 'Yanlış', 'Boş', sonSutun])
          Text(metin, textAlign: TextAlign.end, style: stil),
      ],
    );
  }

  /// Her bölüm için bir toplam satırı, altında dersleri. Tek dersli bölümde
  /// ders satırı aynı adı ve sayıları tekrarlayacağı için yazılmaz.
  Iterable<TableRow> _satirlar(ColorScheme renkler) sync* {
    final sonuclar = {
      for (final sonuc in deneme.sonuclar) sonuc.ders.kimlik: sonuc,
    };
    for (final bolum in deneme.sablon.bolumler) {
      yield _satir(
        bolum.ad,
        bolum.dersler,
        sonuclar,
        bolumCizgisi: renkler.outlineVariant,
      );
      if (bolum.dersler.length == 1 && bolum.dersler.single.ad == bolum.ad) {
        continue;
      }
      for (final ders in bolum.dersler) {
        yield _satir(ders.ad, [ders], sonuclar);
      }
    }
  }

  /// Verilen derslerin toplamını gösteren satır. [bolumCizgisi] verilirse
  /// bölüm satırıdır: üstüne çizgi çekilir, kalın yazılır.
  TableRow _satir(
    String ad,
    List<Ders> dersler,
    Map<String, DersSonucu> sonuclar, {
    Color? bolumCizgisi,
  }) {
    final bolum = bolumCizgisi != null;
    final stil = TextStyle(
      fontWeight: bolum ? FontWeight.w800 : FontWeight.w500,
    );
    // Kayıtta sayısı eksik ders varsa toplam da bilinemez.
    String topla(int Function(DersSonucu) sayi) {
      var toplam = 0;
      for (final ders in dersler) {
        final sonuc = sonuclar[ders.kimlik];
        if (sonuc == null) return '—';
        toplam += sayi(sonuc);
      }
      return '$toplam';
    }

    final net = deneme.netBul(dersler.map((ders) => ders.kimlik));

    return TableRow(
      decoration: bolum
          ? BoxDecoration(
              border: Border(top: BorderSide(color: bolumCizgisi)),
            )
          : null,
      children: [
        Padding(
          // Dersler bölümünün altında biraz içeriden başlar.
          padding: EdgeInsets.fromLTRB(bolum ? 0 : 12, 7, 4, 7),
          child: Text(ad, style: stil),
        ),
        for (final metin in [
          topla((sonuc) => sonuc.dogru),
          topla((sonuc) => sonuc.yanlis),
          // Net geçersizse boş sayısı da anlamsızdır (eksi çıkabilir).
          net == null ? '—' : topla((sonuc) => sonuc.bos),
          netYaz(net),
        ])
          Text(metin, textAlign: TextAlign.end, style: stil),
      ],
    );
  }
}
