# HANDOFF
_Son güncelleme: 2026-12-29_

## Şu anki hedef
`PLAN.md` 4. adım: Geçmiş ekranında detay, düzenle, sil.

## Son oturumda yapılanlar
- 3. adım bitti: sınav seçici, deneme ekleme formu, sembast ile kalıcı kayıt, Geçmiş'te basit liste.
- `flutter analyze` temiz, 52 test geçti. Web (`/NetTutucu/` alt klasöründen) ve Android emülatöründe kayıt, kapatıp açınca duruyor.
- Temaya yazı kutusu, yazı düğmesi ve takvim renkleri eklendi; varsayılan sarı yazı açık temada okunmuyordu.

## Sıradaki adım
- `lib/veri/depo.dart` içinde güncelleme ve silme yok; `denemeEkle` yanına eklenecek.
- Düzenleme formu `deneme_ekle_ekrani.dart`'ı kullanabilir; ama `hazirSablonlar` yerine denemenin kendi `sablon` kopyasıyla açılmalı. `kimlik` ve `eklenmeZamani` korunmalı.
- Detayda ders ve bölüm netleri için `netHesapla`, gösterim için `bicim.dart` (`netYaz`, `netBirimi`, `tarihYaz`).
- Silmeden önce onay sor. Widget testleri `test/yardimci.dart` ile açılır.

## Denenen ve işe yaramayanlar
- PowerShell'den `sdkmanager "system-images;android-36;..."` — `;` işaretini .bat ayırıcı sayıyor, görüntü hata vermeden kurulmuyor. `android.exe sdk install "system-images/android-36/google_apis/x86_64"` çalışıyor.
- Emülatör ilk denemede pencereliyken açılmadan kapandı, neden kesin değil. `-no-window` ile sorunsuz çalıştı.
- Git Bash'te `flutter build web --base-href /NetTutucu/` — bash `/` ile başlayan değeri Windows yoluna çeviriyor. PowerShell'den çalıştır.
- Tarayıcı testinde kutuya tıklayıp hemen yazmak — kutu odağı bir an sonra alıyor, yazı kayboluyor. Arada 1 sn bekle.

## Açık sorular
- Ücretsiz GitHub hesabında Pages özel repoda çalışmaz; 8. adımdan önce repo herkese açık yapılmalı.
- İki web sekmesi aynı anda açıksa birinde eklenen deneme ötekinde yenileyince görünür; kayıt kaybolmaz.

## Geçici kod
- Ayarlar'daki "İlk açılışı göster" düğmesi 6. adımda kaldırılacak.
