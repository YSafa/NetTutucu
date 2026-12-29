# HANDOFF
_Son güncelleme: 2026-12-29_

## Şu anki hedef
`PLAN.md` 6. adım: İlk açılış, kendi sınavını ekle, ayarlar.

## Son oturumda yapılanlar
- 5. adım bitti: Grafik ekranı, ana sayfa özeti, sekme adresleri, geçersiz kayıtlara dayanıklılık.
- Hesaplar `lib/modeller/grafik_verisi.dart`, çizim `lib/bilesenler/net_grafigi.dart` (iki ekran da kullanıyor).
- `flutter analyze` temiz, 132 test geçti. Web `/NetTutucu/` alt klasöründen, olmayan yola 404 veren sunucuda; Android emülatörde denendi. Kayıt biçimi değişmedi (sürüm 1).

## Sıradaki adım
- Sınav seçici `hazirSablonlar`'ı gösteriyor; kullanıcının seçtikleri ve eklediği sınavlar gelecek. `Depo.ac` seçili sınavı da yalnızca hazırlarda arıyor.
- Kendi sınavında ders kimlikleri rastgele ve kalıcı olmalı; grafik ve kayıtlar buna bağlı.
- Yenilenen "Deneme ekle", "İlk açılış" ve "Kendi sınavını ekle" formundan çıkınca Ana sayfa açılıyor (`_ilkRotalar`); son ikisi için Ayarlar'a dönmek istenebilir.

## Denenen ve işe yaramayanlar
- PowerShell'den `sdkmanager "system-images;android-36;..."` — `;` işaretini .bat ayırıcı sayıyor, görüntü hata vermeden kurulmuyor. `android.exe sdk install "system-images/android-36/google_apis/x86_64"` çalışıyor.
- Emülatör ilk denemede pencereliyken açılmadan kapandı, neden kesin değil. `-no-window` ile sorunsuz çalıştı.
- Git Bash'te `flutter build web --base-href /NetTutucu/` — bash `/` ile başlayan değeri Windows yoluna çeviriyor. PowerShell'den çalıştır.
- Tarayıcı testinde kutuya tıklayıp hemen yazmak — kutu odağı bir an sonra alıyor, yazı kayboluyor. Arada 1 sn bekle.
- Tarayıcı paneli gizliyken canlandırmalar ağır ilerliyor, tıklamalar kaçıyor. Her tıklamadan sonra ekran görüntüsü almak kareleri ilerletiyor.
- Düğmeli `SnackBar` varsayılan olarak kendiliğinden kapanmıyor; `persist: false` gerekiyor.
- Emülatörde örnek kayıt denerken `-read-only` ile aç; kayıtlar kapanınca silinir, gerçek veriye karışmaz.
- Git Bash'ten `adb shell cat /sdcard/...` — bash yolu Windows yoluna çeviriyor. PowerShell kullan.

## Açık sorular
- Ücretsiz GitHub hesabında Pages özel repoda çalışmaz; 8. adımdan önce repo herkese açık yapılmalı.
- İki web sekmesi aynı anda açıksa birinde eklenen deneme ötekinde yenileyince görünür; kayıt kaybolmaz.

## Geçici kod
- Ayarlar'daki "İlk açılışı göster" düğmesi 6. adımda kaldırılacak.
