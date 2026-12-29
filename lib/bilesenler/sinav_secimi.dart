import 'package:material_ui/material_ui.dart';

import '../modeller/sinav_sablonu.dart';

/// Hangi sınavların görüneceğini seçtiren kutular (ilk açılış ve Ayarlar).
class SinavSecimi extends StatelessWidget {
  const SinavSecimi({
    super.key,
    required this.sinavlar,
    required this.secili,
    required this.degisti,
  });

  final List<SinavSablonu> sinavlar;
  final bool Function(SinavSablonu sinav) secili;

  /// Kutuya dokununca çağrılır. Null dönen sınavın kutusu kapalıdır (soluk).
  final VoidCallback? Function(SinavSablonu sinav) degisti;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, sinirlar) {
        const bosluk = 8.0;
        final sutun = sinirlar.maxWidth >= 640 ? 3 : 2;
        // Aşağı yuvarlanır; küsurat yüzünden son kutu alt satıra düşmesin.
        final en = ((sinirlar.maxWidth - bosluk * (sutun - 1)) / sutun)
            .floorToDouble();
        return Wrap(
          spacing: bosluk,
          runSpacing: bosluk,
          children: [
            for (final sinav in sinavlar)
              SizedBox(
                width: en,
                child: _kutu(Theme.of(context).colorScheme, sinav),
              ),
          ],
        );
      },
    );
  }

  Widget _kutu(ColorScheme renkler, SinavSablonu sinav) {
    final isaretli = secili(sinav);
    final dokunuldu = degisti(sinav);
    return CheckboxListTile(
      key: ValueKey('sinav_${sinav.kimlik}'),
      value: isaretli,
      onChanged: dokunuldu == null ? null : (_) => dokunuldu(),
      controlAffinity: ListTileControlAffinity.leading,
      dense: true,
      contentPadding: const EdgeInsets.only(right: 8),
      horizontalTitleGap: 0,
      checkColor: renkler.onPrimary,
      tileColor: isaretli ? renkler.secondaryContainer : null,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: isaretli ? renkler.secondary : renkler.outlineVariant,
        ),
      ),
      title: Text(
        sinav.ad,
        style: TextStyle(
          color: renkler.onSurface,
          fontSize: 14,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
