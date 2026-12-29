import 'package:material_ui/material_ui.dart';

import '../bilesenler/sayfa.dart';
import '../bilesenler/yakinda_karti.dart';

/// Yeni deneme girme formu. İçeriği 3. adımda yapılacak.
class DenemeEkleEkrani extends StatelessWidget {
  const DenemeEkleEkrani({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Geri düğmesini AppBar kendiliğinden ekler.
      appBar: AppBar(),
      body: const Sayfa(
        baslik: 'Deneme ekle',
        aciklama: 'Denemenin bilgilerini ve sonuçlarını gir.',
        icerik: YakindaKarti(
          simge: Icons.edit_outlined,
          metin: 'Doğru ve yanlış sayılarını burada gireceksin.',
        ),
      ),
    );
  }
}
