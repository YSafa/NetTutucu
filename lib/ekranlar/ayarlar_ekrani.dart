import 'package:material_ui/material_ui.dart';

import '../bilesenler/baslikli_kart.dart';
import '../bilesenler/bicim.dart';
import '../bilesenler/geri_yukleme.dart';
import '../bilesenler/islemler.dart';
import '../bilesenler/sayfa.dart';
import '../bilesenler/secim.dart';
import '../bilesenler/sinav_secimi.dart';
import '../modeller/sinav_sablonu.dart';
import '../modeller/yedek.dart';
import '../uygulama.dart';
import '../veri/depo.dart';
import '../veri/dosya_islemleri.dart';

/// Sınav seçimi, kullanıcının kendi sınavları, tema ve yedek.
class AyarlarEkrani extends StatelessWidget {
  const AyarlarEkrani({super.key});

  @override
  Widget build(BuildContext context) {
    final depo = DepoKapsami.izle(context);
    return Sayfa(
      baslik: 'Ayarlar',
      aciklama: 'Sınavlarını, görünümü ve yedeğini yönet.',
      icerik: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          _sinavSecimi(context, depo),
          _kendiSinavlarim(context, depo),
          _gorunum(context, depo),
          _yedek(context, depo),
        ],
      ),
    );
  }

  Widget _sinavSecimi(BuildContext context, Depo depo) {
    final gorunenler = {for (final sinav in depo.gorunenSinavlar) sinav.kimlik};
    return BaslikliKart(
      baslik: 'Sınav seçimi',
      aciklama:
          'Sınav seçicide yalnızca işaretlediklerin görünür. En az biri '
          'seçili kalır. Gizlediğin sınavın denemeleri silinmez.',
      icerik: SinavSecimi(
        sinavlar: depo.butunSinavlar,
        secili: (sinav) => gorunenler.contains(sinav.kimlik),
        degisti: (sinav) {
          final yeni = gorunenler.contains(sinav.kimlik)
              ? gorunenler.difference({sinav.kimlik})
              : {...gorunenler, sinav.kimlik};
          if (yeni.isEmpty) return null; // görünen son sınav
          return () => islemiDene(
            () => depo.gorunenleriSec(yeni),
            ScaffoldMessenger.of(context),
            'Seçimin kaydedilemedi. Tekrar dene.',
          );
        },
      ),
    );
  }

  Widget _kendiSinavlarim(BuildContext context, Depo depo) {
    return BaslikliKart(
      baslik: 'Kendi sınavlarım',
      aciklama: depo.kendiSinavlari.isEmpty
          ? 'Henüz kendi sınavını eklemedin.'
          : null,
      icerik: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          for (final sinav in depo.kendiSinavlari)
            _KendiSinavi(
              key: ValueKey(sinav.kimlik),
              sinav: sinav,
              sil: () => _sil(context, depo, sinav),
            ),
          OutlinedButton.icon(
            onPressed: () =>
                Navigator.pushNamed(context, Adresler.kendiSinaviniEkle),
            icon: const Icon(Icons.add),
            label: const Text('Kendi sınavını ekle'),
          ),
        ],
      ),
    );
  }

  Widget _gorunum(BuildContext context, Depo depo) {
    return BaslikliKart(
      baslik: 'Görünüm',
      aciklama: '"Cihaz" seçiliyken cihazının açık veya koyu ayarı izlenir.',
      icerik: Align(
        alignment: Alignment.centerLeft,
        child: Secim(
          secenekler: const {
            TemaSecimi.cihaz: 'Cihaz',
            TemaSecimi.acik: 'Açık',
            TemaSecimi.koyu: 'Koyu',
          },
          secili: depo.tema,
          secildi: (tema) => islemiDene(
            () => depo.temaSec(tema),
            ScaffoldMessenger.of(context),
            'Tema seçimin kaydedilemedi. Tekrar dene.',
          ),
        ),
      ),
    );
  }

  Widget _yedek(BuildContext context, Depo depo) {
    final sonYedek = depo.sonYedek;
    final okunamayan = depo.okunamayanSayisi;
    return BaslikliKart(
      baslik: 'Yedek',
      aciklama:
          'Denemelerin ve kendi sınavların tek bir dosyaya kaydedilir. Bu '
          'dosyayı başka bir telefonda veya tarayıcıda geri yükleyebilirsin; '
          'oradaki kayıtlar silinmez.',
      icerik: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          Text(
            sonYedek == null
                ? 'Bu cihazda henüz yedek almadın.'
                : 'Son yedek: ${tarihYaz(context, sonYedek.toLocal())}',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          if (okunamayan > 0)
            Text(
              '$okunamayan kayıt okunamıyor; yedeğe giremez.',
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: () => _yedekAl(context, depo, paylas: false),
                icon: const Icon(Icons.download),
                label: Text(
                  dosyaIslemleri.paylasilabilir
                      ? 'Yedeği kaydet'
                      : 'Yedek indir',
                ),
              ),
              if (dosyaIslemleri.paylasilabilir)
                OutlinedButton.icon(
                  onPressed: () => _yedekAl(context, depo, paylas: true),
                  icon: const Icon(Icons.share),
                  label: const Text('Yedeği paylaş'),
                ),
              OutlinedButton.icon(
                onPressed: () => yedektenGeriYukle(context),
                icon: const Icon(Icons.upload_file),
                label: const Text('Geri yükle'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Yedeği hazırlar, kaydettirir veya paylaştırır, sonucunu söyler.
  static Future<void> _yedekAl(
    BuildContext context,
    Depo depo, {
    required bool paylas,
  }) async {
    final mesajlar = ScaffoldMessenger.of(context);
    HazirYedek? alinan;
    final hatasiz = await islemiDene(
      () async {
        final yedek = await depo.yedekHazirla();
        final ad = yedekDosyaAdi(yedek.zaman);
        final tamam = paylas
            ? await dosyaIslemleri.paylas(ad, yedek.baytlar)
            : await dosyaIslemleri.kaydet(ad, yedek.baytlar);
        if (!tamam) return; // kullanıcı vazgeçti
        await depo.yedekAlindi(yedek.zaman);
        alinan = yedek;
      },
      mesajlar,
      'Yedek alınamadı. Tekrar dene.',
    );
    final yedek = alinan;
    if (!hatasiz || yedek == null) return;

    final icindekiler =
        sayilariYaz(yedek.denemeSayisi, yedek.sinavSayisi) ?? 'Hiç kayıt yok';
    final uyarilar = [
      if (yedek.okunamayanSayisi > 0)
        '${yedek.okunamayanSayisi} kayıt okunamadığı için yedeğe girmedi.',
      if (yedek.gecersizSayisi > 0)
        '${yedek.gecersizSayisi} denemenin doğru/yanlış sayıları hatalı. '
            'Yedeğe girdi ama geri yüklenemez; önce Geçmiş\'ten düzelt, sonra '
            'yeniden yedek al.',
    ];
    if (uyarilar.isEmpty) {
      mesajlar.showSnackBar(
        SnackBar(
          content: Text(
            // Web'de indirmenin bitip bitmediğini tarayıcı bildirmez.
            dosyaIslemleri.paylasilabilir
                ? 'Yedek alındı: $icindekiler.'
                : 'Yedek indiriliyor: $icindekiler.',
          ),
        ),
      );
    } else if (context.mounted) {
      // Kaybolan mesaj değil pencere: kullanıcı eksik kaydı bilmeli.
      await bilgiVer(
        context,
        'Yedekte eksik var',
        ['Yedektekiler: $icindekiler.', ...uyarilar].join('\n\n'),
      );
    }
  }

  /// Sınavı onay alarak siler. Silinemiyorsa nedenini söyler.
  static Future<void> _sil(
    BuildContext context,
    Depo depo,
    SinavSablonu sinav,
  ) async {
    final mesajlar = ScaffoldMessenger.of(context);
    if (depo.denemeSayisi(sinav) > 0) {
      return _denemesiVar(context, sinav);
    }

    final gorunenler = depo.gorunenSinavlar;
    if (gorunenler.length == 1 && gorunenler.single.kimlik == sinav.kimlik) {
      return bilgiVer(
        context,
        'Bu sınav şimdi silinemez',
        'Seçili tek sınavın "${sinav.ad}". Önce Sınav seçimi\'nden başka bir '
            'sınav işaretle.',
      );
    }

    final onay = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sınav silinsin mi?'),
        content: Text('"${sinav.ad}" kalıcı olarak silinecek.'),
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
            child: const Text('Sınavı sil'),
          ),
        ],
      ),
    );
    if (onay != true) return;

    // Bu sınavın az önce silinen denemesi için "Geri al" hâlâ ekranda
    // olabilir; sınavı silinmiş deneme geri gelmesin.
    mesajlar.clearSnackBars();
    var silindi = false;
    final hatasiz = await islemiDene(
      () async => silindi = await depo.sinavSil(sinav),
      mesajlar,
      'Sınav silinemedi. Tekrar dene.',
    );
    if (!hatasiz) return;
    if (silindi) {
      mesajlar.showSnackBar(const SnackBar(content: Text('Sınav silindi.')));
    } else if (context.mounted) {
      await _denemesiVar(context, sinav);
    }
  }

  static Future<void> _denemesiVar(BuildContext context, SinavSablonu sinav) =>
      bilgiVer(
        context,
        'Denemesi olan sınav silinemez',
        '"${sinav.ad}" sınavının kayıtlı denemeleri var. Görmek istemiyorsan '
            'Sınav seçimi\'nden işaretini kaldır; denemelerin silinmez.',
      );
}

/// Kullanıcının eklediği tek sınav: özeti, düzenle ve sil düğmeleri.
class _KendiSinavi extends StatelessWidget {
  const _KendiSinavi({super.key, required this.sinav, required this.sil});

  final SinavSablonu sinav;
  final VoidCallback sil;

  @override
  Widget build(BuildContext context) {
    final renkler = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
      decoration: BoxDecoration(
        color: renkler.surfaceContainerLow,
        border: Border.all(color: renkler.outlineVariant),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 2,
              children: [
                Text(
                  sinav.ad,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                Text(
                  '${sinav.dersler.length} ders · ${sinav.soruSayisi} soru · '
                  '${kuralYaz(sinav.yanlisKurali)}',
                  style: TextStyle(color: renkler.onSurfaceVariant),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () => Navigator.pushNamed(
              context,
              Adresler.sinavDuzenle(sinav.kimlik),
            ),
            tooltip: '${sinav.ad}: düzenle',
            icon: const Icon(Icons.edit_outlined, size: 20),
          ),
          IconButton(
            onPressed: sil,
            tooltip: '${sinav.ad}: sil',
            icon: const Icon(Icons.delete_outline, size: 20),
          ),
        ],
      ),
    );
  }
}
