import 'package:material_ui/material_ui.dart';

import '../bilesenler/deneme_ekle_dugmesi.dart';
import '../bilesenler/net_grafigi.dart';
import '../bilesenler/sayfa.dart';
import '../modeller/deneme.dart';
import '../modeller/grafik_verisi.dart';
import '../modeller/sinav_sablonu.dart';
import '../veri/depo.dart';

/// Seçili sınavın denemelerinin çizgi grafiği.
class GrafikEkrani extends StatelessWidget {
  const GrafikEkrani({super.key});

  @override
  Widget build(BuildContext context) {
    final depo = DepoKapsami.izle(context);
    final denemeler = depo.seciliSinavinDenemeleri;
    return Sayfa(
      baslik: 'Grafik',
      aciklama: 'Deneme sonuçlarının zaman içinde nasıl değiştiğini gör.',
      dugmeler: [if (denemeler.isEmpty) const DenemeEkleDugmesi()],
      icerik: Card(
        clipBehavior: Clip.antiAlias,
        child: denemeler.isEmpty
            ? Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 48,
                ),
                child: Text(
                  'Kayıtlı ${depo.seciliSablon.ad} denemen yok. '
                  'İlk denemeni eklediğinde sonucun burada görünür.',
                  textAlign: TextAlign.center,
                ),
              )
            : _GrafikKarti(
                // Sınav değişince seçimler o sınav için baştan başlar.
                key: ValueKey(depo.seciliSablon.kimlik),
                sablon: depo.seciliSablon,
                denemeler: denemeler,
              ),
      ),
    );
  }
}

class _GrafikKarti extends StatefulWidget {
  const _GrafikKarti({
    super.key,
    required this.sablon,
    required this.denemeler,
  });

  final SinavSablonu sablon;
  final List<Deneme> denemeler;

  @override
  State<_GrafikKarti> createState() => _GrafikKartiState();
}

class _GrafikKartiState extends State<_GrafikKarti> {
  GrafikTuru _tur = GrafikTuru.toplam;
  GrafikOlcusu _olcu = GrafikOlcusu.net;
  bool _ortalama = true;

  /// Her türde açık olan çizgilerin anahtarları; hiç dokunulmadıysa yoktur.
  final Map<GrafikTuru, Set<String>> _acik = {};

  /// Türün açık çizgileri. Başlangıçta bölümlerin hepsi, derslerin ilki
  /// açıktır (dokuz ders birden okunmaz).
  List<GrafikCizgisi> _acikCizgiler(List<GrafikCizgisi> hepsi) {
    final acik = _acik[_tur];
    if (acik != null) {
      return [
        for (final cizgi in hepsi)
          if (acik.contains(cizgi.anahtar)) cizgi,
      ];
    }
    return _tur == GrafikTuru.ders ? [hepsi.first] : hepsi;
  }

