<img src="web/icons/Icon-192.png" alt="" width="72">

# Net Tutucu

Deneme sınavlarının doğru ve yanlış sayılarından net hesaplayan, sonuçları tablo ve çizgi
grafikte gösteren uygulama. Android'de ve tarayıcıda çalışır.

Hesap açmak gerekmez, sunucusu yoktur: denemelerin yalnızca kendi cihazında durur.

- **Tarayıcıda aç:** <https://ysafa.github.io/NetTutucu/>
- **Android için indir:** [net-tutucu.apk](https://github.com/YSafa/NetTutucu/releases/latest/download/net-tutucu.apk) (yaklaşık 53 MB, Android 7 ve üstü)

## Android'e kurma

1. Yukarıdaki APK'yı telefonunda indirip aç.
2. Telefon "bilinmeyen uygulama yükleme" izni isterse ver; kurduktan sonra izni kapatabilirsin.
   Uygulama Play Store'dan gelmediği için Play Protect de uyarı gösterebilir.
3. Yeni sürümü eskisini **kaldırmadan** üstüne kur. Kaldırırsan kayıtların silinir.

Uygulama kendiliğinden güncellenmez; yeni sürümler [Releases](https://github.com/YSafa/NetTutucu/releases)
sayfasında çıkar.

> Kayıtların yalnızca o cihazda veya tarayıcıda durur. Tarayıcı verilerini temizlersen, uygulamayı
> kaldırırsan veya telefonun bozulursa kaybolur. Arada bir Ayarlar > Yedek'ten yedek al.

## Ekran görüntüleri

Görüntülerdeki denemeler uydurma örneklerdir.

![Ana sayfa: son deneme, son üç denemenin ortalaması ve küçük grafik](ekran-goruntuleri/web-ana-sayfa.jpg)

![Grafik: toplam net ve son üç denemenin ortalaması](ekran-goruntuleri/web-grafik.jpg)

<p>
  <img src="ekran-goruntuleri/telefon-gecmis.png" alt="Telefonda Geçmiş: bir denemenin ders sonuçları" width="300">
  <img src="ekran-goruntuleri/telefon-grafik.png" alt="Telefonda Grafik: bölümlerin netleri" width="300">
</p>

## Özellikler

- **Hazır sınavlar:** TYT, AYT (Sayısal, Eşit Ağırlık, Sözel), YDT, LGS, KPSS, ALES, DGS, YDS, YÖKDİL.
  Her biri kendi soru sayıları ve yanlış kuralıyla gelir.
- **Kendi sınavın:** dersleri, bölümleri ve kaç yanlışın bir doğruyu götürdüğünü sen belirlersin.
- **Geçmiş:** ders ders doğru, yanlış, boş ve net; düzenleme ve geri alınabilen silme.
- **Grafik:** toplam, bölüm veya ders; net veya yüzde; son üç denemenin ortalaması.
- **Yedek:** bütün denemeler tek dosyaya iner; telefon ile tarayıcı arasında taşınabilir. Geri
  yükleme kayıtları birleştirir, hiçbirini silmez.
- Açık ve koyu tema; telefon ve geniş ekran düzeni.

## Teknolojiler

| | |
|---|---|
| [Flutter](https://flutter.dev) / Dart | Android ve web tek koddan |
| [sembast](https://pub.dev/packages/sembast) | Veritabanı: Android'de dosya, tarayıcıda IndexedDB |
| [fl_chart](https://pub.dev/packages/fl_chart) | Çizgi grafik |
| [file_picker](https://pub.dev/packages/file_picker), [share_plus](https://pub.dev/packages/share_plus) | Yedeği kaydetme, seçme ve paylaşma |
| GitHub Actions | Test, derleme ve GitHub Pages'e yayın (elle başlatılır) |

Yazı tipi [Plus Jakarta Sans](assets/fonts/OFL.txt) (SIL Open Font License).

## Çalıştırma

[Flutter](https://docs.flutter.dev/get-started/install) 3.50.1 ile geliştirildi.

```
git clone https://github.com/YSafa/NetTutucu.git
cd NetTutucu
flutter pub get
flutter run -d chrome --web-port 5123
```

Tarayıcı kayıtları adrese ve porta bağlıdır; hep aynı portu kullan. Android için telefonu veya
emülatörü bağlayıp `flutter run` yaz.

> Telefonunda Releases'tan kurulmuş Net Tutucu varsa önce yedek al: `flutter run` imzası farklı olduğu
> için onu kaldırır ve kayıtların silinir.

Yayın APK'sı kendi imza anahtarını ister: [YAYIN.md](YAYIN.md).

## Testler

224 otomatik test var: net hesabı, sınav şablonları, kayıt ve yedek biçimi, ekranlar.

```
flutter analyze
flutter test
```

Ürün kararları ve yol haritası: [PLAN.md](PLAN.md)

## In English

Net Tutucu is a Flutter app (Android and web) for students in Turkey preparing for multiple-choice
exams. It turns the number of correct and wrong answers in each practice test into a "net" score,
where wrong answers cancel out correct ones by each exam's own rule, and tracks progress in a table
and a line chart. It ships with 11 exam templates, supports custom exams, and backs up to a single
JSON file. There are no accounts and no server: records stay on the device. The interface is in
Turkish. Try it at <https://ysafa.github.io/NetTutucu/> or download the Android APK from
[Releases](https://github.com/YSafa/NetTutucu/releases). Run it with `flutter run -d chrome`; run the 224 tests with `flutter test`.
