import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:net_tutucu/modeller/sinav_sablonu.dart';
import 'package:net_tutucu/uygulama.dart';
import 'package:net_tutucu/veri/depo.dart';
import 'package:net_tutucu/veri/veritabani.dart';
import 'package:sembast/sembast_memory.dart' show newDatabaseFactoryMemory;

import 'yardimci.dart';

// İlk açılış, kendi sınavını ekleme formu ve Ayarlar.
void main() {
  const telefon = Size(360, 740);
  const genisEkran = Size(1280, 800);
  const soru = 'Hangi sınavlara hazırlanıyorsun?';

  Finder kutu(String kimlik) => find.byKey(ValueKey('sinav_$kimlik'));
  bool isaretli(WidgetTester tester, String kimlik) =>
      tester.widget<CheckboxListTile>(kutu(kimlik)).value!;
  Finder alan(String etiket) => find.widgetWithText(TextField, etiket);
  const ders = 'Ders adı', soruSayisi = 'Soru', bolum = 'Bölüm (isteğe bağlı)';

  Future<void> yaz(
    WidgetTester tester,
    String etiket,
    String metin, [
    int sira = 0,
  ]) async {
    final hedef = alan(etiket).at(sira);
    await tester.ensureVisible(hedef);
    await tester.enterText(hedef, metin);
    await tester.pumpAndSettle();
  }

  /// Sınav seçicideki sınavların adları; menü sonra kapatılır.
  Future<List<String>> secicidekiler(WidgetTester tester) async {
    await dokun(tester, find.byType(PopupMenuButton<SinavSablonu>));
    final adlar = [
      for (final oge in tester.widgetList<CheckedPopupMenuItem<SinavSablonu>>(
        find.byType(CheckedPopupMenuItem<SinavSablonu>),
      ))
        oge.value!.ad,
    ];
    await tester.tapAt(const Offset(5, 700));
    await tester.pumpAndSettle();
    return adlar;
  }

  group('ilk açılış', () {
    for (final (ad, boyut) in [
      ('telefon', telefon),
      ('geniş ekran', genisEkran),
    ]) {
      testWidgets('$ad: sınav seçilmeden geçilmez, seçilen görünür', (
        tester,
      ) async {
        final depo = await uygulamayiAc(tester, boyut, ilkAcilis: true);
        expect(find.text(soru), findsOneWidget);
        final devam = find.widgetWithText(FilledButton, 'Devam et');
        expect(tester.widget<FilledButton>(devam).enabled, isFalse);

        await dokun(tester, kutu('lgs'));
        await dokun(tester, kutu('yds'));
        await dokun(tester, kutu('yds')); // vazgeçildi
        await dokun(tester, kutu('kpss'));
        await dokunVeYaz(tester, devam);

        expect(find.text(soru), findsNothing);
        expect(depo.ilkAcilis, isFalse);
        expect(depo.seciliSablon.kimlik, 'lgs');
        expect(await secicidekiler(tester), ['LGS', 'KPSS']);
      });
    }

    testWidgets('kendi sınavı eklenir, işaretli gelir, seçim kaybolmaz', (
      tester,
    ) async {
      final depo = await uygulamayiAc(tester, telefon, ilkAcilis: true);
      await dokun(tester, kutu('tyt'));
      await dokun(tester, find.text('Kendi sınavını ekle'));
      await yaz(tester, 'Sınav adı', 'Okul');
      await yaz(tester, ders, 'Fizik');
      await yaz(tester, soruSayisi, '20');
      await dokunVeYaz(tester, find.text('Sınavı kaydet'));

      // Hâlâ ilk açılıştayız; seçimi kullanıcı onaylayacak.
      expect(find.text(soru), findsOneWidget);
      expect(depo.ilkAcilis, isTrue);
      final kimlik = depo.kendiSinavlari.single.kimlik;
      expect(isaretli(tester, 'tyt'), isTrue);
      expect(isaretli(tester, kimlik), isTrue);

      await dokunVeYaz(tester, find.text('Devam et'));
      expect(await secicidekiler(tester), ['TYT', 'Okul']);
    });

    testWidgets('denemesi olan kullanıcıya çıkmaz', (tester) async {
      // Önceki sürümden kalmış gibi: deneme var, sınav seçimi kaydı yok.
      final depo = (await tester.runAsync(() async {
        final fabrika = newDatabaseFactoryMemory();
        final db = await veritabaniniFabrikadanAc(fabrika, 'a');
        await (await Depo.ac(db)).denemeKaydet(ornekDeneme('TYT 1'));
        await db.close();
        return Depo.ac(await veritabaniniFabrikadanAc(fabrika, 'a'));
      }))!;
      await tester.pumpWidget(NetTutucuUygulamasi(depo: depo));
      await tester.pumpAndSettle();
      expect(find.text(soru), findsNothing);
      expect(find.text('Son deneme'), findsOneWidget);
      expect(depo.gorunenSinavlar.single.kimlik, 'tyt');
    });

    for (final adres in [
      Adresler.gecmis,
      Adresler.denemeEkle,
      Adresler.sinavDuzenle('x'),
      '/yok',
    ]) {
      testWidgets('başka adresle de atlanamaz: $adres', (tester) async {
        await uygulamayiAc(tester, telefon, ilkAcilis: true, adres: adres);
        expect(find.text(soru), findsOneWidget);
        expect(find.byType(NavigationBar), findsNothing);
      });
    }

    testWidgets('sınav formu yenilenip kapatılınca ilk açılışa dönülür', (
      tester,
    ) async {
      await uygulamayiAc(
        tester,
        telefon,
        ilkAcilis: true,
        adres: Adresler.kendiSinaviniEkle,
      );
      expect(find.text('Sınav bilgileri'), findsOneWidget);
      await dokun(tester, find.byType(BackButton));
      expect(find.text(soru), findsOneWidget);
    });

    testWidgets('seçim yapıldıktan sonra adresiyle açılmaz', (tester) async {
      await uygulamayiAc(tester, telefon, adres: Adresler.ilkAcilis);
      expect(find.text(soru), findsNothing);
    });
  });

  group('sınav formu', () {
    Future<Depo> formuAc(WidgetTester tester, {Size boyut = telefon}) =>
        uygulamayiAc(tester, boyut, adres: Adresler.kendiSinaviniEkle);
    Future<void> kaydet(WidgetTester tester) =>
        dokunVeYaz(tester, find.text('Sınavı kaydet'));

    for (final (ad, boyut) in [
      ('telefon', telefon),
      ('geniş ekran', genisEkran),
    ]) {
      testWidgets('$ad: dersler eklenir, sıralanır, silinir, kaydedilir', (
        tester,
      ) async {
        final depo = await formuAc(tester, boyut: boyut);
        await yaz(tester, 'Sınav adı', '  Okul Sınavı ');
        await dokun(tester, find.text('3 yanlış'));
        for (final (sira, (dersAdi, soru, bolumAdi)) in [
          ('Fizik', '10', 'Fen'),
          ('Tarih', '5', ''),
          ('Silinecek', '7', ''),
          ('Kimya', '8', 'fen'),
        ].indexed) {
          if (sira > 0) await dokun(tester, find.text('Ders ekle'));
          await yaz(tester, ders, dersAdi, sira);
          await yaz(tester, soruSayisi, soru, sira);
          await yaz(tester, bolum, bolumAdi, sira);
        }
        await dokun(tester, find.byTooltip('3. dersi sil'));
        expect(find.text('3 ders · 23 soru'), findsOneWidget);
        await dokun(tester, find.byTooltip('2. dersi yukarı taşı'));
        await kaydet(tester);

        final sinav = depo.kendiSinavlari.single;
        expect(sinav.ad, 'Okul Sınavı');
        expect(sinav.yanlisKurali, 3);
        expect(
          [for (final b in sinav.bolumler) (b.ad, b.dersler.length)],
          [('Tarih', 1), ('Fen', 2)],
        );
        expect(sinav.dersler.map((d) => d.ad), ['Tarih', 'Fizik', 'Kimya']);
        // Kimlikler rastgele ve birbirinden farklı.
        expect({
          sinav.kimlik,
          ...sinav.dersler.map((d) => d.kimlik),
        }, hasLength(4));
        expect(sinav.kimlik, hasLength(36));
        // Ayarlar'a dönülür; yeni sınav seçili gelir.
        expect(find.text('Kendi sınavlarım'), findsOneWidget);
        expect(depo.seciliSablon.kimlik, sinav.kimlik);
      });
    }

    testWidgets('eksik ve yanlış bilgi kaydedilmez', (tester) async {
      final depo = await formuAc(tester);
      await kaydet(tester);
      expect(find.text('Sınav adını gir.'), findsOneWidget);
      expect(find.text('Ders adını gir.'), findsOneWidget);
      expect(find.text('En az 1 soru.'), findsOneWidget);

      // Var olan sınavın adı; büyük/küçük harf ve boşluk fark etmez.
      await yaz(tester, 'Sınav adı', ' ayt  sayısal ');
      await yaz(tester, ders, 'Fizik');
      await yaz(tester, soruSayisi, '0');
      expect(find.text('Bu adda bir sınav zaten var.'), findsOneWidget);
      expect(find.text('En az 1 soru.'), findsOneWidget);
      await yaz(tester, soruSayisi, '5');
      await kaydet(tester);
      expect(depo.kendiSinavlari, isEmpty);

      await yaz(tester, 'Sınav adı', '   ');
      await kaydet(tester);
      expect(depo.kendiSinavlari, isEmpty);

      await yaz(tester, 'Sınav adı', 'Okul');
      await dokun(tester, find.text('Ders ekle'));
      await yaz(tester, ders, 'FİZİK', 1);
      await yaz(tester, soruSayisi, '5', 1);
      expect(find.text('Bu ders zaten var.'), findsOneWidget);
      await kaydet(tester);
      expect(depo.kendiSinavlari, isEmpty);

      await yaz(tester, ders, 'Kimya', 1);
      await kaydet(tester);
      expect(depo.kendiSinavlari, hasLength(1));
    });

    testWidgets('klavyede "İleri" düğmeleri atlayıp kutuları gezer', (
      tester,
    ) async {
      await formuAc(tester);
      await dokun(tester, find.text('Ders ekle'));
      await dokun(tester, alan('Sınav adı'));
      for (final (etiket, sira) in [
        (ders, 0),
        (soruSayisi, 0),
        (bolum, 0),
        (ders, 1),
        (soruSayisi, 1),
        (bolum, 1),
      ]) {
        await tester.testTextInput.receiveAction(TextInputAction.next);
        await tester.pumpAndSettle();
        final kutu = tester.state<EditableTextState>(
          find.descendant(
            of: alan(etiket).at(sira),
            matching: find.byType(EditableText),
          ),
        );
        expect(kutu.widget.focusNode.hasFocus, isTrue, reason: '$etiket $sira');
      }
      expect(find.text('4 yanlış 1 doğruyu götürür.'), findsOneWidget);
    });

    testWidgets('son ders silinemez', (tester) async {
      await formuAc(tester);
      final sil = find.widgetWithIcon(IconButton, Icons.delete_outline);
      expect(tester.widget<IconButton>(sil).onPressed, isNull);
    });

    testWidgets('boş formdan sormadan, yarım formdan sorarak çıkılır', (
      tester,
    ) async {
      final depo = await formuAc(tester);
      await dokun(tester, find.text('Vazgeç'));
      expect(find.text('Sınav bilgileri'), findsNothing);

      await dokun(tester, find.text('Kendi sınavını ekle'));
      await yaz(tester, ders, 'Fizik');
      await dokun(tester, find.byType(BackButton));
      expect(find.text('Formdan çıkılsın mı?'), findsOneWidget);
      await dokun(tester, find.text('Forma dön'));
      expect(find.text('Fizik'), findsOneWidget);
      await dokun(tester, find.text('Vazgeç'));
      await dokun(tester, find.text('Kaydetmeden çık'));
      expect(find.text('Sınav bilgileri'), findsNothing);
      expect(depo.kendiSinavlari, isEmpty);
    });

    testWidgets('düzenlemede kimlikler ve eski deneme aynı kalır', (
      tester,
    ) async {
      final deneme = ornekDeneme(
        'Okul 1',
        kopya: kendiSinavi,
        sayilar: {'d-fizik': (8, 2), 'd-mat': (12, 0)},
      );
      final depo = await uygulamayiAc(
        tester,
        telefon,
        kendiSinavlari: [kendiSinavi],
        denemeler: [deneme],
        adres: Adresler.ayarlar,
      );
      await dokun(tester, find.byTooltip('Okul Sınavı: düzenle'));
      // Bölümü olmayan dersin bölüm kutusu boş gelir.
      expect(
        [
          for (var i = 0; i < 3; i++)
            tester.widget<TextField>(alan(bolum).at(i)).controller!.text,
        ],
        ['Fen', 'Fen', ''],
      );
      // Kendi adı "zaten var" sayılmaz.
      expect(find.text('Bu adda bir sınav zaten var.'), findsNothing);

      await yaz(tester, 'Sınav adı', 'Yeni Ad');
      await yaz(tester, ders, 'Fizik Yeni');
      await yaz(tester, soruSayisi, '3');
      await dokun(tester, find.text('Götürmez'));
      await dokun(tester, find.byTooltip('2. dersi sil'));
      await dokunVeYaz(tester, find.text('Değişiklikleri kaydet'));

      final sinav = depo.kendiSinavlari.single;
      expect((sinav.kimlik, sinav.ad), ('kendi-1', 'Yeni Ad'));
      expect(sinav.dersler.map((d) => d.kimlik), ['d-fizik', 'd-mat']);
      expect(depo.denemeBul('Okul 1')!.kaydaCevir(), deneme.kaydaCevir());
      expect(depo.denemeBul('Okul 1')!.toplamNet, 19.5);

      // Eski deneme yeni adlı sınavın altında, eski netiyle görünür.
      depo.sinavSec(sinav);
      await tester.pumpAndSettle();
      await dokun(tester, find.text('Geçmiş'));
      expect(find.text('Okul 1'), findsOneWidget);
      expect(find.text('19,5'), findsOneWidget);
    });

    testWidgets('grafikte açık olan ders silinip yenisi eklenince de çizilir', (
      tester,
    ) async {
      final depo = await uygulamayiAc(
        tester,
        telefon,
        kendiSinavlari: [kendiSinavi],
        denemeler: [ornekDeneme('Okul 1', kopya: kendiSinavi)],
        adres: Adresler.grafik,
      );
      depo.sinavSec(kendiSinavi);
      await tester.pumpAndSettle();
      await dokun(tester, find.text('Ders'));
      await dokun(tester, find.text('Kimya'));
      await dokun(tester, find.text('Fizik'));
      // Hiçbir denemede bulunmayan dersler: çizgiler boş kalır.
      await tester.runAsync(
        () => depo.sinavKaydet(
          const SinavSablonu(
            kimlik: 'kendi-1',
            ad: 'Okul Sınavı',
            yanlisKurali: 4,
            bolumler: [
              Bolum('Yeni', [Ders('y1', 'Yeni 1', 5), Ders('y2', 'Yeni 2', 5)]),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(LineChart), findsOneWidget);
      await dokun(tester, find.text('Ders'));
      expect(find.byType(LineChart), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('olmayan sınavın düzenleme adresinde uyarı çıkar', (
      tester,
    ) async {
      await uygulamayiAc(tester, telefon, adres: Adresler.sinavDuzenle('tyt'));
      expect(find.text('Bu sınav bulunamadı'), findsOneWidget);
      await dokun(tester, find.text('Ayarlar\'a dön'));
      expect(find.text('Sınav seçimi'), findsOneWidget);
    });
  });

  group('Ayarlar', () {
    testWidgets('gizlenen sınav seçicide görünmez, denemesi durur', (
      tester,
    ) async {
      final depo = await uygulamayiAc(
        tester,
        telefon,
        denemeler: [ornekDeneme('TYT 1')],
        adres: Adresler.ayarlar,
      );
      await dokunVeYaz(tester, kutu('tyt'));
      expect(depo.seciliSablon.kimlik, 'ayt_sayisal');
      expect(await secicidekiler(tester), isNot(contains('TYT')));
      expect(depo.denemeBul('TYT 1'), isNotNull);
      await dokunVeYaz(tester, kutu('tyt'));
      expect(await secicidekiler(tester), contains('TYT'));
    });

    testWidgets('son sınavın işareti kaldırılamaz', (tester) async {
      final depo = await uygulamayiAc(tester, telefon, adres: Adresler.ayarlar);
      for (final hazir in hazirSablonlar.skip(1)) {
        await dokunVeYaz(tester, kutu(hazir.kimlik));
      }
      expect(tester.widget<CheckboxListTile>(kutu('tyt')).onChanged, isNull);
      expect(depo.gorunenSinavlar.single.kimlik, 'tyt');
    });

    testWidgets('denemesi olmayan sınav onayla silinir', (tester) async {
      final depo = await uygulamayiAc(
        tester,
        telefon,
        kendiSinavlari: [kendiSinavi],
        adres: Adresler.ayarlar,
      );
      expect(
        find.text('3 ders · 40 soru · 4 yanlış 1 doğruyu götürür'),
        findsOneWidget,
      );
      await dokun(tester, find.byTooltip('Okul Sınavı: sil'));
      await dokun(tester, find.text('Vazgeç'));
      expect(depo.kendiSinavlari, hasLength(1));

      await dokun(tester, find.byTooltip('Okul Sınavı: sil'));
      await dokunVeYaz(tester, find.text('Sınavı sil'));
      expect(depo.kendiSinavlari, isEmpty);
      expect(find.text('Sınav silindi.'), findsOneWidget);
    });

    testWidgets('denemesi olan sınav silinemez', (tester) async {
      final depo = await uygulamayiAc(
        tester,
        telefon,
        kendiSinavlari: [kendiSinavi],
        denemeler: [ornekDeneme('Okul 1', kopya: kendiSinavi)],
        adres: Adresler.ayarlar,
      );
      await dokun(tester, find.byTooltip('Okul Sınavı: sil'));
      expect(find.text('Denemesi olan sınav silinemez'), findsOneWidget);
      expect(find.text('Sınavı sil'), findsNothing);
      await dokun(tester, find.text('Tamam'));
      expect(depo.kendiSinavlari, hasLength(1));
    });

    testWidgets('seçili tek sınav silinemez', (tester) async {
      final depo = await uygulamayiAc(
        tester,
        telefon,
        kendiSinavlari: [kendiSinavi],
        adres: Adresler.ayarlar,
      );
      await tester.runAsync(() => depo.gorunenleriSec({'kendi-1'}));
      await tester.pumpAndSettle();
      await dokun(tester, find.byTooltip('Okul Sınavı: sil'));
      expect(find.text('Bu sınav şimdi silinemez'), findsOneWidget);
    });

    testWidgets('sınav silinince eski "Geri al" ekrandan kalkar', (
      tester,
    ) async {
      final depo = await uygulamayiAc(
        tester,
        telefon,
        kendiSinavlari: [kendiSinavi],
        denemeler: [ornekDeneme('Okul 1', kopya: kendiSinavi)],
        adres: Adresler.gecmis,
      );
      depo.sinavSec(kendiSinavi);
      await tester.pumpAndSettle();
      await dokun(tester, find.text('Okul 1'));
      await dokun(tester, find.text('Sil'));
      await dokunVeYaz(tester, find.text('Denemeyi sil'));
      expect(find.text('Geri al'), findsOneWidget);

      await dokun(tester, find.text('Ayarlar'));
      await dokun(tester, find.byTooltip('Okul Sınavı: sil'));
      await dokunVeYaz(tester, find.text('Sınavı sil'));
      expect(find.text('Geri al'), findsNothing);
      expect(depo.kendiSinavlari, isEmpty);
    });

    testWidgets('tema seçilir ve hemen uygulanır', (tester) async {
      final depo = await uygulamayiAc(tester, telefon, adres: Adresler.ayarlar);
      Brightness parlaklik() =>
          Theme.of(tester.element(find.text('Görünüm'))).brightness;

      await dokunVeYaz(tester, find.text('Koyu'));
      expect(parlaklik(), Brightness.dark);
      await dokunVeYaz(tester, find.text('Açık'));
      expect(parlaklik(), Brightness.light);

      // "Cihaz" cihazın ayarını izler.
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      await tester.pumpAndSettle();
      expect(parlaklik(), Brightness.light);
      await dokunVeYaz(tester, find.text('Cihaz'));
      expect(parlaklik(), Brightness.dark);
      expect(depo.tema, TemaSecimi.cihaz);
    });

    testWidgets('geçici "İlk açılışı göster" düğmesi yok', (tester) async {
      await uygulamayiAc(tester, telefon, adres: Adresler.ayarlar);
      expect(find.text('İlk açılışı göster'), findsNothing);
    });
  });
}