  @override
  Widget build(BuildContext context) {
    final gecerliler = gecerliDenemeler(widget.denemeler);
    final gecersizSayisi = widget.denemeler.length - gecerliler.length;
    final turler = grafikTurleri(widget.sablon);
    final hepsi = grafikCizgileri(widget.sablon, _tur);
    final acik = _acikCizgiler(hepsi);
    final toplam = _tur == GrafikTuru.toplam;
    final ortalamaVar = toplam && gecerliler.length >= 3;

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 12,
            runSpacing: 8,
            children: [
              if (turler.length > 1)
                _Secim(
                  secenekler: {
                    for (final tur in turler)
                      tur: switch (tur) {
                        GrafikTuru.toplam => 'Toplam',
                        GrafikTuru.bolum => 'Bölüm',
                        GrafikTuru.ders => 'Ders',
                      },
                  },
                  secili: _tur,
                  secildi: (tur) => setState(() => _tur = tur),
                ),
              _Secim(
                secenekler: {
                  GrafikOlcusu.net: widget.sablon.yanlisKurali == 0
                      ? 'Doğru sayısı'
                      : 'Net',
                  GrafikOlcusu.yuzde: 'Yüzde',
                },
                secili: _olcu,
                secildi: (olcu) => setState(() => _olcu = olcu),
              ),
            ],
          ),
          if (!toplam || ortalamaVar)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (ortalamaVar)
                  _CizgiDugmesi(
                    isaret: const CizgiIsareti.ortalama(),
                    ad: 'Son 3 ortalaması',
                    acik: _ortalama,
                    degisti: (acik) => setState(() => _ortalama = acik),
                  ),
                if (!toplam)
                  for (final cizgi in hepsi)
                    _CizgiDugmesi(
                      isaret: CizgiIsareti(cizgi),
                      ad: cizgi.ad,
                      acik: acik.contains(cizgi),
                      degisti: (ac) => _cizgiyiDegistir(cizgi, acik, ac: ac),
                    ),
              ],
            ),
          if (gecerliler.isNotEmpty)
            NetGrafigi(
              sablon: widget.sablon,
              denemeler: gecerliler,
              cizgiler: acik,
              olcu: _olcu,
              ortalama: ortalamaVar && _ortalama,
            ),
          if (gecersizSayisi > 0) GecersizNotu(gecersizSayisi),
        ],
      ),
    );
  }

  void _cizgiyiDegistir(
    GrafikCizgisi cizgi,
    List<GrafikCizgisi> acik, {
    required bool ac,
  }) {
    // Son çizgi kapatılmaz; grafik boş kalmasın.
    if (!ac && acik.length == 1) return;
    final anahtarlar = {for (final acikOlan in acik) acikOlan.anahtar};
    setState(() {
      _acik[_tur] = ac
          ? {...anahtarlar, cizgi.anahtar}
          : anahtarlar.difference({cizgi.anahtar});
    });
  }
}

/// Yan yana seçeneklerden biri seçilen düğme grubu.
class _Secim<T> extends StatelessWidget {
  const _Secim({
    required this.secenekler,
    required this.secili,
    required this.secildi,
  });

  final Map<T, String> secenekler;
  final T secili;
  final ValueChanged<T> secildi;

  @override
  Widget build(BuildContext context) {
    final renkler = Theme.of(context).colorScheme;
    return SegmentedButton<T>(
      showSelectedIcon: false,
      style: SegmentedButton.styleFrom(
        selectedBackgroundColor: renkler.primaryContainer,
        selectedForegroundColor: renkler.onSurface,
        foregroundColor: renkler.onSurfaceVariant,
        side: BorderSide(color: renkler.outlineVariant),
      ),
      segments: [
        for (final MapEntry(key: deger, value: ad) in secenekler.entries)
          ButtonSegment(value: deger, label: Text(ad)),
      ],
      selected: {secili},
      onSelectionChanged: (secim) => secildi(secim.single),
    );
  }
}

/// Bir çizgiyi açıp kapatan düğme; rengiyle grafiğin açıklaması da olur.
class _CizgiDugmesi extends StatelessWidget {
  const _CizgiDugmesi({
    required this.isaret,
    required this.ad,
    required this.acik,
    required this.degisti,
  });

  final Widget isaret;
  final String ad;
  final bool acik;
  final ValueChanged<bool> degisti;

  @override
  Widget build(BuildContext context) {
    final renkler = Theme.of(context).colorScheme;
    return FilterChip(
      showCheckmark: false,
      selected: acik,
      onSelected: degisti,
      backgroundColor: renkler.surface,
      selectedColor: renkler.primaryContainer,
      side: BorderSide(
        color: acik ? renkler.secondary : renkler.outlineVariant,
      ),
      label: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          // Kapalı çizginin rengi de solar.
          Opacity(opacity: acik ? 1 : 0.4, child: isaret),
          Flexible(child: Text(ad, overflow: TextOverflow.ellipsis)),
        ],
      ),
      labelStyle: TextStyle(
        color: acik ? renkler.onSurface : renkler.onSurfaceVariant,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}
