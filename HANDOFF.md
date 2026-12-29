# HANDOFF
_Son güncelleme: 2026-12-29_

## Şu anki hedef
`PLAN.md`'deki 8 adım bitti, uygulama yayında. Yeni hedefi kullanıcı belirleyecek.

## Son oturumda yapılanlar
- Site yayında: <https://ysafa.github.io/NetTutucu/>. Actions'ta testler geçti; yayındaki sitede yedek yükleme, grafik ve sayfa yenileme denendi.
- APK GitHub Releases'ta (`v0.1.0`, sürüm 0.1.0+2). README'deki bağlantı `net-tutucu.apk` adına bakar, dosya adı değişmez.
- Kullanıcı kendi imza anahtarını oluşturdu ve yedekledi. Gerçek telefonda kurulum, üstüne güncelleme, klavye, tema, yedek kaydetme ve paylaşma sorunsuz.
- Grafikte seçili denemeye yeniden dokununca bilgiler kapanıyor. `flutter analyze` temiz, 224 test geçti.
- Kullanıcının isteğiyle eski e-postası git geçmişinden silindi, temiz geçmişle yeni repo açıldı. Projede git adresi GitHub'ın gizli adresi.
- Eski repo ve yerel yedeği silindi. Yer açmak için emülatör, sistem görüntüsü ve derleme dosyaları da silindi; ilk derleme uzun sürer.
- Denenmedi: iPhone (Safari), web ile gerçek telefon arasında yedek taşıma.

## Sıradaki adım
- `DENENECEKLER.md`'de kalan maddeler.
- Yeni sürüm çıkarma sırası: `YAYIN.md` 8.

## Denenen ve işe yaramayanlar
- Emülatör yeniden gerekirse: `emulator` paketi, `android-36 google_apis x86_64` görüntüsü ve `net_tutucu_test` adlı AVD (yaklaşık 11 GB).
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
- Lisans bilerek yok: kullanıcı kopyalanıp satılmasını istemediği için şimdilik MIT eklemedi.
- İki web sekmesi aynı anda açıksa birinde eklenen deneme ötekinde yenileyince görünür; kayıt kaybolmaz.
- Web'de indirmenin tamamlandığını tarayıcı bildirmiyor; indirme iptal edilse de "Son yedek" tarihi değişir.
