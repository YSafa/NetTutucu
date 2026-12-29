import 'package:material_ui/material_ui.dart';

import 'ekranlar/ana_iskelet.dart';
import 'ekranlar/deneme_bulunamadi_ekrani.dart';
import 'ekranlar/deneme_ekle_ekrani.dart';
import 'ekranlar/ilk_acilis_ekrani.dart';
import 'ekranlar/kendi_sinavini_ekle_ekrani.dart';
import 'tema/tema.dart';
import 'veri/depo.dart';

/// Menünün üstüne açılan ekranların adresleri.
///
/// Ekranlar bu adlarla açılır. Web'de adres çubuğunda da göründükleri için
/// sayfa yenilendiğinde aynı ekran yeniden açılır.
abstract final class Adresler {
  static const anaIskelet = '/';
  static const denemeEkle = '/deneme-ekle';
  static const ilkAcilis = '/ilk-acilis';
  static const kendiSinaviniEkle = '/kendi-sinavini-ekle';

  /// Hangi denemenin düzenlendiği adreste yazar; sayfa yenilenince de bilinir.
  static const _denemeDuzenle = '/deneme-duzenle';
  static String denemeDuzenle(String kimlik) =>
      '$_denemeDuzenle?kimlik=$kimlik';
}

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

      routes: {
        // Adresle birlikte bir sekme gönderildiyse menü o sekmede açılır.
        Adresler.anaIskelet: (context) => AnaIskelet(
          ilkSekme: ModalRoute.settingsOf(context)?.arguments as int? ?? 0,
        ),
        Adresler.denemeEkle: (_) => const DenemeEkleEkrani(),
        Adresler.ilkAcilis: (_) => const IlkAcilisEkrani(),
        Adresler.kendiSinaviniEkle: (_) => const KendiSinaviniEkleEkrani(),
      },
      // Yukarıdaki tabloda olmayan, içinde kimlik taşıyan adresler.
      onGenerateRoute: (ayarlar) {
        final adres = Uri.parse(ayarlar.name ?? '');
        if (adres.path != Adresler._denemeDuzenle) return null;
        return MaterialPageRoute<void>(
          settings: ayarlar, // web'de adres çubuğunda görünsün
          builder: (context) {
            final deneme = DepoKapsami.oku(context)
                .denemeBul(adres.queryParameters['kimlik']);
            return deneme == null
                ? const DenemeBulunamadiEkrani()
                : DenemeEkleEkrani(duzenlenen: deneme);
          },
        );
      },
    );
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
