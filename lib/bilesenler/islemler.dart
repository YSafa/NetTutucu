import 'package:material_ui/material_ui.dart';

/// İşlemi yapar; başarısız olursa kullanıcıya [hataMesaji] gösterir ve false
/// döner.
Future<bool> islemiDene(
  Future<void> Function() islem,
  ScaffoldMessengerState mesajlar,
  String hataMesaji,
) async {
  try {
    await islem();
    return true;
  } catch (hata, iz) {
    FlutterError.reportError(FlutterErrorDetails(exception: hata, stack: iz));
    mesajlar.showSnackBar(SnackBar(content: Text(hataMesaji)));
    return false;
  }
}

/// Tek düğmeli bilgi penceresi.
Future<void> bilgiVer(BuildContext context, String baslik, String metin) =>
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(baslik),
        content: Text(metin),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Tamam'),
          ),
        ],
      ),
    );

/// Yarım kalmış formdan çıkmadan önce sorar; "Kaydetmeden çık" denirse formu
/// kapatır.
Future<void> formdanCikisiSor(
  BuildContext context, {
  required bool yeniKayit,
}) async {
  final cik = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Formdan çıkılsın mı?'),
      content: Text(
        yeniKayit
            ? 'Girdiğin bilgiler kaydedilmeyecek.'
            : 'Yaptığın değişiklikler kaydedilmeyecek.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Forma dön'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Kaydetmeden çık'),
        ),
      ],
    ),
  );
  if (cik == true && context.mounted) Navigator.pop(context);
}
