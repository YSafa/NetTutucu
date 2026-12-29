import 'package:material_ui/material_ui.dart';

import 'uygulama.dart';
import 'veri/depo.dart';
import 'veri/veritabani.dart';

// Uygulamanın başladığı yer: önce kayıtlar okunur, sonra ekran açılır.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    final depo = await Depo.ac(await veritabaniniAc());
    runApp(NetTutucuUygulamasi(depo: depo));
  } catch (hata, iz) {
    // Boş listeyle açılsaydı kullanıcı kayıtlarının silindiğini sanabilirdi.
    FlutterError.reportError(FlutterErrorDetails(exception: hata, stack: iz));
    runApp(const AcilisHatasiUygulamasi());
  }
}
