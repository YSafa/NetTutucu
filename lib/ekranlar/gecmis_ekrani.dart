import 'package:material_ui/material_ui.dart';

import '../bilesenler/deneme_ekle_dugmesi.dart';
import '../bilesenler/sayfa.dart';
import '../bilesenler/yakinda_karti.dart';

/// Kayıtlı denemelerin listesi. İçeriği 4. adımda yapılacak.
class GecmisEkrani extends StatelessWidget {
  const GecmisEkrani({super.key});

  @override
  Widget build(BuildContext context) {
    return const Sayfa(
      baslik: 'Geçmiş',
      aciklama: 'Denemelerini incele ve ders sonuçlarına ulaş.',
      dugmeler: [DenemeEkleDugmesi()],
      icerik: YakindaKarti(
        simge: Icons.history,
        metin: 'Kaydettiğin denemeler burada listelenecek.',
      ),
    );
  }
}
