import 'package:material_ui/material_ui.dart';

import '../bilesenler/sayfa.dart';
import '../uygulama.dart';
import 'ana_iskelet.dart';

/// Düzenleme adresindeki deneme silinmişse veya hiç yoksa gösterilir
/// (ör. eski bir adres yer imlerinden açıldı).
class DenemeBulunamadiEkrani extends StatelessWidget {
  const DenemeBulunamadiEkrani({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: Sayfa(
        baslik: 'Bu deneme bulunamadı',
        aciklama: 'Silinmiş olabilir veya adres yanlış.',
        dugmeler: [
          FilledButton.icon(
            // Alttaki menü başka sekmede olabilir; Geçmiş açık bir menüyle
            // değiştirilir.
            onPressed: () => Navigator.pushNamedAndRemoveUntil(
              context,
              Adresler.anaIskelet,
              (_) => false,
              arguments: AnaIskelet.gecmisSekmesi,
            ),
            icon: const Icon(Icons.history),
            label: const Text('Geçmiş\'e dön'),
          ),
        ],
        icerik: const SizedBox.shrink(),
      ),
    );
  }
}
