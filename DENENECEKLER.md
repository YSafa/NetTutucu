# Denenecekler

5., 6. ve 7. adımda elle bakman gerekenler. Çalıştırma: `flutter run -d chrome --web-port 5123`
(kayıtların bu portta). Sorun gördüğün maddenin yanına ne olduğunu yaz.

## Önce: eski kayıtların
- [ ] Uygulamayı aç. İlk açılış ekranı **çıkmamalı**, denemelerin ve netleri aynı olmalı.
- [ ] Sınav seçicide yalnızca denemesi olan sınavların görünmeli. Ötekileri Ayarlar'dan aç.
- [ ] Not: Kayıtlar yeni sürüme geçer; bu kodun eski hali aynı kayıtları artık açmaz.

## 5. adım: Ana sayfa ve Grafik
- [ ] Ana sayfa: son deneme, öncekinden fark ve son 3 ortalaması doğru mu? (3'ten az denemede "—")
- [ ] Grafik: Toplam / Bölüm / Ders ve Net / Yüzde arasında geç; sayılar Geçmiş'tekiyle aynı mı?
- [ ] Bir noktaya dokun: ad, tarih ve değer altta çıkıyor mu?
- [ ] 10'dan çok denemede telefonda grafiği yana kaydır: Y ekseni yerinde kalıyor mu, rahat mı? (Emülatörde 14 denemeyle sorunsuz; gerçek telefonda denenmedi.)
- [ ] Dokuz dersi birden aç (TYT): çizgi renkleri ayırt ediliyor mu? Açık ve koyu temada bak.
- [ ] Tarayıcıda Grafik açıkken sayfayı yenile: yine Grafik açılmalı.

## 6. adım: İlk açılış
Kendi kayıtlarını silmeden denemek için gizli sekme veya başka port kullan (ör. `--web-port 5199`).
- [ ] Sınav seçmeden "Devam et" soluk mu?
- [ ] İki sınav seçip devam et: seçicide yalnızca onlar var mı? Yenileyince ekran bir daha çıkmıyor mu?
- [ ] Buradan "Kendi sınavını ekle": dönünce sınav işaretli mi, önceki işaretlerin duruyor mu?

## 6. adım: Kendi sınavın
- [ ] Gerçek bir sınavını gir: bölümlü ve bölümsüz dersler, sıralama okları, ders silme rahat mı?
- [x] Telefonda klavyenin "İleri" tuşu kutuları sırayla geziyor mu, klavye bir şeyi örtüyor mu?
- [ ] Var olan bir adı yaz ("tyt" gibi), soru sayısına 0 yaz: uyarılar anlaşılır mı?
- [ ] Bu sınava deneme ekle, sonra sınavı düzenle (ad, kural, soru sayısı, ders sil): eski denemenin
      neti Geçmiş'te aynı kalmalı; yeni deneme formu yeni dersleri göstermeli.
- [ ] Denemesi olan sınavı silmeyi dene: izin vermemeli. Denemesi olmayanı sil: onay sormalı.

## 6. adım: Ayarlar
- [ ] Bir sınavın işaretini kaldır, geri koy: denemeleri yerinde mi?
- [x] Temayı Koyu yap, uygulamayı kapatıp aç: koyu mu? "Cihaz"da telefonun ayarını izliyor mu?

## 7. adım: Yedek indir
- [ ] Önce bunu yap: Ayarlar > Yedek > "Yedek indir". Dosya `net-tutucu-2026-12-29.json` gibi bir adla iniyor mu?
- [ ] "Son yedek" tarihi bugünü gösteriyor mu? Sayfayı yenileyince kalıyor mu?
- [x] Telefonda "Yedeği kaydet": yer soruyor mu, dosya orada mı?
- [x] Telefonda "Yedeği paylaş": Drive'a ve WhatsApp'ta kendine gönder. Dosya adı doğru mu?
- [x] Paylaşma penceresini bir şey seçmeden kapat: "Son yedek" değişmemeli.

## 7. adım: Geri yükle
Kendi kayıtlarına karışmasın diye önce gizli sekmede veya `--web-port 5199` ile dene.
- [ ] Boş uygulamada, ilk açılış ekranındaki "Yedekten geri yükle" ile kendi yedeğini yükle: denemeler, netler ve sınavların aynı mı?
- [ ] Aynı yedeği bir daha yükle: "Yüklenecek yeni bir şey yok" demeli, kopya oluşmamalı.
- [ ] Bir denemeyi değiştir, yedeği yeniden yükle: ikisini yan yana gösterip sormalı. Dokunmazsan bu cihazdaki kalmalı.
- [ ] "Vazgeç" de: hiçbir şey değişmemeli.
- [ ] Bir resim veya başka bir dosya seç: hata anlaşılır mı?
- [ ] Web yedeğini telefona, telefon yedeğini web'e yükle. WhatsApp'tan ve Drive'dan gelen dosyayı da seçebiliyor musun?

## Telefon
- [ ] Bunları gerçek telefonda da dene; şimdiye kadar yalnızca emülatörde denendi.
