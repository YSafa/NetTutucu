# HANDOFF
_Son güncelleme: 2026-12-29_

## Şu anki hedef
`PLAN.md` 7. adım: Yedek indir / geri yükle.

## Son oturumda yapılanlar
- 6. adım bitti: ilk açılış, kendi sınavını ekle/düzenle/sil, Ayarlar (sınav seçimi, tema).
- Veritabanı sürüm 2: `sinavlar` deposu, `ayarlar` içinde `gorunenSinavlar` ve `tema`. Deneme kaydının biçimi değişmedi; sürüm 1 kayıtları web'de ve emülatörde eski sürümün üstüne yenisi açılarak denendi.
- Ortak parçalar `lib/bilesenler/` altına taşındı: `BaslikliKart`, `Secim`, `islemler.dart` (`islemiDene`, `formdanCikisiSor`).
- `flutter analyze` temiz, 170 test geçti. Web `/NetTutucu/` alt klasöründen, Android emülatörde denendi.

## Sıradaki adım
- Önce kullanıcının `DENENECEKLER.md` sonuçlarına bak.
- Yedeğe girecekler: `denemeler`, `sinavlar` (`eklenmeZamani` ile), `gorunenSinavlar`, `seciliSinav`, `tema`.
- Yüklenen kendi sınavı da denetlensin: ad çakışması, en az bir ders, soru sayısı en az 1. Bu kurallar şimdilik yalnızca formda; `Depo` denetlemiyor.
- Ayarlar'ın açıklama satırına yedek sözü o zaman eklenecek.

## Denenen ve işe yaramayanlar
- PowerShell'den `sdkmanager "system-images;android-36;..."` — `;` işaretini .bat ayırıcı sayıyor, görüntü hata vermeden kurulmuyor. `android.exe sdk install "system-images/android-36/google_apis/x86_64"` çalışıyor.
- Emülatör ilk denemede pencereliyken açılmadan kapandı, neden kesin değil. `-no-window` ile sorunsuz çalıştı.
- Git Bash'te `flutter build web --base-href /NetTutucu/` — bash `/` ile başlayan değeri Windows yoluna çeviriyor. PowerShell'den çalıştır.
- Tarayıcı testinde kutuya tıklayıp hemen yazmak — kutu odağı bir an sonra alıyor, yazı kayboluyor. Arada 1 sn bekle.
- Tarayıcı paneli gizliyken canlandırmalar ağır ilerliyor, tıklamalar kaçıyor. Her tıklamadan sonra ekran görüntüsü almak kareleri ilerletiyor.
- Düğmeli `SnackBar` varsayılan olarak kendiliğinden kapanmıyor; `persist: false` gerekiyor.
- Emülatörde örnek kayıt denerken `-read-only` ile aç; kayıtlar kapanınca silinir, gerçek veriye karışmaz.
- Git Bash'ten `adb shell cat /sdcard/...` — bash yolu Windows yoluna çeviriyor. PowerShell kullan.
- Bu bilgisayarda Python yok; toplu düzenleme için `node` kullan.
- Emülatörde hata ayıklama derlemesi ilk açılışta 1 dakikaya yakın beyaz ekranda bekliyor; donma değil.
- Emülatörde `input keyevent 4` klavye kapalıyken geri tuşudur; formdan çıkış sorusunu açar.

## Açık sorular
- Ücretsiz GitHub hesabında Pages özel repoda çalışmaz; 8. adımdan önce repo herkese açık yapılmalı.
- İki web sekmesi aynı anda açıksa birinde eklenen deneme ötekinde yenileyince görünür; kayıt kaybolmaz.
