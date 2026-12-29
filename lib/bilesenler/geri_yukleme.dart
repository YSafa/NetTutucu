import 'package:material_ui/material_ui.dart';

import '../modeller/deneme.dart';
import '../modeller/yedek.dart';
import '../modeller/yukleme_plani.dart';
import '../veri/depo.dart';
import '../veri/dosya_islemleri.dart';
import 'bicim.dart';
import 'islemler.dart';

/// Yedek dosyası seçtirir, özetini gösterir ve onaylanırsa yükler. Yeni bir
/// şey yüklendiyse true döner.
Future<bool> yedektenGeriYukle(BuildContext context) async {
  final depo = DepoKapsami.oku(context);
  final mesajlar = ScaffoldMessenger.of(context);

  final Yedek yedek;
  final YuklemePlani plan;
  try {
    // On binlerce denemelik yedek bile bundan küçüktür.
    final baytlar = await dosyaIslemleri.sec(enBuyuk: 50 * 1024 * 1024);
    if (baytlar == null) return false;
    yedek = yedekOku(baytlar, bugun: DateTime.now());
    plan = await depo.yuklemePlani(yedek);
  } catch (hata, iz) {
    final mesaj = switch (hata) {
      YedekHatasi(:final mesaj) => mesaj,
      DosyaCokBuyukHatasi() =>
        'Bu dosya bir Net Tutucu yedeği olamayacak kadar büyük.',
      _ => 'Dosya okunamadı. Tekrar dene veya başka bir dosya seç.',
    };
    if (hata is! YedekHatasi && hata is! DosyaCokBuyukHatasi) {
      FlutterError.reportError(FlutterErrorDetails(exception: hata, stack: iz));
    }
    if (context.mounted) {
      await bilgiVer(
        context,
        'Yedek yüklenemedi',
        '$mesaj\n\nKayıtların değişmedi.',
      );
    }
    return false;
  }
  if (!context.mounted) return false;

  final alinacaklar = await showDialog<Set<FarkliKayit>>(
    context: context,
    builder: (_) => YuklemeOzeti(yedek: yedek, plan: plan),
  );
  if (alinacaklar == null) return false;

  // Az önce silinen deneme için "Geri al" hâlâ ekranda olabilir; yedekten
  // gelen aynı denemenin üstüne yazmasın.
  mesajlar.clearSnackBars();
  final yuklendi = await islemiDene(
    () => depo.yedekYukle(yedek, plan, alinacaklar: alinacaklar),
    mesajlar,
    'Yedek yüklenemedi, kayıtların değişmedi. Tekrar dene.',
  );
  if (!yuklendi) return false;
  final eklenen = sayilariYaz(
    plan.yeniDenemeler.length,
    plan.yeniSinavlar.length,
  );
  mesajlar.showSnackBar(
    SnackBar(
      content: Text(
        [
          if (eklenen != null) '$eklenen eklendi.',
          if (alinacaklar.isNotEmpty)
            '${alinacaklar.length} kayıt yedektekiyle değişti.',
        ].join(' '),
      ),
    ),
  );
  return true;
}

/// "12 deneme, 1 sınav"; ikisi de 0 ise null.
String? sayilariYaz(int deneme, int sinav) => deneme + sinav == 0
    ? null
    : [
        if (deneme > 0) '$deneme deneme',
        if (sinav > 0) '$sinav sınav',
      ].join(', ');

/// Yüklemeden önce ne olacağını gösterir ve farklı kayıtlarda hangisinin
/// kalacağını sorar. "Yükle" denirse yedektekinin alınacağı kayıtlarla,
/// vazgeçilirse null ile kapanır.
class YuklemeOzeti extends StatefulWidget {
  const YuklemeOzeti({super.key, required this.yedek, required this.plan});

  final Yedek yedek;
  final YuklemePlani plan;

  @override
  State<YuklemeOzeti> createState() => _YuklemeOzetiState();
}

class _YuklemeOzetiState extends State<YuklemeOzeti> {
  /// "Yedektekini al" denenler. Başta boş: varsayılan bu cihazdakini korumak.
  final _alinacaklar = <FarkliKayit>{};

