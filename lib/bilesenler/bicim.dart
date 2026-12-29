import 'package:material_ui/material_ui.dart';

import '../modeller/sinav_sablonu.dart';

/// Neti ekranda gösterilecek hale getirir: en fazla iki basamak ve virgül
/// (16,67 · 16,5 · 17). Yalnızca gösterim içindir; hesap yuvarlanmaz.
/// Geçersiz denemede net yoktur (null); "—" yazılır.
String netYaz(double? net) {
  if (net == null) return '—';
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

/// Yüzdeyi Türkçe yazar, ör. "%41,67"; eksiyse "-%5".
String yuzdeYaz(double? yuzde) {
  if (yuzde == null) return '—';
  final metin = netYaz(yuzde.abs());
  return yuzde < 0 && metin != '0' ? '-%$metin' : '%$metin';
}

/// Tarihi Türkçe yazar, ör. "29 Ara 2026".
String tarihYaz(BuildContext context, DateTime tarih) =>
    MaterialLocalizations.of(context).formatShortDate(tarih);

/// Yanlış kuralının açıklaması, ör. "4 yanlış 1 doğruyu götürür".
String kuralYaz(int yanlisKurali) => yanlisKurali == 0
    ? 'Yanlış doğruyu götürmez'
    : '$yanlisKurali yanlış 1 doğruyu götürür';
