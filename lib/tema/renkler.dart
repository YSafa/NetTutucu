import 'package:material_ui/material_ui.dart';

// Renkler tasarımdaki src/index.css dosyasından alındı. Ekranlarda renk kodu
// yazmak yerine Theme.of(context).colorScheme üzerinden bu adlar kullanılır:
//
//   primary              sarı vurgu (ana düğme)
//   primaryContainer     seçili menü, simge kutusu
//   secondary            altın çizgi
//   secondaryContainer   sıcak zeminli kart
//   surface              kart zemini
//   surfaceContainerLow  sayfa zemini
//   surfaceContainer     yumuşak gri zemin
//   onSurface            ana yazı
//   onSurfaceVariant     soluk yazı
//   outlineVariant       ince çizgi, kart kenarı

const acikRenkler = ColorScheme(
  brightness: Brightness.light,
  primary: Color(0xFFFFCD47),
  onPrimary: Color(0xFF26241B),
  primaryContainer: Color(0xFFFFF1C6),
  onPrimaryContainer: Color(0xFF664B10),
  secondary: Color(0xFF9C6A05),
  onSecondary: Color(0xFFFFFFFF),
  secondaryContainer: Color(0xFFFFF7DB),
  onSecondaryContainer: Color(0xFF26241B),
  error: Color(0xFFA12B27),
  onError: Color(0xFFFFFFFF),
  errorContainer: Color(0xFFFFF2F0),
  onErrorContainer: Color(0xFFA12B27),
  surface: Color(0xFFFFFFFF),
  surfaceContainerLow: Color(0xFFF8F7F3),
  surfaceContainer: Color(0xFFF4F3EE),
  onSurface: Color(0xFF26241B),
  onSurfaceVariant: Color(0xFF625E50),
  outline: Color(0xFF625E50),
  outlineVariant: Color(0xFFE9E6DC),
  // Alttaki koyu mesajın düğmesi ("Geri al"). Verilmezse o da koyu olur ve
  // görünmez. Koyu temada mesaj açık renk olduğu için gerekmiyor.
  inversePrimary: Color(0xFFFFCD47),
);

const koyuRenkler = ColorScheme(
  brightness: Brightness.dark,
  primary: Color(0xFFFFCD47),
  onPrimary: Color(0xFF26241B),
  primaryContainer: Color(0xFF42351B),
  onPrimaryContainer: Color(0xFFFFDC79),
  secondary: Color(0xFFEFBD51),
  onSecondary: Color(0xFF26241B),
  secondaryContainer: Color(0xFF332B19),
  onSecondaryContainer: Color(0xFFF7F2E6),
  error: Color(0xFFFFADA4),
  onError: Color(0xFF3A231F),
  errorContainer: Color(0xFF3A231F),
  onErrorContainer: Color(0xFFFFADA4),
  surface: Color(0xFF23221E),
  surfaceContainerLow: Color(0xFF1A1916),
  surfaceContainer: Color(0xFF302E27),
  onSurface: Color(0xFFF7F2E6),
  onSurfaceVariant: Color(0xFFC3BAAA),
  outline: Color(0xFFC3BAAA),
  outlineVariant: Color(0xFF484438),
);