  @override
  Widget build(BuildContext context) {
    final plan = widget.plan;
    final gecersizler = widget.yedek.gecersizler;
    final gecersizSinav = gecersizler.where((kayit) => kayit.sinavMi).length;
    final farkliVar =
        plan.farkliDenemeler.isNotEmpty || plan.farkliSinavlar.isNotEmpty;
    final yeniVar =
        plan.yeniDenemeler.isNotEmpty || plan.yeniSinavlar.isNotEmpty;

    return AlertDialog(
      scrollable: true,
      title: Text(
        yeniVar || farkliVar ? 'Yedek yüklensin mi?' : 'Yedeğin özeti',
      ),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.yedek.tarih case final tarih?) ...[
            Text('Yedeğin tarihi: ${tarihYaz(context, tarih.toLocal())}'),
            const SizedBox(height: 12),
          ],
          _satir(
            'Yeni',
            sayilariYaz(plan.yeniDenemeler.length, plan.yeniSinavlar.length),
            'eklenecek',
          ),
          _satir(
            'Aynı',
            sayilariYaz(plan.ayniDenemeSayisi, plan.ayniSinavSayisi),
            'atlanacak',
          ),
          _satir(
            'Farklı',
            sayilariYaz(
              plan.farkliDenemeler.length,
              plan.farkliSinavlar.length,
            ),
            'aşağıdan seç',
          ),
          _satir(
            'Geçersiz',
            sayilariYaz(gecersizler.length - gecersizSinav, gecersizSinav),
            'yüklenmeyecek',
          ),
          const SizedBox(height: 4),
          Text(
            yeniVar || farkliVar
                ? 'Bu cihazdaki hiçbir kayıt silinmez.'
                : 'Yüklenecek yeni bir şey yok.',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          if (plan.adiDegisenler.isNotEmpty) ...[
            _baslik('Adı değişecek sınavlar'),
            const Text('Aynı adda başka bir sınavın olduğu için:'),
            for (final ad in plan.adiDegisenler) Text('• $ad'),
          ],
          if (farkliVar) ...[
            _baslik('Farklı kayıtlar'),
            const Text('Bu kayıtlar iki yerde de var ama içerikleri farklı.'),
            for (final kayit in plan.farkliSinavlar)
              _farkli(
                kayit,
                ad: (kayit.buCihazdaki ?? kayit.yedekteki).sablon.ad,
                farklar: switch (kayit.buCihazdaki) {
                  null => null,
                  final yerel => sinavFarklari(
                    yerel.sablon,
                    kayit.yedekteki.sablon,
                  ),
                },
                ozet: (sinav) =>
                    '${sinav.sablon.ad} · ${sinav.sablon.dersler.length} ders'
                    ' · ${sinav.sablon.soruSayisi} soru',
              ),
            for (final kayit in plan.farkliDenemeler)
              _farkli(
                kayit,
                ad: (kayit.buCihazdaki ?? kayit.yedekteki).ad,
                farklar: switch (kayit.buCihazdaki) {
                  null => null,
                  final yerel => denemeFarklari(yerel, kayit.yedekteki),
                },
                ozet: _denemeOzeti,
              ),
          ],
          if (gecersizler.isNotEmpty) ...[
            _baslik('Yüklenmeyecek kayıtlar'),
            for (final kayit in gecersizler.take(_enCokGecersiz))
              Text('• ${kayit.ad}: ${kayit.neden}'),
            if (gecersizler.length > _enCokGecersiz)
              Text('ve ${gecersizler.length - _enCokGecersiz} kayıt daha'),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(yeniVar || farkliVar ? 'Vazgeç' : 'Kapat'),
        ),
        if (yeniVar || farkliVar)
          TextButton(
            // Yazılacak bir şey yoksa (hepsi "koru") basılamaz.
            onPressed: yeniVar || _alinacaklar.isNotEmpty
                ? () => Navigator.pop(context, _alinacaklar)
                : null,
            child: const Text('Yükle'),
          ),
      ],
    );
  }

  /// Uzun bir hata listesi pencereyi doldurmasın.
  static const _enCokGecersiz = 20;

  Widget _baslik(String metin) => Padding(
    padding: const EdgeInsets.only(top: 20, bottom: 4),
    child: Text(
      metin,
      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
    ),
  );

  Widget _satir(String ad, String? sayi, String sonuc) => Padding(
    padding: const EdgeInsets.only(bottom: 4),
    child: Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: '$ad: ',
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
          TextSpan(text: sayi == null ? 'yok' : '$sayi ($sonuc)'),
        ],
      ),
    ),
  );

  String _denemeOzeti(Deneme deneme) => [
    deneme.ad,
    tarihYaz(context, deneme.tarih),
    '${netYaz(deneme.toplamNet)} ${netBirimi(deneme.sablon)}',
  ].join(' · ');

  /// Tek farklı kayıt: neyin farklı olduğu ve hangisinin kalacağı.
  /// [farklar] null ise bu cihazdaki kayıt okunamıyordur.
  Widget _farkli<T>(
    FarkliKayit<T> kayit, {
    required String ad,
    required List<String>? farklar,
    required String Function(T) ozet,
  }) {
    final yerel = kayit.buCihazdaki;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(ad, style: const TextStyle(fontWeight: FontWeight.w800)),
          if (farklar != null) Text('Farkı: ${farklar.join(', ')}'),
          RadioGroup<bool>(
            groupValue: _alinacaklar.contains(kayit),
            onChanged: (al) => setState(
              () => al! ? _alinacaklar.add(kayit) : _alinacaklar.remove(kayit),
            ),
            child: Column(
              children: [
                RadioListTile<bool>(
                  value: false,
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Bu cihazdakini koru'),
                  subtitle: Text(
                    yerel == null ? 'Bu cihazdaki okunamıyor.' : ozet(yerel),
                  ),
                ),
                RadioListTile<bool>(
                  value: true,
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Yedektekini al'),
                  subtitle: Text(ozet(kayit.yedekteki)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
