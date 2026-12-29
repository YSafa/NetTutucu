import 'package:material_ui/material_ui.dart';

import '../bilesenler/sayfa.dart';
import '../bilesenler/yakinda_karti.dart';

/// Kullanıcının kendi sınav şablonunu oluşturduğu form. 6. adımda yapılacak.
class KendiSinaviniEkleEkrani extends StatelessWidget {
  const KendiSinaviniEkleEkrani({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Geri düğmesini AppBar kendiliğinden ekler.
      appBar: AppBar(),
      body: const Sayfa(
        baslik: 'Kendi sınavını ekle',
        aciklama:
            'Sınavın derslerini ve sonuçların nasıl hesaplanacağını belirle.',
        icerik: YakindaKarti(
          simge: Icons.layers_outlined,
          metin: 'Dersleri, soru sayılarını ve yanlış kuralını burada belirleyeceksin.',
        ),
      ),
    );
  }
}
