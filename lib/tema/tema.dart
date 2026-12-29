import 'package:material_ui/material_ui.dart';

import 'renkler.dart';

final acikTema = _temaOlustur(acikRenkler);
final koyuTema = _temaOlustur(koyuRenkler);

/// Verilen renklerle temayı kurar. Kart, düğme ve menülerin ortak görünümü
/// burada belirlenir; ekranlar bunları tekrar tekrar ayarlamaz.
ThemeData _temaOlustur(ColorScheme renkler) {
  const kalin = TextStyle(
    fontFamily: 'PlusJakartaSans',
    fontSize: 14,
    fontWeight: FontWeight.w800,
  );
  final dugmeSekli = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(12),
  );

  return ThemeData(
    colorScheme: renkler,
    fontFamily: 'PlusJakartaSans',
    scaffoldBackgroundColor: renkler.surfaceContainerLow,

    appBarTheme: AppBarTheme(
      backgroundColor: renkler.surface,
      foregroundColor: renkler.onSurface,
      scrolledUnderElevation: 0,
      // Üst çubuğu sayfadan ayıran ince çizgi.
      shape: Border(bottom: BorderSide(color: renkler.outlineVariant)),
    ),

    cardTheme: CardThemeData(
      color: renkler.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: renkler.outlineVariant),
      ),
    ),

    // Ana düğme: sarı zemin.
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 48),
        textStyle: kalin,
        shape: dugmeSekli,
      ),
    ),

    // İkincil düğme: kart zemini, ince kenar.
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 48),
        foregroundColor: renkler.onSurface,
        backgroundColor: renkler.surface,
        side: BorderSide(color: renkler.outlineVariant),
        textStyle: kalin,
        shape: dugmeSekli,
      ),
    ),

    // Telefondaki alt menü.
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: renkler.surface,
      indicatorColor: renkler.primaryContainer,
      elevation: 0,
      iconTheme: WidgetStateProperty.resolveWith(
        (durumlar) => IconThemeData(
          color: durumlar.contains(WidgetState.selected)
              ? renkler.onSurface
              : renkler.onSurfaceVariant,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith((durumlar) {
        final secili = durumlar.contains(WidgetState.selected);
        return kalin.copyWith(
          fontSize: 12,
          fontWeight: secili ? FontWeight.w800 : FontWeight.w600,
          color: secili ? renkler.onSurface : renkler.onSurfaceVariant,
        );
      }),
    ),

    // Geniş ekrandaki sol menünün satırları.
    listTileTheme: ListTileThemeData(
      shape: dugmeSekli,
      selectedTileColor: renkler.primaryContainer,
      selectedColor: renkler.onSurface,
      iconColor: renkler.onSurfaceVariant,
      textColor: renkler.onSurfaceVariant,
    ),
  );
}
