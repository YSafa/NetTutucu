import 'dart:math';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../modeller/deneme.dart';
import '../modeller/grafik_verisi.dart';
import '../modeller/sinav_sablonu.dart';
import '../tema/renkler.dart';
import 'bicim.dart';

/// Denemelerin çizgi grafiği ve altında seçilen denemenin bilgileri.
/// Grafik ekranı ve ana sayfa aynı bileşeni kullanır.
class NetGrafigi extends StatefulWidget {
  const NetGrafigi({
    super.key,
    required this.sablon,
    required this.denemeler,
    this.cizgiler = const [GrafikCizgisi.toplam()],
    this.olcu = GrafikOlcusu.net,
    this.ortalama = false,
    this.yukseklik = 240,
    this.enAzAralik = 76,
  });

  /// Seçili sınavın güncel şablonu.
  final SinavSablonu sablon;

  /// Geçerli denemeler, eskiden yeniye; en az bir tane.
  final List<Deneme> denemeler;
  final List<GrafikCizgisi> cizgiler;
  final GrafikOlcusu olcu;

  /// Son 3 denemenin ortalaması da çizilsin mi? Yalnızca toplamda verilir.
  final bool ortalama;
  final double yukseklik;

  /// Bir denemeye ayrılan en az genişlik. Denemeler sığmazsa grafik yana
  /// kayar.
  final double enAzAralik;

  @override
  State<NetGrafigi> createState() => _NetGrafigiState();
}

class _NetGrafigiState extends State<NetGrafigi> {
  final _kaydirma = ScrollController();

  /// Bilgileri gösterilen denemenin kimliği. Adlar aynı olabildiği için ad
  /// tutulmaz.
  String? _secili;

  @override
  void dispose() {
    _kaydirma.dispose();
    super.dispose();
  }

  /// Uçtaki noktalar ve yazılar kesilmesin diye çizimin üstündeki ve
  /// altındaki boşluk.
  static const _pay = 12.0;

  /// Adların yüksekliği ve altlarındaki kaydırma çubuğunun yeri.
  static const _adYuksekligi = 24.0;
  static const _cubukYeri = 14.0;

  String _yaz(double? deger) =>
      widget.olcu == GrafikOlcusu.yuzde ? yuzdeYaz(deger) : netYaz(deger);

  GrafikEkseni _eksen(List<List<double?>> degerler) {
    final dolu = degerler.expand((cizgi) => cizgi).nonNulls;
    if (widget.olcu == GrafikOlcusu.yuzde) {
      return GrafikEkseni.sifirdan(dolu, 100);
    }
    // Eski denemelerin şablonunda soru sayısı farklı olabilir.
    final soruSayisi = [
      for (final cizgi in widget.cizgiler) ...[
        cizgi.soruSayisi(widget.sablon),
        for (final deneme in widget.denemeler) cizgi.soruSayisi(deneme.sablon),
      ],
    ].reduce(max);
    return widget.cizgiler.any((cizgi) => cizgi.toplamMi)
        ? GrafikEkseni.toplamNet(dolu, soruSayisi: soruSayisi)
        : GrafikEkseni.sifirdan(dolu, soruSayisi);
  }

