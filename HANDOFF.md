# HANDOFF
_Son güncelleme: 2026-12-29_

## Şu anki hedef
`PLAN.md` 8. adım: Web'i GitHub Pages'e koyma, Android APK.

## Son oturumda yapılanlar
- 7. adım bitti: yedek indir / kaydet / paylaş, özetli ve onaylı geri yükleme. Geri yükleme ilk açılış ekranında da var.
- Yeni dosyalar: `modeller/yedek.dart` (biçim, denetim), `modeller/yukleme_plani.dart` (karşılaştırma), `veri/dosya_islemleri.dart`, `bilesenler/geri_yukleme.dart`.
- Veritabanı sürümü 2'de kaldı: eklenenler (`ayarlar/sonYedek`, geçici `bekleyenYukleme`) eski kayıtları değiştirmiyor.
- `flutter analyze` temiz, 222 test geçti. Web'de alınan yedek emülatörde, emülatörde alınan web'de yüklendi. Yayın APK'sı emülatörde denendi.
- Denenmedi: gerçek telefon, WhatsApp, Drive'a gerçekten gönderme.

## Sıradaki adım
- Önce kullanıcının `DENENECEKLER.md` sonuçlarına bak.
- 8. adım: repo herkese açık yapılmalı (aşağıda); `--base-href /NetTutucu/` ile derlenmeli.
- Yayın APK'sı hâlâ hata ayıklama anahtarıyla imzalı (`android/app/build.gradle.kts`). Kalıcı imza anahtarı APK dağıtılmadan önce seçilmeli; sonradan değişirse güncelleme eski uygulamanın üstüne kurulmaz.

## Denenen ve işe yaramayanlar
- PowerShell'den `sdkmanager "system-images;android-36;..."` — `;` işaretini .bat ayırıcı sayıyor, görüntü hata vermeden kurulmuyor. `android.exe sdk install "system-images/android-36/google_apis/x86_64"` çalışıyor.
- Emülatör ilk denemede pencereliyken açılmadan kapandı, neden kesin değil. `-no-window` ile sorunsuz çalıştı.
- Git Bash'te `flutter build web --base-href /NetTutucu/` — bash `/` ile başlayan değeri Windows yoluna çeviriyor. PowerShell'den çalıştır.
- Tarayıcı testinde kutuya tıklayıp hemen yazmak — kutu odağı bir an sonra alıyor, yazı kayboluyor. Arada 1 sn bekle.
- Tarayıcı paneli gizliyken canlandırmalar ağır ilerliyor, tıklamalar kaçıyor. Her tıklamadan sonra ekran görüntüsü almak kareleri ilerletiyor. Pencere küçülürse `resize_window` ile boyut ver.
- Tarayıcı testinde dosya seçtirmek — tıklama işletim sisteminin penceresini açıyor. Sayfada `type=file` kutusunun `click`'i susturulup dosya `file_upload` ile verilirse çalışıyor.
- Düğmeli `SnackBar` varsayılan olarak kendiliğinden kapanmıyor; `persist: false` gerekiyor.
- Emülatörde örnek kayıt denerken `-read-only` ile aç; kayıtlar kapanınca silinir, gerçek veriye karışmaz.
- Git Bash'ten `adb shell cat /sdcard/...` — bash yolu Windows yoluna çeviriyor. PowerShell kullan.
- Bu bilgisayarda Python yok; toplu düzenleme için `node` kullan.
- Emülatörde hata ayıklama derlemesi ilk açılışta 1 dakikaya yakın beyaz ekranda bekliyor; donma değil.
- Emülatörde `input keyevent 4` klavye kapalıyken geri tuşudur; formdan çıkış sorusunu açar.

## Açık sorular
- Ücretsiz GitHub hesabında Pages özel repoda çalışmaz; 8. adımdan önce repo herkese açık yapılmalı.
- İki web sekmesi aynı anda açıksa birinde eklenen deneme ötekinde yenileyince görünür; kayıt kaybolmaz.
- Web'de indirmenin tamamlandığını tarayıcı bildirmiyor; indirme iptal edilse de "Son yedek" tarihi değişir.
