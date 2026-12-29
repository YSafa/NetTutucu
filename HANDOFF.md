# HANDOFF
_Son güncelleme: 2026-12-29_

## Şu anki hedef
`PLAN.md` 5. adım: Grafik ve ana sayfa.

## Son oturumda yapılanlar
- 4. adım bitti: Geçmiş'te tablo/satır listesi, yerinde açılan detay, düzenleme, geri alınabilen silme.
- Düzenleme 3. adımdaki formu kullanıyor: `DenemeEkleEkrani(duzenlenen: ...)`. Olmayan deneme için `deneme_bulunamadi_ekrani.dart`.
- `Depo`: `denemeKaydet` (yeni, düzenlenen ve geri alınan için ortak), `denemeSil`, `denemeBul`.
- `flutter analyze` temiz, 72 test geçti; web'de ve Android emülatöründe denendi. Kayıt biçimi değişmedi (sürüm 1).

## Sıradaki adım
- Veri: `Depo.seciliSinavinDenemeleri` zaten tarihe göre eskiden yeniye sıralı.
- Grafik X ekseni deneme adı, Y net; YDS/YÖKDİL'de "doğru sayısı" (`netBirimi`). Farklı sınavlar aynı grafikte olmaz.
- Ders ve bölüm netleri denemenin kendi `sablon` kopyasından hesaplanmalı; dersler ada değil kimliğe göre eşleşmeli. Bölümlerin kimliği yok, yalnızca adı var.
- Önce sor: grafik paketi mi, kendi çizimimiz mi (CustomPaint)?

## Denenen ve işe yaramayanlar
- PowerShell'den `sdkmanager "system-images;android-36;..."` — `;` işaretini .bat ayırıcı sayıyor, görüntü hata vermeden kurulmuyor. `android.exe sdk install "system-images/android-36/google_apis/x86_64"` çalışıyor.
- Emülatör ilk denemede pencereliyken açılmadan kapandı, neden kesin değil. `-no-window` ile sorunsuz çalıştı.
- Git Bash'te `flutter build web --base-href /NetTutucu/` — bash `/` ile başlayan değeri Windows yoluna çeviriyor. PowerShell'den çalıştır.
- Tarayıcı testinde kutuya tıklayıp hemen yazmak — kutu odağı bir an sonra alıyor, yazı kayboluyor. Arada 1 sn bekle.
- Tarayıcı paneli gizliyken canlandırmalar ağır ilerliyor, tıklamalar kaçıyor. Her tıklamadan sonra ekran görüntüsü almak kareleri ilerletiyor.
- Düğmeli `SnackBar` varsayılan olarak kendiliğinden kapanmıyor; `persist: false` gerekiyor.

## Açık sorular
- 7. adımda yedek okunurken sayılar denetlenmeli: soru sayısını aşan bir kayıt Geçmiş'in çizimini bozuyor. Form böyle bir kayda izin vermiyor.
- Ücretsiz GitHub hesabında Pages özel repoda çalışmaz; 8. adımdan önce repo herkese açık yapılmalı.
- İki web sekmesi aynı anda açıksa birinde eklenen deneme ötekinde yenileyince görünür; kayıt kaybolmaz.

## Geçici kod
- Ayarlar'daki "İlk açılışı göster" düğmesi 6. adımda kaldırılacak.
