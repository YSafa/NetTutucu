import 'package:material_ui/material_ui.dart';

import '../modeller/sinav_sablonu.dart';
import '../veri/depo.dart';

/// Üst çubuktaki sınav seçici. Yalnızca kullanıcının ilk açılışta veya
/// Ayarlar'da seçtiği sınavları listeler.
class SinavSecici extends StatelessWidget {
  const SinavSecici({super.key});

  @override
  Widget build(BuildContext context) {
    final renkler = Theme.of(context).colorScheme;
    final depo = DepoKapsami.izle(context);
    final secili = depo.seciliSablon;

    return Padding(
      padding: const EdgeInsets.only(right: 16),
      child: PopupMenuButton<SinavSablonu>(
        tooltip: 'Sınav türünü değiştir',
        position: PopupMenuPosition.under,
        borderRadius: BorderRadius.circular(12),
        onSelected: depo.sinavSec,
        itemBuilder: (_) => [
          for (final sablon in depo.gorunenSinavlar)
            CheckedPopupMenuItem(
              value: sablon,
              checked: sablon.kimlik == secili.kimlik,
              child: Text(sablon.ad),
            ),
        ],
        // Uzun adlar dar ekranda kısalır, üst çubuk taşmaz.
        child: Container(
          constraints: const BoxConstraints(maxWidth: 190, minHeight: 44),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: renkler.surfaceContainerLow,
            border: Border.all(color: renkler.outlineVariant),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  secili.ad,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                Icons.expand_more,
                size: 20,
                color: renkler.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
