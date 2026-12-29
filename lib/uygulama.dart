import 'package:material_ui/material_ui.dart';

import 'ekranlar/ana_iskelet.dart';
import 'ekranlar/deneme_bulunamadi_ekrani.dart';
import 'ekranlar/deneme_ekle_ekrani.dart';
import 'ekranlar/ilk_acilis_ekrani.dart';
import 'ekranlar/kendi_sinavini_ekle_ekrani.dart';
import 'tema/tema.dart';
import 'veri/depo.dart';

/// Ekranların adresleri.
///
/// Web'de adres çubuğunda "#" işaretinden sonra görünürler
/// (ör. .../NetTutucu/#/gecmis); sayfa yenilendiğinde aynı ekran açılır.
/// "#" sonrası sunucuya gitmediği için GitHub Pages 404 vermez.
abstract final class Adresler {
  static const anaIskelet = '/';

  // Menüdeki öteki sekmeler. Ana sayfa sekmesinin adresi [anaIskelet]'tir.
  static const gecmis = '/gecmis';
  static const grafik = '/grafik';
  static const ayarlar = '/ayarlar';

  // Menünün üstüne açılan ekranlar.
  static const denemeEkle = '/deneme-ekle';
  static const ilkAcilis = '/ilk-acilis';
  static const kendiSinaviniEkle = '/kendi-sinavini-ekle';

  /// Hangi denemenin düzenlendiği adreste yazar; sayfa yenilenince de bilinir.
  static const _denemeDuzenle = '/deneme-duzenle';
  static String denemeDuzenle(String kimlik) =>
      '$_denemeDuzenle?kimlik=$kimlik';
}

/// Menünün üstündeki bir ekran kapanınca menüye haber verir; açık sekmenin
/// adresi o zaman yeniden yazılır (bkz. [AnaIskelet]).
final rotaGozcusu = RouteObserver<ModalRoute<void>>();

/// Uygulamanın kökü: tema, dil ve ekran adresleri burada tanımlanır.
class NetTutucuUygulamasi extends StatelessWidget {
  const NetTutucuUygulamasi({super.key, required this.depo});

  final Depo depo;

  @override
  Widget build(BuildContext context) {
    // Depo en dışta durur ki bütün ekranlar ulaşabilsin.
    return DepoKapsami(depo: depo, child: _uygulama());
  }

  Widget _uygulama() {
    return MaterialApp(
      title: 'Net Tutucu',
      debugShowCheckedModeBanner: false,

      // Açık/koyu seçimi şimdilik cihazın ayarını izler.
      // Elle seçim 6. adımda Ayarlar ekranına eklenecek.
      theme: acikTema,
      darkTheme: koyuTema,
      themeMode: ThemeMode.system,

      // Geri düğmesi, takvim gibi hazır metinler Türkçe olsun.
      locale: const Locale('tr'),
      supportedLocales: const [Locale('tr')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,

      navigatorObservers: [rotaGozcusu],
      onGenerateRoute: _rotaOlustur,
      onGenerateInitialRoutes: _ilkRotalar,
    );
  }

  /// Uygulama bir adresle açılınca (web'de sayfa yenilenince) kurulan ekranlar:
  /// altta menü, adres bir formunsa üstünde o form.
  static List<Route<void>> _ilkRotalar(String ilkAdres) {
    final yol = Uri.tryParse(ilkAdres)?.path;
    // Düzenleme Geçmiş'ten açılır; formdan çıkınca oraya dönülür.
    final sekme = yol == Adresler._denemeDuzenle
        ? AnaIskelet.gecmisSekmesi
        : AnaIskelet.sekmeBul(yol) ?? 0;
    final ustEkran = AnaIskelet.sekmeBul(yol) == null
        ? _rotaOlustur(RouteSettings(name: ilkAdres))
        : null;
    return [
      _iskeletRotasi(sekme),
      ?ustEkran, // bilinmeyen adreste yoktur, Ana sayfa açılır
    ];
  }

  /// Menülü ana ekran. Adı hangi sekme açık olursa olsun aynıdır; açık
  /// sekmenin adresini ekranın kendisi yazar.
  static Route<void> _iskeletRotasi(int sekme) => MaterialPageRoute<void>(
    settings: const RouteSettings(name: Adresler.anaIskelet),
    builder: (_) => AnaIskelet(ilkSekme: sekme),
  );

  static Route<void>? _rotaOlustur(RouteSettings ayarlar) {
    final adres = Uri.tryParse(ayarlar.name ?? '');
    final sekme = AnaIskelet.sekmeBul(adres?.path);
    if (sekme != null) return _iskeletRotasi(sekme);

    final WidgetBuilder? ekran = switch (adres?.path) {
      Adresler.denemeEkle => (_) => const DenemeEkleEkrani(),
      Adresler.ilkAcilis => (_) => const IlkAcilisEkrani(),
      Adresler.kendiSinaviniEkle => (_) => const KendiSinaviniEkleEkrani(),
      Adresler._denemeDuzenle => (context) {
        final deneme = DepoKapsami.oku(context)
            .denemeBul(adres!.queryParameters['kimlik']);
        return deneme == null
            ? const DenemeBulunamadiEkrani()
            : DenemeEkleEkrani(duzenlenen: deneme);
      },
      _ => null,
    };
    if (ekran == null) return null;
    // settings: adres web'de adres çubuğunda görünsün.
    return MaterialPageRoute<void>(settings: ayarlar, builder: ekran);
  }
}

/// Kayıtlar okunamadığında uygulamanın yerine gösterilen ekran.
class AcilisHatasiUygulamasi extends StatelessWidget {
  const AcilisHatasiUygulamasi({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Net Tutucu',
      debugShowCheckedModeBanner: false,
      theme: acikTema,
      darkTheme: koyuTema,
      home: const Scaffold(
        body: Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Kayıtların açılamadı. Uygulamayı kapatıp yeniden aç.\n'
              'Tarayıcıdaysan sayfayı yenile; gizli sekmede kayıt '
              'çalışmayabilir.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    );
  }
}
