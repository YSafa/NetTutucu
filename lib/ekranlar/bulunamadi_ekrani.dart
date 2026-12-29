import 'package:material_ui/material_ui.dart';

import '../bilesenler/sayfa.dart';
import '../uygulama.dart';

/// Düzenleme adresindeki kayıt silinmişse veya hiç yoksa gösterilir
/// (ör. eski bir adres yer imlerinden açıldı).
class BulunamadiEkrani extends StatelessWidget {
  const BulunamadiEkrani.deneme({super.key})
    : _baslik = 'Bu deneme bulunamadı',
      _dugme = 'Geçmiş\'e dön',
      _simge = Icons.history,
      _adres = Adresler.gecmis;

  const BulunamadiEkrani.sinav({super.key})
    : _baslik = 'Bu sınav bulunamadı',
      _dugme = 'Ayarlar\'a dön',
      _simge = Icons.settings_outlined,
      _adres = Adresler.ayarlar;

  final String _baslik;
  final String _dugme;
  final IconData _simge;
  final String _adres;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: Sayfa(
        baslik: _baslik,
        aciklama: 'Silinmiş olabilir veya adres yanlış.',
        dugmeler: [
          FilledButton.icon(
            // Alttaki menü başka sekmede olabilir; doğru sekmesi açık bir
            // menüyle değiştirilir.
            onPressed: () => Navigator.pushNamedAndRemoveUntil(
              context,
              _adres,
              (_) => false,
            ),
            icon: Icon(_simge),
            label: Text(_dugme),
          ),
        ],
        icerik: const SizedBox.shrink(),
      ),
    );
  }
}
