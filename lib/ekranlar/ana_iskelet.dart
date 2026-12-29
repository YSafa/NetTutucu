import 'package:material_ui/material_ui.dart';

import '../bilesenler/marka.dart';
import '../bilesenler/sinav_secici.dart';
import 'ana_sayfa_ekrani.dart';
import 'ayarlar_ekrani.dart';
import 'gecmis_ekrani.dart';
import 'grafik_ekrani.dart';

/// Menüdeki bir sekme: adı, simgesi ve gösterdiği ekran.
typedef _Sekme = ({String ad, IconData simge, Widget ekran});

const List<_Sekme> _sekmeler = [
  (ad: 'Ana sayfa', simge: Icons.home_outlined, ekran: AnaSayfaEkrani()),
  (ad: 'Geçmiş', simge: Icons.history, ekran: GecmisEkrani()),
  (ad: 'Grafik', simge: Icons.bar_chart, ekran: GrafikEkrani()),
  (ad: 'Ayarlar', simge: Icons.settings_outlined, ekran: AyarlarEkrani()),
];

/// Dört ana ekranı ve aralarında geçişi sağlayan menüyü tutar.
/// Telefonda menü altta, geniş ekranda soldadır.
class AnaIskelet extends StatefulWidget {
  const AnaIskelet({super.key, this.ilkSekme = 0});

  /// "Geçmiş'e dön" gibi düğmeler menüyü bu sekmede açar.
  static const gecmisSekmesi = 1;

  final int ilkSekme;

  @override
  State<AnaIskelet> createState() => _AnaIskeletState();
}

class _AnaIskeletState extends State<AnaIskelet> {
  /// Bu genişlikten (piksel) itibaren sol menü gösterilir.
  static const _genisEkranSiniri = 1024;

  late int _secili = widget.ilkSekme;

  void _sec(int sira) => setState(() => _secili = sira);

  @override
  Widget build(BuildContext context) {
    final genis = MediaQuery.sizeOf(context).width >= _genisEkranSiniri;

    // IndexedStack bütün sekmeleri bellekte tutar; sekme değişince ekranın
    // kaydırma konumu gibi durumları kaybolmaz.
    final icerik = IndexedStack(
      sizing: StackFit.expand, // içerik kısa olsa da üstten başlasın
      index: _secili,
      children: [for (final sekme in _sekmeler) sekme.ekran],
    );

    // Android'in geri tuşu başka bir sekmedeyken uygulamayı kapatmaz,
    // önce ana sayfaya döner.
    return PopScope(
      canPop: _secili == 0,
      onPopInvokedWithResult: (kapandi, _) {
        if (!kapandi) _sec(0);
      },
      child: Scaffold(
        appBar: genis
            ? null
            : AppBar(title: const Marka(), actions: const [SinavSecici()]),
        body: genis
            ? Row(
                children: [
                  _SolMenu(secili: _secili, secildi: _sec),
                  Expanded(
                    // Geniş ekranda üst çubuk yalnızca içeriğin üstünde durur.
                    child: Scaffold(
                      appBar: AppBar(actions: const [SinavSecici()]),
                      body: icerik,
                    ),
                  ),
                ],
              )
            : icerik,
        bottomNavigationBar: genis
            ? null
            : NavigationBar(
                selectedIndex: _secili,
                onDestinationSelected: _sec,
                destinations: [
                  for (final sekme in _sekmeler)
                    NavigationDestination(
                      icon: Icon(sekme.simge),
                      label: sekme.ad,
                    ),
                ],
              ),
      ),
    );
  }
}

/// Geniş ekranda solda duran menü.
class _SolMenu extends StatelessWidget {
  const _SolMenu({required this.secili, required this.secildi});

  final int secili;
  final ValueChanged<int> secildi;

  @override
  Widget build(BuildContext context) {
    final renkler = Theme.of(context).colorScheme;
    return Material(
      color: renkler.surface,
      shape: Border(right: BorderSide(color: renkler.outlineVariant)),
      child: SizedBox(
        width: 236,
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          children: [
            const Marka(),
            const SizedBox(height: 40),
            for (final (sira, sekme) in _sekmeler.indexed)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: ListTile(
                  leading: Icon(sekme.simge, size: 20),
                  title: Text(
                    sekme.ad,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: sira == secili
                          ? FontWeight.w800
                          : FontWeight.w600,
                    ),
                  ),
                  selected: sira == secili,
                  onTap: () => secildi(sira),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
