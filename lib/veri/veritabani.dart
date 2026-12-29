import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sembast/sembast_io.dart';
import 'package:sembast_web/sembast_web.dart';

/// Uygulamaya özgü ad. GitHub Pages'teki bütün projeler aynı adres altında
/// olduğu için tarayıcı deposu da ortaktır; "app" gibi genel bir ad başka
/// projeninkiyle karışabilirdi. DEĞİŞTİRİLMEZ, yoksa kayıtlar görünmez olur.
const veritabaniAdi = 'net_tutucu';

/// Kayıt biçiminin sürümü. Biçim değişince bir artırılır ve [_yukselt] içine
/// eski kayıtları yeni biçime çeviren adım eklenir.
const veritabaniSurumu = 2;

/// Cihazdaki (Android) veya tarayıcıdaki (web) veritabanını açar.
Future<Database> veritabaniniAc() async {
  if (kIsWeb) {
    // Web'de dosya yok; bu ad tarayıcının IndexedDB deposunun adıdır.
    return veritabaniniFabrikadanAc(databaseFactoryWeb, veritabaniAdi);
  }
  final klasor = await getApplicationSupportDirectory();
  return veritabaniniFabrikadanAc(
    databaseFactoryIo,
    '${klasor.path}/$veritabaniAdi.db',
  );
}

/// Testler bellekteki veritabanını da buradan açar; sürüm denetimi aynı kalır.
Future<Database> veritabaniniFabrikadanAc(DatabaseFactory fabrika, String yol) {
  return fabrika.openDatabase(
    yol,
    version: veritabaniSurumu,
    onVersionChanged: _yukselt,
  );
}

/// Veritabanı ilk kez kurulurken (eski = 0) ve sürüm değişince çalışır.
void _yukselt(Database db, int eski, int yeni) {
  if (eski > yeni) {
    // Kayıtlar daha yeni bir uygulamayla yazılmış (ör. tarayıcı eski sayfayı
    // önbellekten açtı). Bozmamak için hiç açılmaz.
    throw StateError('Veritabanı sürümü ($eski) uygulamadan ($yeni) yeni.');
  }
  // Sürüm 2: "sinavlar" deposu ile "ayarlar"daki "gorunenSinavlar" ve "tema"
  // eklendi. Sürüm 1'in kayıtları olduğu gibi geçerli, çevrilecek bir şey yok.
  // Sürüm 3 gelince: if (eski < 3) { ...eski kayıtları çevir... }
}
