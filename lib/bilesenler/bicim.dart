import 'package:material_ui/material_ui.dart';

import '../modeller/sinav_sablonu.dart';

/// Neti ekranda gösterilecek hale getirir: en fazla iki basamak ve virgül
/// (16,67 · 16,5 · 17). Yalnızca gösterim içindir; hesap yuvarlanmaz.
String netYaz(double net) {
  final metin = net
      .toStringAsFixed(2)
      .replaceFirst(RegExp(r'\.?0+$'), '') // sondaki gereksiz sıfırlar
      .replaceFirst('.', ',');
  return metin == '-0' ? '0' : metin;
}

/// Sonucun adı: yanlışın doğruyu götürmediği sınavlarda (YDS, YÖKDİL)
/// "net" yerine "doğru sayısı" denir.
String netBirimi(SinavSablonu sablon) =>
    sablon.yanlisKurali == 0 ? 'doğru sayısı' : 'net';

/// Tarihi Türkçe yazar, ör. "29 Ara 2026".
String tarihYaz(BuildContext context, DateTime tarih) =>
    MaterialLocalizations.of(context).formatShortDate(tarih);
