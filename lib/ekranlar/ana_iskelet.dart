import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../bilesenler/marka.dart';
import '../bilesenler/sinav_secici.dart';
import '../uygulama.dart';
import 'ana_sayfa_ekrani.dart';
import 'ayarlar_ekrani.dart';
import 'gecmis_ekrani.dart';
import 'grafik_ekrani.dart';

/// Menüdeki bir sekme: adı, adresi, simgesi ve gösterdiği ekran.
typedef _Sekme = ({String ad, String adres, IconData simge, Widget ekran});

const List<_Sekme> _sekmeler = [
  (
    ad: 'Ana sayfa',
    adres: Adresler.anaIskelet,
    simge: Icons.home_outlined,
    ekran: AnaSayfaEkrani(),
  ),
  (
    ad: 'Geçmiş',
    adres: Adresler.gecmis,
    simge: Icons.history,
    ekran: GecmisEkrani(),
  ),
  (
    ad: 'Grafik',
    adres: Adresler.grafik,
    simge: Icons.bar_chart,
    ekran: GrafikEkrani(),
  ),
  (
    ad: 'Ayarlar',
    adres: Adresler.ayarlar,
    simge: Icons.settings_outlined,
    ekran: AyarlarEkrani(),
  ),
];

/// Dört ana ekranı ve aralarında geçişi sağlayan menüyü tutar.
/// Telefonda menü altta, geniş ekranda soldadır.
class AnaIskelet extends StatefulWidget {
  const AnaIskelet({super.key, this.ilkSekme = 0});

  static const gecmisSekmesi = 1;

  /// Adresin sekmesi; adres bir sekmenin değilse null.
  static int? sekmeBul(String? adres) {
    final sira = _sekmeler.indexWhere((sekme) => sekme.adres == adres);
    return sira < 0 ? null : sira;
  }

  final int ilkSekme;

  @override
  State<AnaIskelet> createState() => _AnaIskeletState();
}

class _AnaIskeletState extends State<AnaIskelet> with RouteAware {
  /// Bu genişlikten (piksel) itibaren sol menü gösterilir.
  static const _genisEkranSiniri = 1024;

  late int _secili = widget.ilkSekme;

  void _sec(int sira) {
    setState(() => _secili = sira);
    _adresiYaz();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Aynı rotaya yeniden abone olmak etkisizdir.
    rotaGozcusu.subscribe(this, ModalRoute.of(context)!);
  }

  @override
  void dispose() {
    rotaGozcusu.unsubscribe(this);
    super.dispose();
  }

  /// Menü ilk açıldığında.
  @override
  void didPush() => _adresiYaz();

  /// Üstteki ekran (form, onay kutusu) kapandığında.
  @override
  void didPopNext() => _adresiYaz();

  /// Açık sekmenin adresini tarayıcının adres çubuğuna yazar.
  ///
  /// Navigator bu ekranın adresini her zaman "/" diye bildirir. Ondan sonra
  /// yazılsın diye çizimin bitmesi beklenir. Üstte bir form varsa adres
  /// formundur, dokunulmaz.
  void _adresiYaz() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !(ModalRoute.of(context)?.isCurrent ?? false)) return;
      SystemNavigator.routeInformationUpdated(
        uri: Uri(path: _sekmeler[_secili].adres),
        replace: true,
      );
    });
  }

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
