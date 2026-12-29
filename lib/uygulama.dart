import 'package:material_ui/material_ui.dart';

import 'ekranlar/ana_iskelet.dart';
import 'ekranlar/bulunamadi_ekrani.dart';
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

  /// Neyin düzenlendiği adreste yazar; sayfa yenilenince de bilinir.
  static const _denemeDuzenle = '/deneme-duzenle';
  static String denemeDuzenle(String kimlik) =>
      '$_denemeDuzenle?kimlik=$kimlik';
  static const _sinavDuzenle = '/sinav-duzenle';
  static String sinavDuzenle(String kimlik) => '$_sinavDuzenle?kimlik=$kimlik';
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
    return DepoKapsami(
      depo: depo,
      // Tema seçimi değişince uygulama yeni temayla çizilir.
      child: Builder(
        builder: (context) => _uygulama(DepoKapsami.izle(context).tema),
      ),
    );
  }

  Widget _uygulama(TemaSecimi tema) {
    return MaterialApp(
      title: 'Net Tutucu',
      debugShowCheckedModeBanner: false,

      theme: acikTema,
      darkTheme: koyuTema,
      themeMode: switch (tema) {
        TemaSecimi.cihaz => ThemeMode.system,
        TemaSecimi.acik => ThemeMode.light,
        TemaSecimi.koyu => ThemeMode.dark,
      },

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
  List<Route<void>> _ilkRotalar(String ilkAdres) {
    final yol = Uri.tryParse(ilkAdres)?.path;
    if (depo.ilkAcilis) {
      return [
        _ilkAcilisRotasi(),
        if (yol == Adresler.kendiSinaviniEkle)
          ?_rotaOlustur(RouteSettings(name: ilkAdres)),
      ];
    }
    // Formdan çıkınca, formun açıldığı sekmeye dönülür.
    final sekme = AnaIskelet.sekmeBul(switch (yol) {
      Adresler._denemeDuzenle => Adresler.gecmis,
      Adresler.kendiSinaviniEkle || Adresler._sinavDuzenle => Adresler.ayarlar,
      _ => yol,
    });
    final ustEkran = AnaIskelet.sekmeBul(yol) == null
        ? _rotaOlustur(RouteSettings(name: ilkAdres))
        : null;
    return [
      _iskeletRotasi(sekme ?? 0),
      ?ustEkran, // bilinmeyen adreste yoktur, Ana sayfa açılır
    ];
  }

  /// Menülü ana ekran. Adı hangi sekme açık olursa olsun aynıdır; açık
  /// sekmenin adresini ekranın kendisi yazar.
  static Route<void> _iskeletRotasi(int sekme) => MaterialPageRoute<void>(
    settings: const RouteSettings(name: Adresler.anaIskelet),
    builder: (_) => AnaIskelet(ilkSekme: sekme),
  );

  static Route<void> _ilkAcilisRotasi() => MaterialPageRoute<void>(
    settings: const RouteSettings(name: Adresler.ilkAcilis),
    builder: (_) => const IlkAcilisEkrani(),
  );

  Route<void>? _rotaOlustur(RouteSettings ayarlar) {
    final adres = Uri.tryParse(ayarlar.name ?? '');
    // Sınav seçilmeden yalnızca kendi sınavını ekleme formu açılabilir;
    // adres çubuğuna başka bir adres yazılsa da.
    if (depo.ilkAcilis && adres?.path != Adresler.kendiSinaviniEkle) {
      return _ilkAcilisRotasi();
    }
    final sekme = AnaIskelet.sekmeBul(adres?.path);
    if (sekme != null) return _iskeletRotasi(sekme);

    final WidgetBuilder? ekran = switch (adres?.path) {
      Adresler.denemeEkle => (_) => const DenemeEkleEkrani(),
      Adresler.kendiSinaviniEkle => (_) => const KendiSinaviniEkleEkrani(),
      Adresler._sinavDuzenle => (context) {
        final sinav = DepoKapsami.oku(context)
            .kendiSinaviBul(adres!.queryParameters['kimlik']);
        return sinav == null
            ? const BulunamadiEkrani.sinav()
            : KendiSinaviniEkleEkrani(duzenlenen: sinav);
      },
      Adresler._denemeDuzenle => (context) {
        final deneme = DepoKapsami.oku(context)
            .denemeBul(adres!.queryParameters['kimlik']);
        return deneme == null
            ? const BulunamadiEkrani.deneme()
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
