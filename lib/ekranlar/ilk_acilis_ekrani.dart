import 'package:material_ui/material_ui.dart';

import '../bilesenler/geri_yukleme.dart';
import '../bilesenler/islemler.dart';
import '../bilesenler/marka.dart';
import '../bilesenler/sayfa.dart';
import '../bilesenler/sinav_secimi.dart';
import '../modeller/sinav_sablonu.dart';
import '../uygulama.dart';
import '../veri/depo.dart';

/// Uygulama ilk kez açıldığında sınav seçtiren ekran. En az bir sınav
/// seçilene kadar menüye geçilmez (bkz. `Depo.ilkAcilis`).
class IlkAcilisEkrani extends StatefulWidget {
  const IlkAcilisEkrani({super.key});

  @override
  State<IlkAcilisEkrani> createState() => _IlkAcilisEkraniState();
}

class _IlkAcilisEkraniState extends State<IlkAcilisEkrani> {
  /// Başlangıçtaki işareti değiştirilen sınavların kimlikleri.
  final _degisenler = <String>{};

  /// Hazır sınavlar boş, kullanıcının eklediği sınav işaretli başlar; yeni
  /// ekleyen büyük olasılıkla onu kullanacaktır.
  bool _secili(Depo depo, SinavSablonu sinav) =>
      (depo.kendiSinaviBul(sinav.kimlik) != null) !=
      _degisenler.contains(sinav.kimlik);

  void _degistir(SinavSablonu sinav) => setState(() {
    if (!_degisenler.remove(sinav.kimlik)) _degisenler.add(sinav.kimlik);
  });

  Future<void> _devamEt(Set<String> secilenler) async {
    final kaydedildi = await islemiDene(
      () => DepoKapsami.oku(context).gorunenleriSec(secilenler),
      ScaffoldMessenger.of(context),
      'Seçimin kaydedilemedi. Tekrar dene.',
    );
    if (!kaydedildi || !mounted) return;
    _menuyeGec();
  }

  /// Yeni telefonda sınav seçmekle uğraşmadan yedekten devam edilebilsin;
  /// sınavlar yedekten gelir.
  Future<void> _geriYukle() async {
    final depo = DepoKapsami.oku(context);
    final yuklendi = await yedektenGeriYukle(context);
    if (!yuklendi || !mounted || depo.ilkAcilis) return;
    _menuyeGec();
  }

  /// Geri tuşuyla bu ekrana dönülmesin diye ekran kapatılır.
  void _menuyeGec() => Navigator.pushNamedAndRemoveUntil(
    context,
    Adresler.anaIskelet,
    (_) => false,
  );

  @override
  Widget build(BuildContext context) {
    final depo = DepoKapsami.izle(context);
    final secilenler = {
      for (final sinav in depo.butunSinavlar)
        if (_secili(depo, sinav)) sinav.kimlik,
    };
    return Scaffold(
      appBar: AppBar(title: const Marka()),
      body: Sayfa(
        baslik: 'Hangi sınavlara hazırlanıyorsun?',
        aciklama:
            'En az bir sınav seç. Seçmediklerin sınav seçicide görünmez; '
            'listeyi sonra Ayarlar\'dan değiştirebilirsin.',
        icerik: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SinavSecimi(
              sinavlar: depo.butunSinavlar,
              secili: (sinav) => secilenler.contains(sinav.kimlik),
              degisti: (sinav) =>
                  () => _degistir(sinav),
            ),
            const SizedBox(height: 20),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: () =>
                      Navigator.pushNamed(context, Adresler.kendiSinaviniEkle),
                  icon: const Icon(Icons.add),
                  label: const Text('Kendi sınavını ekle'),
                ),
                OutlinedButton.icon(
                  onPressed: _geriYukle,
                  icon: const Icon(Icons.upload_file),
                  label: const Text('Yedekten geri yükle'),
                ),
                FilledButton(
                  onPressed: secilenler.isEmpty
                      ? null
                      : () => _devamEt(secilenler),
                  child: const Text('Devam et'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
