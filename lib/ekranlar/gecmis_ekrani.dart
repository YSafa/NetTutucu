import 'package:material_ui/material_ui.dart';

import '../bilesenler/bicim.dart';
import '../bilesenler/deneme_ekle_dugmesi.dart';
import '../bilesenler/sayfa.dart';
import '../modeller/deneme.dart';
import '../veri/depo.dart';

/// Seçili sınavın kayıtlı denemeleri. Şimdilik basit bir liste; detay,
/// düzenleme ve silme 4. adımda yapılacak.
class GecmisEkrani extends StatelessWidget {
  const GecmisEkrani({super.key});

  @override
  Widget build(BuildContext context) {
    final depo = DepoKapsami.izle(context);
    // Depo eskiden yeniye verir; listede en yeni üstte dursun.
    final denemeler = depo.seciliSinavinDenemeleri.reversed.toList();

    return Sayfa(
      baslik: 'Geçmiş',
      aciklama: 'Denemelerini incele ve ders sonuçlarına ulaş.',
      dugmeler: const [DenemeEkleDugmesi()],
      icerik: Card(
        clipBehavior: Clip.antiAlias,
        child: denemeler.isEmpty
            ? Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 48,
                ),
                child: Text(
                  'Kayıtlı ${depo.seciliSablon.ad} denemen yok.',
                  textAlign: TextAlign.center,
                ),
              )
            : Column(
                children: [
                  for (final (sira, deneme) in denemeler.indexed) ...[
                    if (sira > 0) const Divider(height: 1),
                    _DenemeSatiri(deneme),
                  ],
                ],
              ),
      ),
    );
  }
}

/// Listedeki tek deneme: ad, tarih ve toplam net.
class _DenemeSatiri extends StatelessWidget {
  const _DenemeSatiri(this.deneme);

  final Deneme deneme;

  @override
  Widget build(BuildContext context) {
    final renkler = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  deneme.ad,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  tarihYaz(context, deneme.tarih),
                  style: TextStyle(color: renkler.onSurfaceVariant),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                netYaz(deneme.toplamNet),
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                netBirimi(deneme.sablon),
                style: TextStyle(color: renkler.onSurfaceVariant),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
