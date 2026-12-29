# HANDOFF
_Son güncelleme: 2026-12-29_

## Şu anki hedef
`PLAN.md` 3. adım: deneme ekleme ve kalıcı kayıt.

## Son oturumda yapılanlar
- 2. adım bitti: 11 hazır sınav `lib/modeller/sinav_sablonu.dart`, net hesabı `lib/modeller/net_hesabi.dart` içinde.
- Şablon ve net testleri eklendi; `flutter analyze` temiz, 30 testin hepsi geçti. Ekranlara dokunulmadı.

## Sıradaki adım
- Önce sor: web'de de çalışan veritabanı paketi seçimi.
- Sınav seçici bu adımda eklenecek (tüm hazır şablonlar, son seçilen hatırlanır); seçilen sınavlara göre süzme 6. adımda.
- Deneme modelini yaz: sınav kimliği, ad, tarih, ders sonuçları ve şablonun kopyası. Şablonu kayda çevirme kodu henüz yok.
- Formda net için `netHesapla` kullan; `GecersizSonucHatasi.mesaj` kullanıcıya gösterilebilir.
- Tek dersli bölümde bölüm adı dersle aynı; ekranda iki kez yazma.

## Denenen ve işe yaramayanlar
- PowerShell'den `sdkmanager "system-images;android-36;..."` — `;` işaretini .bat ayırıcı sayıyor, görüntü hata vermeden kurulmuyor. `android.exe sdk install "system-images/android-36/google_apis/x86_64"` çalışıyor.
- Emülatör ilk denemede pencereliyken açılmadan kapandı, neden kesin değil. `-no-window` ile sorunsuz çalıştı.

## Açık sorular
- Ücretsiz GitHub hesabında Pages özel repoda çalışmaz; 8. adımdan önce repo herkese açık yapılmalı.

## Geçici kod
- Ayarlar'daki "İlk açılışı göster" düğmesi 6. adımda kaldırılacak.
