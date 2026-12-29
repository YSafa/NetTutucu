# Net Tutucu — Plan

Deneme sınavlarının doğru/yanlış sayılarından net hesaplayan, geçmişi tablo ve çizgi grafikte
gösteren uygulama. Flutter ile yazılır; Android ve web'de çalışır.

## Kararlar
- Hesap ve sunucu yok. Veri cihazda/tarayıcıda kalır; veritabanı paketi web'de de çalışmalı.
- Sınavlar ekranlara gömülmez; her sınav bir şablon: ad, bölümler, dersler, soru sayıları, yanlış kuralı.
- Her sınavın ve dersin addan bağımsız, değişmeyen bir kimliği var (ör. `tyt`, `tyt_turkce`); kayıtlar ve grafik buna bağlanır.
- Tek dersli bölümün adı dersle aynıdır; ekranda aynı ad iki kez yazılmaz.
- Net eksi olabilir; hesap yuvarlanmaz, yalnızca ekranda gösterirken yuvarlanır.
- Kaydedilen deneme o anki şablonun kopyasını saklar; şablon değişince eski netler bozulmaz.
- Farklı sınavlar aynı grafikte gösterilmez.
- Grafik: X deneme adı, Y net veya yüzde, tarihe göre sıralı. Toplam, bölüm veya ders gösterilir; son 3 denemenin ortalaması yalnızca toplamda.
- Net, yüzde ve yanlış kuralı denemenin kendi şablon kopyasından gelir. Kopyada dersi (bölümde derslerinden biri) olmayan deneme o çizgide 0 değil, boş kalır.
- Grafikte seçili denemeye yeniden dokununca bilgileri kapanır (Geçmiş'teki satırlar gibi).
- Y ekseni: toplam nette en az 20 netlik aralık; bölüm ve derste 0'dan en büyük soru sayısına; yüzdede 0-100. Eksi değer varsa aşağı uzar.
- Geçersiz kayıtlı denemede net yerine "—" yazılır; ortalamaya, farka ve grafiğe katılmaz. Hiç okunamayan kayıt atlanır ama silinmez, sayısı Geçmiş'te yazar.
- Ana sayfada 3'ten az geçerli deneme varsa ortalama yerine "—" yazar.
- Deneme kimliği rastgele UUID; telefon ve web yedekleri birleşince çakışmaz.
- Deneme tarihi saatsiz gün olarak saklanır (2026-12-29); aynı günküler eklenme zamanına göre sıralanır.
- Geçmiş yalnızca üst çubukta seçili sınavın denemelerini gösterir. Form açıkken sınav değişmez.
- Deneme detayı Geçmiş'te satırın altında açılır; aynı anda tek deneme açık kalır.
- Düzenlemede kimlik, sınav, eklenme zamanı ve şablon kopyası değişmez. "Bütün dersler boş" kuralı yalnızca yeni denemede geçerli.
- Silme hemen kaydedilir; 6 saniye "Geri al" çıkar, yalnızca son silinen geri alınabilir.
- İleri tarihli deneme girilemez. Deneme adı zorunlu, yayın isteğe bağlı.
- Sınav seçicide yalnızca seçilen sınavlar görünür; en az biri seçili kalır. Hiç seçim yoksa ilk açılış ekranı gelir, ama kayıtlı deneme varsa onların sınavları seçili sayılır.
- Seçili sınav gizlenirse görünenlerin ilki seçilir. Gizlenen sınavın denemeleri silinmez.
- Kendi sınavında ad başka sınavla, ders adı aynı sınavdaki başka dersle aynı olamaz; büyük/küçük harf ve boşluk fark etmez. Soru sayısı 1-999.
- Bölümü boş bırakılan ders kendi adıyla ayrı bölümdür; aynı bölüm adını taşıyan dersler ilkinin yerinde toplanır.
- Denemesi olan sınav silinemez, yalnızca gizlenir. Görünen tek sınav da silinemez.
- Yedek: tek JSON dosyası; denemeler ve kendi sınavları girer, tema ve sınav seçimi girmez. Dosyanın kendi biçim sürümü var (`yedekBicimi`).
- Geri yükleme birleştirir, hiçbir kaydı silmez. Aynı kayıt atlanır, farklıysa sorulur (varsayılan: bu cihazdaki kalır). Özet onaylanmadan hiçbir şey yazılmaz.
- Yedekteki aynı adlı başka sınavın adına " (yedek)" eklenir; bu ek fark sayılmaz.
- Yedekten yeni gelen denemelerin sınavları ve yeni gelen kendi sınavları seçicide görünür olur; seçili sınav değişmez.
- Yedekteki kayıt formların kurallarına uymuyorsa (sayılar, 2000-bugün arası tarih, 0/3/4 kuralı) yüklenmez, nedeni yazılır.

## Şablonlar
Yanlış kuralı: 4 = 4 yanlış 1 doğruyu götürür, 3 = 3 yanlış 1 doğruyu götürür, 0 = götürmez.

| Sınav | Kural | Bölümler ve dersler (soru sayısı) |
|---|---|---|
| TYT | 4 | Türkçe 40 · **Sosyal:** Tarih 5, Coğrafya 5, Felsefe 5, Din/Ek Felsefe 5 · Matematik 40 · **Fen:** Fizik 7, Kimya 7, Biyoloji 6 |
| AYT Sayısal | 4 | Matematik 40 · **Fen:** Fizik 14, Kimya 13, Biyoloji 13 |
| AYT Eşit Ağırlık | 4 | Matematik 40 · **Edebiyat-Sosyal 1:** Edebiyat 24, Tarih-1 10, Coğrafya-1 6 |
| AYT Sözel | 4 | **Edebiyat-Sosyal 1:** Edebiyat 24, Tarih-1 10, Coğrafya-1 6 · **Sosyal 2:** Tarih-2 11, Coğrafya-2 11, Felsefe Grubu 12, Din/Ek Felsefe 6 |
| YDT | 4 | Yabancı Dil 80 |
| LGS | 3 | **Sözel:** Türkçe 20, İnkılap 10, Din 10, Yabancı Dil 10 · **Sayısal:** Matematik 20, Fen 20 |
| KPSS | 4 | **Genel Yetenek:** Türkçe 30, Matematik 30 · **Genel Kültür:** Tarih 27, Coğrafya 18, Vatandaşlık 9, Güncel 6 |
| ALES | 4 | Sayısal 50 · Sözel 50 |
| DGS | 4 | Sayısal 50 · Sözel 50 |
| YDS | 0 | Yabancı Dil 80 |
| YÖKDİL | 0 | Yabancı Dil 80 |

## İş listesi
Her adım ayrı oturumda yapılır.

- [x] 1. İskelet: tema, boş ekranlar, geçişler
- [x] 2. Şablonlar, net hesabı ve otomatik testleri
- [x] 3. Deneme ekleme ve kalıcı kayıt
  - Üst çubuğa sınav seçici: tüm hazır şablonları gösterir, son seçilen sınavı hatırlar
- [x] 4. Geçmiş: detay, düzenle, sil
- [x] 5. Grafik ve ana sayfa
- [x] 6. İlk açılış, kendi sınavını ekle, ayarlar
  - Sınav seçici yalnızca kullanıcının seçtiği sınavları gösterir
- [x] 7. Yedek indir / geri yükle (telefon ve web arasında da çalışmalı)
  - Yedek yüklenirken her kayıt denetlensin; geçersiz olanlar yüklenmesin, kaç tanesinin neden atlandığı söylensin.
- [ ] 8. Web'i GitHub Pages'e koyma, Android APK
  - Hazırlık bitti (simge, imza ayarı, Actions dosyası, README). Kalan: kullanıcının `YAYIN.md` adımları.

## Tasarım referansı
`tasarim/code.zip` Figma Make çıktısıdır (React). Yalnızca görsel referanstır; ekranlar Dart ile
yeniden yazılır. Tasarımla bu plan çelişirse **bu plan geçerlidir**. Bilinen farklar:

- Tasarım hazır sınavların hepsinde yanlış kuralını 4 sayıyor; LGS 3, YDS ve YÖKDİL 0 olmalı.
- Tasarımda ana sayfa grafiğinin X ekseninde tarih var; deneme adı olmalı.
- Tasarım eski denemeleri güncel şablonla hesaplıyor; denemenin kendi şablon kopyası kullanılmalı.
- KPSS'de tasarımdaki "Genel Bilgiler" dersinin adı "Güncel" olmalı.
- Tasarımda yayın zorunlu; isteğe bağlı olmalı.
- Tasarımın dokuz çizgi renginin bazıları renk körlüğünde ayrılmıyor; yerine denetlenmiş sekiz renk var, dokuzuncu ders kesikli çizgi.
- Tasarımda ana sayfada "Son denemeler" listesi var; istenmedi.
- Yanlış kuralı 0 olan sınavlarda tasarım "net" yerine "doğru sayısı" yazıyor.
