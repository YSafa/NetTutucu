import 'package:material_ui/material_ui.dart';

import '../bilesenler/marka.dart';
import '../bilesenler/sayfa.dart';
import '../bilesenler/yakinda_karti.dart';
import '../uygulama.dart';

/// Uygulama ilk kez açıldığında sınav seçtiren ekran. 6. adımda yapılacak.
class IlkAcilisEkrani extends StatelessWidget {
  const IlkAcilisEkrani({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Marka()),
      body: Sayfa(
        baslik: 'Hangi sınavlara hazırlanıyorsun?',
        aciklama: 'Bir veya daha fazla sınav seç.',
        dugmeler: [
          FilledButton(
            // Bütün üst ekranları kapatıp menülü ana ekrana döner.
            onPressed: () => Navigator.popUntil(
              context,
              ModalRoute.withName(Adresler.anaIskelet),
            ),
            child: const Text('Devam et'),
          ),
          OutlinedButton.icon(
            onPressed: () =>
                Navigator.pushNamed(context, Adresler.kendiSinaviniEkle),
            icon: const Icon(Icons.add),
            label: const Text('Kendi sınavını ekle'),
          ),
        ],
        icerik: const YakindaKarti(
          simge: Icons.menu_book_outlined,
          metin: 'Hazırlandığın sınavları burada seçeceksin.',
        ),
      ),
    );
  }
}
