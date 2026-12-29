# Net Tutucu

## Ne yapıyor
Deneme sınavlarının doğru/yanlış sayılarından net hesaplar, geçmişi tablo ve çizgi grafikte gösterir.
Kararların, sınav şablonlarının ve iş listesinin tamamı `PLAN.md` dosyasında.

## Teknoloji
- Flutter / Dart; hedefler Android ve web. Paket adı: `com.nettutucu.app`
- `material_ui`: Material bileşenleri. `package:flutter/material.dart` kullanımdan kalktı, onu import etme.
- `fl_chart`: çizgi grafik.
- `sembast` / `sembast_web`: veritabanı (Android'de dosya, web'de IndexedDB). `path_provider`, `web`: yardımcı.
- `file_picker`: yedeği kaydetme/seçme; `share_plus`: Android'de paylaşma. İkisi yalnızca `dosya_islemleri.dart` içinde kullanılır.

## Çalıştırma
- Web: `flutter run -d chrome --web-port 5123` (tarayıcı kayıtları porta bağlı; port değişirse kayıtlar görünmez)
- Android: emülatör silindi (yer açmak için); gerekirse yeniden kurulur, bkz. `HANDOFF.md`.
- Kullanıcının telefonunda `flutter run` ÇALIŞTIRMA: hata ayıklama imzası uyuşmayınca kurulu uygulamayı kendiliğinden kaldırır, kayıtlar silinir. Yalnızca imzalı APK, `adb install -r` ile (`YAYIN.md` 5).
- Kontrol: `flutter analyze` ve `flutter test`
- Derleme: `flutter build web --base-href /NetTutucu/` (PowerShell'den; Git Bash yolu bozuyor), `flutter build apk --release` (imza anahtarı ister, bkz. `YAYIN.md`)
- Simge: `node tool/simge_uret.mjs` bütün simge dosyalarını yeniden yazar

## Klasör yapısı
- `lib/main.dart`: giriş noktası; `lib/uygulama.dart`: tema, dil ve ekran adresleri
- `lib/tema/`: renkler ve bileşen stilleri
- `lib/modeller/`: sınav şablonları, net, grafik ve özet hesapları, yedek biçimi ve birleştirme planı; ekranlardan bağımsız
- `lib/veri/`: veritabanı, `Depo` (denemeler, kullanıcının sınavları, ayarlar, yedek), dosya işlemleri ve kimlik üretimi
- `lib/ekranlar/`: her ekran ayrı dosyada; `ana_iskelet.dart` menüyü ve sekmeleri tutar
- `lib/bilesenler/`: birden çok ekranda kullanılan parçalar
- `test/`: otomatik testler
- `DENENECEKLER.md`: kullanıcının elle deneyeceği maddeler; `YAYIN.md`: elle yapacağı yayın adımları
- `tool/`: simge üreten betik; `ekran-goruntuleri/`: README görüntüleri (uydurma veriyle)
- `.github/workflows/web-yayinla.yml`: Pages yayını, yalnızca elle başlatılır
- `tasarim/`: Figma Make çıktısı; yalnızca görsel referans, derlemeye girmez

## Kurallar
- Kodu Claude yazar, kullanıcı test eder. Koda açıklayıcı Türkçe yorum ekle.
- `PLAN.md`'deki her adım ayrı oturum; istenen adımın dışına çıkma.
- Adım bitince commit'le ve GitHub'a gönder (`git push`).
- Sadece istenen yere dokun; ilgisiz kodu "iyileştirme".
- Büyük işlerde önce sorularla netleştir, plan çıkar, onay al, sonra kod yaz.
- Hata düzeltme ile refactor'u aynı adımda karıştırma.
- Renkleri ekranlara elle yazma; `Theme.of(context).colorScheme` kullan.

## Kalıcı kararlar
- Ürün kararları `PLAN.md` "Kararlar" bölümünde; tasarımla çelişirse `PLAN.md` geçerli.
- Geçişler Flutter'ın kendi Navigator'ı ile, adlı adreslerle — ek paket gerekmiyor, web'de sayfa yenilenince ekran korunuyor. Kimlik taşıyan adres (`/deneme-duzenle?kimlik=...`) `onGenerateRoute` içinde.
- Açık sekme adreste (`#/gecmis`), Navigator'da menünün adı hep `/`; sekme adresini `AnaIskelet` yazar — sekme değişince ekranların durumu kaybolmuyor.
- Adresler "#" biçiminde kalır — GitHub Pages'te sayfa yenilenince 404 çıkmasın.
- Bölümlerin kimliği yok; grafikte derslerinin kimlikleriyle tanınır — kayıt biçimi değişmedi.
- `Deneme.toplamNet` ve `netBul` geçersiz denemede null döner; ekranda `netYaz` "—" yazar.
- Grafiği fl_chart çizer; eksen yazıları, kaydırma ve dokunma bizim (`net_grafigi.dart`) — Y ekseni kayarken sabit kalıyor.
- Veritabanı sembast — kod üretimi ve GitHub Pages'te ek dosya/başlık gerektirmiyor, iç içe kaydı doğrudan saklıyor.
- Kayıt biçimi değişirse `veritabaniSurumu` artırılır ve `_yukselt` eski kayıtları çevirir; sürüm 1 testi değiştirilmez.
- Yedek yüklenirken kayıtlar önce tek satırlık `bekleyenYukleme` kaydına yazılır, yarım kalan yükleme açılışta biter — sembast Android'de işlemi satır satır ekliyor, tek başına bölünmez değil.
- `yedekBicimi` artarsa `yedekOku` eski biçimleri de okur; 1. biçim testi değiştirilmez.
- Veritabanı adı `net_tutucu` değiştirilmez — GitHub Pages'teki projeler tarayıcı deposunu paylaşıyor.
- 1024 px ve üstünde sol menü, altında alt menü — tasarımdaki sınır.
- İlk açılışın ayrı işareti yok: `Depo.ilkAcilis`, görünen sınav olmamasıdır; adresler ona göre kurulur (`uygulama.dart`).
- Sınavı bulunamayan denemenin sınavı, denemedeki kopyadan geri gelir (`Depo.ac`) — deneme görünmez olmasın.
- `applicationId` (`com.nettutucu.app`) değiştirilmez — telefon başka uygulama sayar, kayıtlar eskisinde kalır.
- Yayın derlemesi `android/key.properties` yoksa hatayla durur, hata ayıklama imzasına düşmez — o imzayla dağıtılan APK sonradan güncellenemez.
- Anahtar ve şifreyi yalnızca kullanıcı oluşturur; Claude istemez, okumaz.
- Font projeye gömülü (`assets/fonts/`, OFL lisansı) — internetsiz de çalışsın.

## Oturum kuralları
- Oturum başında HANDOFF.md'yi oku.
- "Bitirelim" denince HANDOFF.md'yi güncelle.
- Yeni istek öncekinden bağımsızsa /clear öner.
