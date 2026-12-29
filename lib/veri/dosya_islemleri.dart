import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:share_plus/share_plus.dart';

/// Yedek dosyasını cihaza veren ve cihazdan alan işlemler. Testler yerine
/// sahtesini koyar (bkz. [dosyaIslemleri]).
class DosyaIslemleri {
  const DosyaIslemleri();

  static const _tur = 'application/json';

  /// Web'de dosya yalnızca indirilir; paylaşma penceresi Android içindir.
  bool get paylasilabilir => !kIsWeb;

  /// Web'de dosyayı indirir, Android'de nereye kaydedileceğini sorar.
  /// Kullanıcı vazgeçerse false döner.
  Future<bool> kaydet(String ad, Uint8List baytlar) async {
    final yer = await FilePicker.saveFile(
      fileName: ad,
      bytes: baytlar,
      mimeType: _tur,
    );
    // Web'de yer hep null'dır: indirmeyi tarayıcı üstlenir, sonucu bildirmez.
    return kIsWeb || yer != null;
  }

  /// Android'in paylaşma penceresini açar (Drive, WhatsApp...). Kullanıcı bir
  /// uygulama seçmeden kapatırsa false döner.
  Future<bool> paylas(String ad, Uint8List baytlar) async {
    final sonuc = await SharePlus.instance.share(
      ShareParams(
        files: [XFile.fromData(baytlar, mimeType: _tur)],
        fileNameOverrides: [ad],
      ),
    );
    return sonuc.status != ShareResultStatus.dismissed;
  }

  /// Kullanıcıya dosya seçtirir ve içeriğini okur; vazgeçerse null döner.
  /// Dosya [enBuyuk] bayttan büyükse okumadan [DosyaCokBuyukHatasi] verir.
  Future<Uint8List?> sec({required int enBuyuk}) async {
    // Türe göre süzülmez: WhatsApp ve Drive .json dosyasının türünü
    // değiştirebiliyor, yedek o zaman listede seçilemezdi.
    final dosya = await FilePicker.pickFile();
    if (dosya == null) return null;
    if ((await dosya.length() ?? 0) > enBuyuk) {
      throw const DosyaCokBuyukHatasi();
    }
    return dosya.readAsBytes();
  }
}

/// Seçilen dosya yedek olamayacak kadar büyük (ör. video).
class DosyaCokBuyukHatasi implements Exception {
  const DosyaCokBuyukHatasi();
}

/// Uygulamanın kullandığı dosya işlemleri.
DosyaIslemleri dosyaIslemleri = const DosyaIslemleri();
