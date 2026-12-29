import 'package:material_ui/material_ui.dart';

import '../bilesenler/sayfa.dart';
import '../bilesenler/yakinda_karti.dart';
import '../uygulama.dart';

/// Sınav seçimi, görünüm ve yedekleme. İçeriği 6. ve 7. adımda yapılacak.
class AyarlarEkrani extends StatelessWidget {
  const AyarlarEkrani({super.key});

  @override
  Widget build(BuildContext context) {
    return Sayfa(
      baslik: 'Ayarlar',
      aciklama: 'Sınavlarını, görünümü ve yedeklerini yönet.',
      dugmeler: [
        OutlinedButton.icon(
          onPressed: () =>
              Navigator.pushNamed(context, Adresler.kendiSinaviniEkle),
          icon: const Icon(Icons.add),
          label: const Text('Kendi sınavını ekle'),
        ),
        // GEÇİCİ: İlk açılış ekranı 6. adımda yalnızca ilk kullanımda
        // kendiliğinden açılacak; o zaman bu düğme kaldırılacak.
        OutlinedButton.icon(
          onPressed: () => Navigator.pushNamed(context, Adresler.ilkAcilis),
          icon: const Icon(Icons.flag_outlined),
          label: const Text('İlk açılışı göster'),
        ),
      ],
      icerik: const YakindaKarti(
        simge: Icons.settings_outlined,
        metin: 'Sınav seçimi, tema ve yedekleme burada olacak.',
      ),
    );
  }
}
