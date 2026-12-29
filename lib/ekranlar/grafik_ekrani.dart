import 'package:material_ui/material_ui.dart';

import '../bilesenler/sayfa.dart';
import '../bilesenler/yakinda_karti.dart';

/// Netlerin çizgi grafiği. İçeriği 5. adımda yapılacak.
class GrafikEkrani extends StatelessWidget {
  const GrafikEkrani({super.key});

  @override
  Widget build(BuildContext context) {
    return const Sayfa(
      baslik: 'Grafik',
      aciklama: 'Deneme sonuçlarının zaman içinde nasıl değiştiğini gör.',
      icerik: YakindaKarti(
        simge: Icons.bar_chart,
        metin: 'Net gelişimin burada çizgi grafik olarak görünecek.',
      ),
    );
  }
}
