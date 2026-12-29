# HANDOFF
_Son güncelleme: 2026-12-29_

## Şu anki hedef
`PLAN.md` 2. adım: sınav şablonları, net hesabı ve otomatik testleri.

## Son oturumda yapılanlar
- 1. adım bitti: tema (açık/koyu), 7 boş ekran, alt/sol menü, geçiş testleri.
- Android emülatöründe (`net_tutucu_test`, Android 16) ve Chrome'da açılıp geçişler denendi.
- GitHub reposu açıldı: `YSafa/NetTutucu` (özel).

## Sıradaki adım
- `PLAN.md`'deki şablon tablosunu Dart modeline çevir; net hesabını ve testlerini yaz. Ekranlara dokunma.
- Sınav seçici bu adımda değil: 3. adımda eklenecek (tüm hazır şablonlar, son seçilen hatırlanır); seçilen sınavlara göre süzme 6. adımda.

## Denenen ve işe yaramayanlar
- PowerShell'den `sdkmanager "system-images;android-36;..."` — `;` işaretini .bat ayırıcı sayıyor, görüntü hata vermeden kurulmuyor. `android.exe sdk install "system-images/android-36/google_apis/x86_64"` çalışıyor.
- Emülatör ilk denemede pencereliyken açılmadan kapandı, neden kesin değil. `-no-window` ile sorunsuz çalıştı.

## Açık sorular
- Ücretsiz GitHub hesabında Pages özel repoda çalışmaz; 8. adımdan önce repo herkese açık yapılmalı.

## Geçici kod
- Ayarlar'daki "İlk açılışı göster" düğmesi 6. adımda kaldırılacak.