  @override
  Widget build(BuildContext context) {
    final renkler = Theme.of(context).colorScheme;
    final degerler = [
      for (final cizgi in widget.cizgiler)
        [
          for (final deneme in widget.denemeler)
            cizgi.deger(deneme, widget.olcu),
        ],
    ];
    final ortalamalar = widget.ortalama
        ? son3Ortalamalari(degerler.first)
        : const <double?>[];
    final eksen = _eksen(degerler);
    final secili = widget.denemeler.indexWhere(
      (deneme) => deneme.kimlik == _secili,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Kaydırılan alanın dışında durduğu için hep yerinde kalır.
            _yEkseni(eksen, renkler),
            Expanded(
              child: LayoutBuilder(
                builder: (_, sinirlar) => _kayanAlan(
                  aralik: max(
                    widget.enAzAralik,
                    sinirlar.maxWidth / widget.denemeler.length,
                  ),
                  degerler: degerler,
                  ortalamalar: ortalamalar,
                  eksen: eksen,
                  secili: secili,
                  renkler: renkler,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _bilgiler(secili, degerler, ortalamalar, renkler),
      ],
    );
  }

  Widget _yEkseni(GrafikEkseni eksen, ColorScheme renkler) {
    return ExcludeSemantics(
      child: SizedBox(
        width: 40,
        height: widget.yukseklik + 2 * _pay,
        child: Stack(
          children: [
            for (final isaret in eksen.isaretler)
              Positioned(
                right: 6,
                top:
                    _pay +
                    widget.yukseklik *
                        (eksen.ust - isaret) /
                        (eksen.ust - eksen.alt),
                child: FractionalTranslation(
                  translation: const Offset(0, -0.5), // çizgiye ortala
                  child: Text(
                    _yaz(isaret.toDouble()),
                    style: TextStyle(
                      color: renkler.onSurfaceVariant,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _kayanAlan({
    required double aralik,
    required List<List<double?>> degerler,
    required List<double?> ortalamalar,
    required GrafikEkseni eksen,
    required int secili,
    required ColorScheme renkler,
  }) {
    final genislik = aralik * widget.denemeler.length;
    return ScrollConfiguration(
      // Bilgisayarda da fareyle tutup kaydırılabilsin.
      behavior: ScrollConfiguration.of(context).copyWith(
        scrollbars: false,
        dragDevices: PointerDeviceKind.values.toSet(),
      ),
      child: Scrollbar(
        controller: _kaydirma,
        thumbVisibility: true,
        child: SingleChildScrollView(
          controller: _kaydirma,
          scrollDirection: Axis.horizontal,
          // Ters liste sondan başlar: açılışta en yeni denemeler görünür.
          reverse: true,
          child: SizedBox(
            width: genislik,
            height: widget.yukseklik + 2 * _pay + _adYuksekligi + _cubukYeri,
            child: Stack(
              children: [
                Positioned(
                  left: 0,
                  right: 0,
                  top: _pay,
                  height: widget.yukseklik,
                  child: ExcludeSemantics(
                    child: LineChart(
                      _cizim(degerler, ortalamalar, eksen, secili, renkler),
                      duration: Duration.zero,
                    ),
                  ),
                ),
                // Her denemenin sütunu baştan sona dokunulabilir: noktaya tam
                // isabet gerekmez, en yakın deneme seçilir.
                // Material: dokunma gölgesi kaydırılan alanın dışına taşmaz.
                Material(
                  type: MaterialType.transparency,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final (sira, deneme) in widget.denemeler.indexed)
                        SizedBox(
                          width: aralik,
                          child: _sutun(
                            deneme,
                            secili: sira == secili,
                            renkler: renkler,
                            degerler: [
                              for (final cizgi in degerler) cizgi[sira],
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _sutun(
    Deneme deneme, {
    required bool secili,
    required ColorScheme renkler,
    required List<double?> degerler,
  }) {
    return Semantics(
      button: true,
      selected: secili,
      label: [
        deneme.ad,
        tarihYaz(context, deneme.tarih),
        for (final (sira, cizgi) in widget.cizgiler.indexed)
          '${cizgi.ad}: ${_yaz(degerler[sira])}',
      ].join(', '),
      excludeSemantics: true,
      onTap: () => _sec(deneme),
      child: InkWell(
        key: ValueKey('sutun_${deneme.kimlik}'),
        onTap: () => _sec(deneme),
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(4, 0, 4, _cubukYeri),
          child: Align(
            alignment: Alignment.bottomCenter,
            child: SizedBox(
              height: _adYuksekligi,
              child: _KisaAd(
                deneme.ad,
                stil: TextStyle(
                  color: secili ? renkler.onSurface : renkler.onSurfaceVariant,
                  fontSize: 12,
                  fontWeight: secili ? FontWeight.w800 : FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Denemenin bilgilerini gösterir; zaten gösteriliyorsa kapatır.
  void _sec(Deneme deneme) => setState(
    () => _secili = deneme.kimlik == _secili ? null : deneme.kimlik,
  );

  LineChartData _cizim(
    List<List<double?>> degerler,
    List<double?> ortalamalar,
    GrafikEkseni eksen,
    int secili,
    ColorScheme renkler,
  ) {
    List<FlSpot> noktalar(List<double?> cizgi) => [
      for (final (sira, deger) in cizgi.indexed)
        // Değer yoksa çizgi orada kesilir, nokta konmaz.
        deger == null ? FlSpot.nullSpot : FlSpot(sira.toDouble(), deger),
    ];

    return LineChartData(
      // Her deneme kendi sütununun ortasında durur.
      minX: -0.5,
      maxX: widget.denemeler.length - 0.5,
      minY: eksen.alt,
      maxY: eksen.ust,
      titlesData: const FlTitlesData(show: false), // yazıları biz koyuyoruz
      gridData: const FlGridData(show: false),
      borderData: FlBorderData(show: false),
      lineTouchData: const LineTouchData(enabled: false),
      extraLinesData: ExtraLinesData(
        extraLinesOnTop: false,
        horizontalLines: [
          for (final isaret in eksen.isaretler)
            HorizontalLine(
              y: isaret.toDouble(),
              // Eksiye inen grafikte 0 çizgisi belirgin olsun.
              color: isaret == 0 && eksen.alt < 0
                  ? renkler.outline
                  : renkler.outlineVariant,
              strokeWidth: 1,
            ),
        ],
        verticalLines: [
          if (secili >= 0)
            VerticalLine(
              x: secili.toDouble(),
              color: renkler.onSurfaceVariant,
              strokeWidth: 1,
              dashArray: [4, 4],
            ),
        ],
      ),
      lineBarsData: [
        if (ortalamalar.nonNulls.isNotEmpty)
          LineChartBarData(
            spots: noktalar(ortalamalar),
            color: _ortalamaRengi(renkler),
            barWidth: 2,
            dashArray: [6, 4],
            dotData: FlDotData(
              // Tam 3 denemede çizgi tek noktadır; küçük nokta onu gösterir.
              getDotPainter: (_, _, _, _) =>
                  FlDotCirclePainter(radius: 2, color: _ortalamaRengi(renkler)),
            ),
          ),
        for (final (sira, cizgi) in widget.cizgiler.indexed)
          if (degerler[sira].nonNulls.isNotEmpty)
            LineChartBarData(
              spots: noktalar(degerler[sira]),
              color: cizgiRengi(context, cizgi),
              barWidth: 2,
              isStrokeJoinRound: true,
              dashArray: _kesikli(context, cizgi) ? [5, 4] : null,
              dotData: FlDotData(
                getDotPainter: (nokta, _, _, _) {
                  final renk = cizgiRengi(context, cizgi);
                  // Seçili denemenin noktası büyür ve içi boşalır.
                  return nokta.x == secili
                      ? FlDotCirclePainter(
                          radius: 5,
                          color: renkler.surface,
                          strokeColor: renk,
                          strokeWidth: 4,
                        )
                      : FlDotCirclePainter(
                          radius: 4,
                          color: renk,
                          strokeColor: renkler.surface,
                          strokeWidth: 1.5,
                        );
                },
              ),
            ),
      ],
    );
  }

  /// Seçilen denemenin tam adı, yayını, tarihi ve çizgilerdeki değerleri.
  Widget _bilgiler(
    int secili,
    List<List<double?>> degerler,
    List<double?> ortalamalar,
    ColorScheme renkler,
  ) {
    final soluk = TextStyle(color: renkler.onSurfaceVariant);
    if (secili < 0) {
      return Text('Bilgilerini görmek için bir denemeye dokun.', style: soluk);
    }
    final deneme = widget.denemeler[secili];
    final yuzde = widget.olcu == GrafikOlcusu.yuzde;
    return Semantics(
      liveRegion: true, // ekran okuyucu seçilen denemeyi okusun
      child: Container(
        key: const ValueKey('grafik_bilgileri'),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: renkler.secondaryContainer,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 4,
          children: [
            Text(
              deneme.ad,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
            ),
            Text(
              [?deneme.yayin, tarihYaz(context, deneme.tarih)].join(' · '),
              style: soluk,
            ),
            const SizedBox(height: 4),
            Wrap(
              spacing: 20,
              runSpacing: 6,
              children: [
                for (final (sira, cizgi) in widget.cizgiler.indexed)
                  _Deger(
                    isaret: CizgiIsareti(cizgi),
                    ad: cizgi.toplamMi
                        ? 'Toplam ${yuzde ? 'yüzde' : netBirimi(deneme.sablon)}'
                        : cizgi.ad,
                    deger: degerler[sira][secili] == null
                        ? 'bu denemede eksik'
                        : _yaz(degerler[sira][secili]),
                  ),
                if (ortalamalar.isNotEmpty && ortalamalar[secili] != null)
                  _Deger(
                    isaret: const CizgiIsareti.ortalama(),
                    ad: 'Son 3 ortalaması',
                    deger: _yaz(ortalamalar[secili]),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

Color cizgiRengi(BuildContext context, GrafikCizgisi cizgi) => cizgi.toplamMi
    ? Theme.of(context).colorScheme.secondary
    : Theme.of(context).extension<GrafikRenkleri>()!.renk(cizgi.sira);

bool _kesikli(BuildContext context, GrafikCizgisi cizgi) =>
    !cizgi.toplamMi &&
    Theme.of(context).extension<GrafikRenkleri>()!.kesikli(cizgi.sira);

Color _ortalamaRengi(ColorScheme renkler) =>
    renkler.onSurfaceVariant.withValues(alpha: 0.55);

/// Bir çizginin rengini ve biçimini (düz/kesikli) gösteren küçük örnek.
class CizgiIsareti extends StatelessWidget {
  const CizgiIsareti(GrafikCizgisi this.cizgi, {super.key});

  /// Son 3 denemenin ortalaması.
  const CizgiIsareti.ortalama({super.key}) : cizgi = null;

  final GrafikCizgisi? cizgi;

  @override
  Widget build(BuildContext context) {
    final cizgi = this.cizgi;
    final renk = cizgi == null
        ? _ortalamaRengi(Theme.of(context).colorScheme)
        : cizgiRengi(context, cizgi);
    final parca = cizgi == null || _kesikli(context, cizgi) ? 2 : 1;
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 4,
      children: [
        for (var i = 0; i < parca; i++)
          Container(
            width: parca == 1 ? 16 : 6,
            height: 4,
            decoration: BoxDecoration(
              color: renk,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
      ],
    );
  }
}

class _Deger extends StatelessWidget {
  const _Deger({required this.isaret, required this.ad, required this.deger});

  final Widget isaret;
  final String ad;
  final String deger;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [
        isaret,
        Flexible(
          child: Text.rich(
            TextSpan(
              text: '$ad ',
              children: [
                TextSpan(
                  text: deger,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Sığmayan adı kısaltır ama sonundaki numarayı korur ("Özdebir Tür… 12");
/// denemeler çoğu zaman yalnızca numarasıyla ayrılır.
class _KisaAd extends StatelessWidget {
  const _KisaAd(this.ad, {required this.stil});

  final String ad;
  final TextStyle stil;

  static final _numarali = RegExp(r'^(.+?)\s+(\d{1,5})$');

  @override
  Widget build(BuildContext context) {
    final eslesme = _numarali.firstMatch(ad);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: 3,
      children: [
        Flexible(
          child: Text(
            eslesme?[1] ?? ad,
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.ellipsis,
            style: stil,
          ),
        ),
        if (eslesme != null) Text(eslesme[2]!, maxLines: 1, style: stil),
      ],
    );
  }
}

/// Geçersiz oldukları için grafikte yer almayan denemelerin notu.
class GecersizNotu extends StatelessWidget {
  const GecersizNotu(this.sayi, {super.key});

  final int sayi;

  @override
  Widget build(BuildContext context) {
    return Text(
      '$sayi deneme geçersiz olduğu için gösterilmiyor. '
      'Geçmiş\'ten düzeltebilirsin.',
      style: TextStyle(color: Theme.of(context).colorScheme.error),
    );
  }
}
