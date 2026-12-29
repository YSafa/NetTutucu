import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:net_tutucu/uygulama.dart';

import 'yardimci.dart';

// Her ekranın açılabildiğini ve geri dönülebildiğini denetler.
void main() {
  // Sayfa açıklamaları her ekranda farklı; hangi ekranda olduğumuzu gösterir.
  const anaSayfa = 'Deneme sonuçların ve net gelişimin bir arada.';
  const aciklamalar = {
    'Geçmiş': 'Denemelerini incele ve ders sonuçlarına ulaş.',
    'Grafik': 'Deneme sonuçlarının zaman içinde nasıl değiştiğini gör.',
    'Ayarlar': 'Sınavlarını, görünümü ve yedeklerini yönet.',
    'Ana sayfa': anaSayfa,
  };

  // Aynı geçişler hem telefonda (alt menü) hem geniş ekranda (sol menü).
  for (final (ad, boyut, menu) in [
    ('telefon', const Size(360, 740), NavigationBar),
    ('geniş ekran', const Size(1280, 800), ListTile),
  ]) {
    testWidgets('$ad: menüyle bütün sekmelere geçilir', (tester) async {
      await uygulamayiAc(tester, boyut);
      expect(find.text(anaSayfa), findsOneWidget);

      for (final MapEntry(key: sekme, value: aciklama) in aciklamalar.entries) {
        await dokun(
          tester,
          find.descendant(of: find.byType(menu), matching: find.text(sekme)),
        );
        expect(find.text(aciklama), findsOneWidget);
      }
    });
  }

  testWidgets('Deneme ekle açılır ve geri dönülür', (tester) async {
    await uygulamayiAc(tester, const Size(360, 740));
    await dokun(tester, find.text('Deneme ekle'));
    expect(
      find.text('TYT denemenin bilgilerini ve sonuçlarını gir.'),
      findsOneWidget,
    );

    await dokun(tester, find.byType(BackButton));
    expect(find.text(anaSayfa), findsOneWidget);
  });

  testWidgets('İlk açılış ve Kendi sınavını ekle açılır', (tester) async {
    await uygulamayiAc(tester, const Size(360, 740));
    await dokun(tester, find.text('Ayarlar'));
    await dokun(tester, find.text('İlk açılışı göster'));
    expect(find.text('Hangi sınavlara hazırlanıyorsun?'), findsOneWidget);

    await dokun(tester, find.text('Kendi sınavını ekle'));
    expect(find.textContaining('Sınavın derslerini'), findsOneWidget);

    await dokun(tester, find.byType(BackButton));
    await dokun(tester, find.text('Devam et'));
    expect(find.text(aciklamalar['Ayarlar']!), findsOneWidget);
  });

  testWidgets('Geri tuşu önce ana sayfaya döner', (tester) async {
    await uygulamayiAc(tester, const Size(360, 740));
    await dokun(tester, find.text('Grafik'));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text(anaSayfa), findsOneWidget);
  });

  group('web adresi', () {
    const telefon = Size(360, 740);

    /// Tarayıcıya bildirilen adresleri toplar; sonuncusu adres çubuğundadır.
    List<String> adresleriDinle(WidgetTester tester) {
      final adresler = <String>[];
      final kanal = tester.binding.defaultBinaryMessenger;
      kanal.setMockMethodCallHandler(SystemChannels.navigation, (cagri) async {
        if (cagri.method == 'routeInformationUpdated') {
          adresler.add((cagri.arguments as Map)['uri'] as String);
        }
        return null;
      });
      addTearDown(
        () => kanal.setMockMethodCallHandler(SystemChannels.navigation, null),
      );
      return adresler;
    }

    const sekmeAdresleri = {
      'Geçmiş': Adresler.gecmis,
      'Grafik': Adresler.grafik,
      'Ayarlar': Adresler.ayarlar,
      'Ana sayfa': Adresler.anaIskelet,
    };

    testWidgets('açık sekme adrese yazılır', (tester) async {
      final adresler = adresleriDinle(tester);
      await uygulamayiAc(tester, telefon);
      expect(adresler.last, '/');
      for (final MapEntry(key: sekme, value: adres) in sekmeAdresleri.entries) {
        await dokun(
          tester,
          find.descendant(
            of: find.byType(NavigationBar),
            matching: find.text(sekme),
          ),
        );
        expect(adresler.last, adres);
      }
    });

    for (final MapEntry(key: sekme, value: adres) in sekmeAdresleri.entries) {
      testWidgets('yenilenince aynı sekme açılır: $sekme', (tester) async {
        final adresler = adresleriDinle(tester);
        await uygulamayiAc(tester, telefon, adres: adres);
        expect(find.text(aciklamalar[sekme]!), findsOneWidget);
        expect(adresler.last, adres);
      });
    }

    testWidgets('formda formun, çıkınca sekmenin adresi yazar', (tester) async {
      final adresler = adresleriDinle(tester);
      await uygulamayiAc(tester, telefon, adres: Adresler.gecmis);
      await dokun(tester, find.text('Deneme ekle'));
      expect(adresler.last, Adresler.denemeEkle);
      await dokun(tester, find.byType(BackButton));
      expect(adresler.last, Adresler.gecmis);
    });

    testWidgets('düzenleme formu yenilenip kapatılınca Geçmiş açılır', (
      tester,
    ) async {
      final adresler = adresleriDinle(tester);
      final adres = Adresler.denemeDuzenle('d1');
      await uygulamayiAc(
        tester,
        telefon,
        adres: adres,
        denemeler: [ornekDeneme('Deneme', kimlik: 'd1')],
      );
      expect(find.text('Denemeyi düzenle'), findsOneWidget);
      expect(adresler.last, adres);
      await dokun(tester, find.byType(BackButton));
      expect(find.text(aciklamalar['Geçmiş']!), findsOneWidget);
      expect(adresler.last, Adresler.gecmis);
    });

    testWidgets('bilinmeyen adreste Ana sayfa açılır', (tester) async {
      await uygulamayiAc(tester, telefon, adres: '/yok');
      expect(find.text(anaSayfa), findsOneWidget);
    });
  });
}
