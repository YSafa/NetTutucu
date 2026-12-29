# HANDOFF
_Son güncelleme: 2026-12-29_

## Şu anki hedef
`PLAN.md` 8. adım: Web'i GitHub Pages'e koyma, Android APK.

## Son oturumda yapılanlar
- 8. adımın hazırlığı bitti: özgün simge, `key.properties`'ten okuyan imza ayarı, Pages için Actions dosyası, `README.md`, `YAYIN.md`. `lib/` değişmedi.
- Yayınlanmadı: repo hâlâ özel, Pages kapalı, imza anahtarı yok, Actions hiç çalıştırılmadı.
- Git geçmişi tarandı: anahtar, şifre, gerçek deneme kaydı yok.
- Kullanıcının isteğiyle okul e-postası bütün commit'lerden silindi (geçmiş yeniden yazıldı, zorla gönderildi); bu projede git adresi artık GitHub'ın gizli adresi.
- Eski commit'ler GitHub'da numarasıyla göründüğü için temiz geçmiş yeni açılan `NetTutucu` reposuna gönderildi. Eskisi `NetTutucu-eski`: özel, HERKESE AÇILMAZ, silmek kullanıcının işi.
- Eski geçmişin yedeği proje dışında: `C:\Projects\NetTutucu-eski-gecmis.bundle`. İçinde eski adres var, paylaşılmaz; kullanıcı isteyince siler.
- `flutter analyze` temiz, 222 test geçti. Web derlemesi `/NetTutucu/` altından denendi: açılış, geri yükleme, sekmede yenileme.
- Emülatörde: simge ve ad, geri yükleme, sürüm 1'in üstüne sürüm 2 kurulunca kayıtların kalması. İmza yolu geçici olarak hata ayıklama anahtarıyla denendi; o APK'lar silindi.
- Denenmedi: gerçek telefon, gerçek anahtar, Actions'ın kendisi, WhatsApp, Drive'a gerçekten gönderme.

## Sıradaki adım
- Kullanıcı `YAYIN.md`'yi sırayla yapacak; takıldığı adıma yardım et. Bitince `PLAN.md` 8. adımı işaretle.
- `DENENECEKLER.md` sonuçlarına bak.

## Denenen ve işe yaramayanlar
- PowerShell'den `sdkmanager "system-images;android-36;..."` — `;` işaretini .bat ayırıcı sayıyor, görüntü hata vermeden kurulmuyor. `android.exe sdk install "system-images/android-36/google_apis/x86_64"` çalışıyor.
- Emülatör ilk denemede pencereliyken açılmadan kapandı, neden kesin değil. `-no-window` ile sorunsuz çalıştı.
- Emülatörde dosya seçici ilk açılışta birkaç saniye siyah ekran gösteriyor; çökme değil, bekle. Düğmeleri `uiautomator dump` ile adından bulmak, koordinat tahmin etmekten güvenilir.
- `uiautomator` çıktısındaki metinler uygulamanın erişilebilirlik etiketleri; kayıtları ekran görüntüsü okumadan karşılaştırmaya yarıyor.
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
- Uygulama içindeki küçük marka simgesi (`bilesenler/marka.dart`) hâlâ hazır Material simgesi; yeni simgeyle aynı değil. İstenirse değişir.
- Repoda lisans dosyası yok.
- İki web sekmesi aynı anda açıksa birinde eklenen deneme ötekinde yenileyince görünür; kayıt kaybolmaz.
- Web'de indirmenin tamamlandığını tarayıcı bildirmiyor; indirme iptal edilse de "Son yedek" tarihi değişir.
