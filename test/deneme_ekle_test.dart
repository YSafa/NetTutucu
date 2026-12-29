import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:net_tutucu/modeller/sinav_sablonu.dart';
import 'package:net_tutucu/veri/depo.dart';

import 'yardimci.dart';

void main() {
  const telefon = Size(360, 740);

  Finder kutu(String ad) => find.byKey(ValueKey(ad));

  Future<void> yaz(WidgetTester tester, String ad, String metin) async {
    await tester.ensureVisible(kutu(ad));
    await tester.enterText(kutu(ad), metin);
    await tester.pumpAndSettle();
  }

  String metni(WidgetTester tester, String ad) =>
      tester.widget<Text>(kutu(ad)).data!;

  Future<void> sinavSec(WidgetTester tester, String ad) async {
    await dokun(tester, find.byType(PopupMenuButton<SinavSablonu>));
    await dokun(
      tester,
      find.widgetWithText(CheckedPopupMenuItem<SinavSablonu>, ad),
    );
  }

  /// Uygulamayı açar, istenirse sınavı değiştirir ve formu açar.
  Future<Depo> formuAc(WidgetTester tester, {String? sinav}) async {
    final depo = await uygulamayiAc(tester, telefon);
    if (sinav != null) await sinavSec(tester, sinav);
    await dokun(tester, find.text('Deneme ekle'));
    return depo;
  }

  Future<void> kaydet(WidgetTester tester) =>
      dokun(tester, find.text('Denemeyi kaydet'));

  for (final (ad, boyut) in [
    ('telefon', telefon),
    ('geniş ekran', const Size(1280, 800)),
  ]) {
    testWidgets('$ad: seçicide bütün hazır sınavlar var', (tester) async {
      final depo = await uygulamayiAc(tester, boyut);
      await dokun(tester, find.byType(PopupMenuButton<SinavSablonu>));
      for (final sablon in hazirSablonlar) {
        expect(
          find.widgetWithText(CheckedPopupMenuItem<SinavSablonu>, sablon.ad),
          findsOneWidget,
        );
      }
      // En uzun ad dar üst çubuğu taşırmamalı (taşarsa test hata verir).
      await dokun(
        tester,
        find.widgetWithText(
          CheckedPopupMenuItem<SinavSablonu>,
          'AYT Eşit Ağırlık',
        ),
      );
      expect(depo.seciliSablon.kimlik, 'ayt_esit_agirlik');
    });

    testWidgets('$ad: form bütün sınavlarda taşmadan açılır', (tester) async {
      final depo = await uygulamayiAc(tester, boyut);
      for (final sablon in hazirSablonlar) {
        depo.sinavSec(sablon);
        await tester.pumpAndSettle();
        await dokun(tester, find.text('Deneme ekle'));
        for (final ders in sablon.dersler) {
          expect(kutu('${ders.kimlik}_doğru'), findsOneWidget);
        }
        await dokun(tester, find.text('Vazgeç'));
      }
    });
  }

  testWidgets('net yazdıkça hesaplanır, kayıt Geçmiş\'te görünür', (
    tester,
  ) async {
    final depo = await formuAc(tester, sinav: 'LGS');
    await yaz(tester, 'ad', '  LGS Deneme 1 ');
    await yaz(tester, 'lgs_turkce_doğru', '17');
    expect(metni(tester, 'lgs_turkce_net'), '17');
    await yaz(tester, 'lgs_turkce_yanlış', '1');
    expect(metni(tester, 'lgs_turkce_net'), '16,67');
    expect(metni(tester, 'toplam'), '16,67');

    await kaydet(tester);
    expect(find.text('Deneme kaydedildi.'), findsOneWidget);

    final kayit = depo.seciliSinavinDenemeleri.single;
    expect(kayit.ad, 'LGS Deneme 1');
    expect(kayit.yayin, isNull); // isteğe bağlı
    expect(kayit.sonuclar.last.dogru, 0); // boş kutu 0 sayıldı
    expect(kayit.toplamNet, 17 - 1 / 3); // yuvarlanmadı
    final bugun = DateTime.now();
    expect(kayit.tarih, DateTime.utc(bugun.year, bugun.month, bugun.day));

    await dokun(tester, find.text('Geçmiş'));
    expect(find.text('LGS Deneme 1'), findsOneWidget);
    expect(find.text('16,67'), findsOneWidget);

    // Başka sınav seçilince listeden çıkar.
    await sinavSec(tester, 'KPSS');
    expect(find.text('LGS Deneme 1'), findsNothing);
  });

  testWidgets('hata dersin satırında çıkar ve kaydı engeller', (tester) async {
    final depo = await formuAc(tester);
    await yaz(tester, 'ad', 'TYT 1');
    await yaz(tester, 'tyt_fizik_doğru', '5');
    await yaz(tester, 'tyt_fizik_yanlış', '3');
    const hata = 'Fizik: doğru ve yanlış toplamı 7 soruyu aşamaz.';
    expect(find.text(hata), findsOneWidget);
    expect(metni(tester, 'tyt_fizik_net'), '—');
    expect(metni(tester, 'toplam'), '—');

    // Fizik ile bir sonraki dersin (Kimya) arasında durmalı.
    final hataY = tester.getCenter(find.text(hata)).dy;
    expect(hataY, greaterThan(tester.getCenter(kutu('tyt_fizik_doğru')).dy));
    expect(hataY, lessThan(tester.getCenter(kutu('tyt_kimya_doğru')).dy));

    await kaydet(tester);
    expect(depo.seciliSinavinDenemeleri, isEmpty);

    // Düzeltilince kaydedilir.
    await yaz(tester, 'tyt_fizik_yanlış', '2');
    expect(find.text(hata), findsNothing);
    await kaydet(tester);
    expect(depo.seciliSinavinDenemeleri.single.toplamNet, 4.5);
  });

  testWidgets('ad ve en az bir ders sonucu zorunlu', (tester) async {
    final depo = await formuAc(tester);
    await kaydet(tester);
    expect(find.text('Deneme adını gir.'), findsOneWidget);
    expect(find.text('En az bir dersin sonucunu gir.'), findsOneWidget);

    await yaz(tester, 'ad', '   '); // yalnızca boşluk ad sayılmaz
    await yaz(tester, 'tyt_turkce_doğru', '0');
    await kaydet(tester);
    expect(find.text('Deneme adını gir.'), findsOneWidget);
    expect(find.text('En az bir dersin sonucunu gir.'), findsNothing);
    expect(depo.seciliSinavinDenemeleri, isEmpty);

    await yaz(tester, 'ad', 'TYT 1');
    await kaydet(tester);
    expect(depo.seciliSinavinDenemeleri, hasLength(1));
  });

  testWidgets('kutulara rakamdan başka bir şey yazılamaz', (tester) async {
    await formuAc(tester);
    await yaz(tester, 'tyt_turkce_doğru', '-1a2,');
    expect(find.text('12'), findsNWidgets(3)); // kutu, dersin neti, toplam
  });

  for (final sinav in ['YDS', 'YÖKDİL']) {
    testWidgets('$sinav: "net" yerine "doğru sayısı" yazar', (tester) async {
      final depo = await formuAc(tester, sinav: sinav);
      expect(find.text('Toplam doğru sayısı'), findsOneWidget);
      expect(find.text('Doğru sayısı'), findsOneWidget);
      expect(find.text('Net'), findsNothing);

      await yaz(tester, 'ad', 'Dil 1');
      final ders = depo.seciliSablon.dersler.single.kimlik;
      await yaz(tester, '${ders}_doğru', '60');
      await yaz(tester, '${ders}_yanlış', '20');
      expect(metni(tester, 'toplam'), '60');

      await kaydet(tester);
      await dokun(tester, find.text('Geçmiş'));
      expect(find.text('doğru sayısı'), findsOneWidget);
      expect(find.text('net'), findsNothing);
    });
  }

  testWidgets('boş formdan sormadan, yarım formdan sorarak çıkılır', (
    tester,
  ) async {
    final depo = await formuAc(tester);
    const soru = 'Formdan çıkılsın mı?';
    final form = find.text('Ders sonuçları');

    await dokun(tester, find.text('Vazgeç'));
    expect(form, findsNothing);

    await dokun(tester, find.text('Deneme ekle'));
    await yaz(tester, 'tyt_turkce_doğru', '12');

    // Üç çıkış yolu da sorar; vazgeçince girilenler durur.
    for (final cik in [
      () => dokun(tester, find.text('Vazgeç')),
      () => dokun(tester, find.byType(BackButton)),
      () async {
        await tester.binding.handlePopRoute(); // Android geri tuşu
        await tester.pumpAndSettle();
      },
    ]) {
      await cik();
      expect(find.text(soru), findsOneWidget);
      await dokun(tester, find.text('Forma dön'));
      expect(metni(tester, 'tyt_turkce_net'), '12');
    }

    await dokun(tester, find.text('Vazgeç'));
    await dokun(tester, find.text('Kaydetmeden çık'));
    expect(form, findsNothing);
    expect(depo.seciliSinavinDenemeleri, isEmpty);
  });
}
