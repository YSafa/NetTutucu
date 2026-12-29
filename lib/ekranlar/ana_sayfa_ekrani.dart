import 'package:material_ui/material_ui.dart';

import '../bilesenler/deneme_ekle_dugmesi.dart';
import '../bilesenler/sayfa.dart';
import '../bilesenler/yakinda_karti.dart';

/// Açılışta görünen özet ekranı. İçeriği 5. adımda yapılacak.
class AnaSayfaEkrani extends StatelessWidget {
  const AnaSayfaEkrani({super.key});

  @override
  Widget build(BuildContext context) {
    return const Sayfa(
      baslik: 'Ana sayfa',
      aciklama: 'Deneme sonuçların ve net gelişimin bir arada.',
      dugmeler: [DenemeEkleDugmesi()],
      icerik: YakindaKarti(
        simge: Icons.home_outlined,
        metin: 'Son netin, ortalaman ve son denemelerin burada görünecek.',
      ),
    );
  }
}
