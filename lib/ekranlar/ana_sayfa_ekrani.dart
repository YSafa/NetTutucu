import 'package:material_ui/material_ui.dart';

import '../bilesenler/bicim.dart';
import '../bilesenler/deneme_ekle_dugmesi.dart';
import '../bilesenler/net_grafigi.dart';
import '../bilesenler/sayfa.dart';
import '../modeller/deneme.dart';
import '../modeller/grafik_verisi.dart';
import '../modeller/sinav_sablonu.dart';
import '../veri/depo.dart';

/// Açılışta görünen özet: son deneme, son 3 ortalaması ve küçük grafik.
class AnaSayfaEkrani extends StatelessWidget {
  const AnaSayfaEkrani({super.key});

  /// Küçük grafikte gösterilen en çok deneme sayısı.
  static const _grafikSiniri = 6;

  @override
  Widget build(BuildContext context) {
    final depo = DepoKapsami.izle(context);
    final sablon = depo.seciliSablon;
    final denemeler = depo.seciliSinavinDenemeleri;
    final dogruSayisi = sablon.yanlisKurali == 0;

    return Sayfa(
      baslik: 'Ana sayfa',
      aciklama: dogruSayisi
          ? 'Deneme sonuçların ve doğru sayılarındaki değişim bir arada.'
          : 'Deneme sonuçların ve net gelişimin bir arada.',
      dugmeler: const [DenemeEkleDugmesi()],
      icerik: denemeler.isEmpty
          ? Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 48,
                ),
                child: Text(
                  'Henüz ${sablon.ad} denemen yok. İlk denemeni ekle; '
                  'özetin ve grafiğin burada yer alsın.',
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                _ozet(context, sablon, denemeler),
                _kucukGrafik(sablon, denemeler),
              ],
            ),
    );
  }

  Widget _ozet(
    BuildContext context,
    SinavSablonu sablon,
    List<Deneme> denemeler,
  ) {
    final ozet = NetOzeti(denemeler);
    final son = denemeler.last;
    // IntrinsicHeight: iki kart, yazıları farklı uzunlukta olsa da eşit boyda.
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Expanded(
            child: _OzetKarti(
              key: const ValueKey('son_deneme'),
              baslik: 'Son deneme',
              deger: ozet.sonNet,
              // Sınavın kuralı sonradan değişmiş olabilir.
              birim: netBirimi(son.sablon),
              vurgulu: true,
              altYazilar: [
                son.ad,
                tarihYaz(context, son.tarih),
                if (ozet.sonNet == null)
                  'Sayıları geçersiz; Geçmiş\'ten düzelt.'
                else
                  _farkMetni(ozet.fark),
              ],
            ),
          ),
          Expanded(
            child: _OzetKarti(
              key: const ValueKey('son_3_ortalamasi'),
              baslik: 'Son 3 ortalaması',
              deger: ozet.ortalama,
              birim: netBirimi(sablon),
              altYazilar: [
                if (ozet.ortalama == null) 'En az 3 deneme gerekir.',
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Bir önceki denemeyle fark. İşaret yazıyla da belli olur; renge gerek yok.
  static String _farkMetni(double? fark) {
    if (fark == null) return 'Karşılaştıracak önceki deneme yok.';
    final metin = netYaz(fark.abs());
    if (metin == '0') return 'Öncekiyle aynı';
    return fark > 0 ? 'Öncekinden $metin fazla' : 'Öncekinden $metin az';
  }

  Widget _kucukGrafik(SinavSablonu sablon, List<Deneme> denemeler) {
    final gecerliler = gecerliDenemeler(denemeler);
    final gecersizSayisi = denemeler.length - gecerliler.length;
    final gosterilen = gecerliler.length <= _grafikSiniri
        ? gecerliler
        : gecerliler.sublist(gecerliler.length - _grafikSiniri);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            Text(
              gosterilen.length < 2
                  ? 'Toplam ${netBirimi(sablon)}'
                  : 'Son ${gosterilen.length} deneme · '
                        'Toplam ${netBirimi(sablon)}',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            if (gosterilen.isNotEmpty)
              NetGrafigi(
                key: ValueKey(sablon.kimlik),
                sablon: sablon,
                denemeler: gosterilen,
                yukseklik: 150,
                enAzAralik: 0, // altı deneme her ekrana sığar, kaymaz
              ),
            if (gecersizSayisi > 0) GecersizNotu(gecersizSayisi),
          ],
        ),
      ),
    );
  }
}

class _OzetKarti extends StatelessWidget {
  const _OzetKarti({
    super.key,
    required this.baslik,
    required this.deger,
    required this.birim,
    required this.altYazilar,
    this.vurgulu = false,
  });

  final String baslik;
  final double? deger;
  final String birim;
  final List<String> altYazilar;
  final bool vurgulu;

  @override
  Widget build(BuildContext context) {
    final renkler = Theme.of(context).colorScheme;
    final soluk = TextStyle(color: renkler.onSurfaceVariant);
    return Card(
      color: vurgulu ? renkler.secondaryContainer : null,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(baslik, style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.end,
              spacing: 6,
              children: [
                Text(
                  netYaz(deger),
                  style: const TextStyle(
                    fontSize: 34,
                    height: 1.1,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -1,
                  ),
                ),
                Text(birim, style: soluk),
              ],
            ),
            const SizedBox(height: 8),
            for (final yazi in altYazilar)
              Text(
                yazi,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: soluk,
              ),
          ],
        ),
      ),
    );
  }
}
