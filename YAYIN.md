# Yayın

Elle yapacağın adımlar, sırasıyla. Komutları PowerShell'de, proje klasöründe çalıştır:

```powershell
cd C:\Projects\NetTutucu
```

1-5 Android içindir, 6-7 web için. İkisi birbirini beklemez.

> **Şifreler ve anahtar dosyası kimseyle paylaşılmaz**; Claude'a, sohbete, commit'e de yazılmaz.

## 1. İmza anahtarını oluştur (bir kez)

Anahtar proje klasörünün dışında durur:

```powershell
mkdir "$HOME\anahtarlar"
```

```powershell
keytool -genkeypair -v -keystore "$HOME\anahtarlar\net-tutucu.jks" -alias net-tutucu -keyalg RSA -keysize 4096 -validity 10000 -dname "CN=Net Tutucu"
```

- Senden yeni bir şifre ister, iki kez yazarsın. Yazarken ekranda görünmez.
- Uzun olsun ama **yalnızca harf (Türkçe harf olmadan) ve rakam** kullan; `\` gibi işaretler 2. adımdaki dosyada bozulur.
- `-dname` içindeki ad APK'nın içinde herkese görünür; bu yüzden kendi adın değil, uygulamanın adı var.
- Bu komutu ikinci kez çalıştırma. Başka anahtarla imzalanan sürüm, kurulu olanı güncelleyemez.

## 2. key.properties'i doldur

Şu komut dosyayı şifre yerleri boş olarak hazırlar (bütün satırları birlikte yapıştır):

```powershell
@"
storeFile=$($HOME.Replace('\','/'))/anahtarlar/net-tutucu.jks
storePassword=
keyAlias=net-tutucu
keyPassword=
"@ | Set-Content -Encoding ascii android\key.properties
```

Aç; 1. adımdaki şifreyi `storePassword=` ve `keyPassword=` satırlarının **ikisine de** yaz, kaydet:

```powershell
notepad android\key.properties
```

Dosyanın git'e girmeyeceğini doğrula. `android/key.properties` yazmalı; hiçbir şey yazmazsa dur:

```powershell
git check-ignore android/key.properties
```

## 3. Anahtarı yedekle

Anahtar veya şifre kaybolursa uygulama bir daha güncellenemez; herkesin silip yeniden kurması gerekir.

- `net-tutucu.jks` dosyasını bilgisayar dışında en az bir yere kopyala. USB bellek `E:` ise:

```powershell
Copy-Item "$HOME\anahtarlar\net-tutucu.jks" E:\
```

- Şifreyi şifre yöneticine kaydet, dosyanın yanına yazma.
- Kopyanın açıldığını dene; şifreyi sorar, sonra `net-tutucu` satırını göstermeli:

```powershell
keytool -list -keystore E:\net-tutucu.jks
```

## 4. İmzalı APK al

```powershell
flutter build apk --release
```

Dosya: `build\app\outputs\flutter-apk\app-release.apk`. "Yayın derlemesi imzalanamıyor" derse
nedeni aynı satırda yazar. İmzayı kontrol et; `CN=Net Tutucu` yazmalı, `Android Debug` **yazmamalı**:

```powershell
& "$env:ANDROID_HOME\build-tools\36.1.0\apksigner.bat" verify --print-certs build\app\outputs\flutter-apk\app-release.apk
```

## 5. Kur ve üstüne güncellemeyi dene

**Önce:** Telefonda Net Tutucu zaten kuruluysa o sürüm eski imzayla kurulmuştur, yenisi üstüne
kurulmaz. Bu geçiş yalnızca bir kez gerekir:

1. Uygulamada Ayarlar > Yedek > "Yedeği kaydet". Dosyanın İndirilenler'de olduğunu gör.
2. Uygulamayı kaldır. **Kaldırınca kayıtlar silinir; yedeği almadan yapma.**
3. Yeni APK'yı kur, ilk ekranda "Yedekten geri yükle" ile yedeği seç.

Telefonu USB ile bağla (Geliştirici seçenekleri > USB hata ayıklama açık) ve kur:

```powershell
& "$env:ANDROID_HOME\platform-tools\adb.exe" install build\app\outputs\flutter-apk\app-release.apk
```

Uygulamada en az bir deneme olsun. Sonra üstüne güncelle. Önce `pubspec.yaml` içindeki `version:`
satırının `+`'dan sonraki sayısını bir artır (ör. `0.1.0+2`); **dağıttığın her APK'da bu sayı büyümeli**:

```powershell
flutter build apk --release
```

```powershell
& "$env:ANDROID_HOME\platform-tools\adb.exe" install -r build\app\outputs\flutter-apk\app-release.apk
```

`Success` yazmalı, denemelerin yerinde durmalı. `INSTALL_FAILED_UPDATE_INCOMPATIBLE` çıkarsa kurulu
olan başka anahtarla imzalıdır; yukarıdaki geçişi yap.

## 6. Repoyu herkese aç

Ücretsiz hesapta Pages yalnızca herkese açık repoda çalışır.

`NetTutucu-eski` adlı ikinci bir repon var; içindeki eski commit'lerde okul e-postan yazıyor. **Onu
hiçbir zaman herkese açma.** Gerek kalmayınca GitHub'da Settings > Delete ile silebilirsin. Aşağıdaki
komut yalnızca temiz olan `NetTutucu`'yu açar.

Repoda lisans dosyası yok: herkes kodu görebilir ama kullanma izni vermiş olmazsın. İzin vermek
istersen sonradan eklenebilir.

Repoyu aç. **Bu andan sonra kod ve bütün geçmişi herkese görünür:**

```powershell
gh repo edit YSafa/NetTutucu --visibility public --accept-visibility-change-consequences
```

## 7. Pages'i aç ve siteyi yayınla

Pages'i aç (bir kez). Aynısı sitede: Settings > Pages > Source: "GitHub Actions".

```powershell
gh api --method POST repos/YSafa/NetTutucu/pages -f build_type=workflow
```

Yayını başlat. Testler geçmezse yayınlanmaz. Siteyi her güncellemek istediğinde yalnızca bu komut
yeter; `git push` siteyi değiştirmez:

```powershell
gh workflow run web-yayinla.yml
```

Birkaç saniye sonra ilerlemesini izle, listeden çalışanı seç:

```powershell
gh run watch
```

Bitince aç: <https://ysafa.github.io/NetTutucu/>

- **Eski kayıtların sitede görünmez.** `localhost:5123`'tekiler o adrese aittir: orada Ayarlar > Yedek >
  "Yedek indir", sitede "Yedekten geri yükle". İkisi sonradan kendiliğinden eşitlenmez.
- Grafik sekmesindeyken sayfayı yenile: yine Grafik açılmalı.
- Eski sürüm görünüyorsa Ctrl+F5 ile yenile.

Siteyi yayından kaldırmak istersen (kayıtlar tarayıcılarda kalır):

```powershell
gh api --method DELETE repos/YSafa/NetTutucu/pages
```

## 8. Yeni sürüm çıkarma

1. `pubspec.yaml` içindeki `version:` satırını büyüt; `+`'dan sonraki sayı da artmalı (ör. `0.2.0+3`).
2. Değişiklikleri commit'leyip gönder. Siteyi 7. adımdaki `gh workflow run` komutuyla güncelle.
3. APK'yı derle ve adını `net-tutucu.apk` yap. README'deki bağlantı bu ada bakar, değiştirme:

```powershell
flutter build apk --release
```

```powershell
Copy-Item build\app\outputs\flutter-apk\app-release.apk build\net-tutucu.apk
```

4. GitHub'a koy; sürüm numarasını kendininkiyle değiştir:

```powershell
gh release create v0.2.0 build\net-tutucu.apk --title "Net Tutucu 0.2.0" --notes "Neler değişti"
```
