import 'package:material_ui/material_ui.dart';

import 'renkler.dart';

final acikTema = _temaOlustur(acikRenkler, acikGrafikRenkleri);
final koyuTema = _temaOlustur(koyuRenkler, koyuGrafikRenkleri);

/// Verilen renklerle temayı kurar. Kart, düğme ve menülerin ortak görünümü
/// burada belirlenir; ekranlar bunları tekrar tekrar ayarlamaz.
ThemeData _temaOlustur(ColorScheme renkler, GrafikRenkleri grafikRenkleri) {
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
    extensions: [grafikRenkleri],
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

    // Yazı düğmesi (Vazgeç, Tamam). Varsayılan sarı, beyaz zeminde okunmuyor.
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: renkler.onSurface,
        textStyle: kalin,
      ),
    ),

    // Takvimde bugünün işareti; aynı nedenle sarı yerine altın.
    datePickerTheme: DatePickerThemeData(
      todayForegroundColor: WidgetStateProperty.resolveWith(
        (durumlar) => durumlar.contains(WidgetState.selected)
            ? renkler.onPrimary
            : renkler.secondary,
      ),
      todayBorder: BorderSide(color: renkler.secondary),
    ),

    // Yazı kutuları: kart zemini, ince kenar; yazılırken altın kenar.
    textSelectionTheme: TextSelectionThemeData(cursorColor: renkler.secondary),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: renkler.surface,
      hintStyle: TextStyle(color: renkler.onSurfaceVariant),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: renkler.outlineVariant),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: renkler.secondary, width: 2),
      ),
      floatingLabelStyle: TextStyle(color: renkler.onSurfaceVariant),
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
