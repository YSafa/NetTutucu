import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:net_tutucu/uygulama.dart';
import 'package:net_tutucu/veri/depo.dart';
import 'package:net_tutucu/veri/veritabani.dart';
import 'package:sembast/sembast_memory.dart' show newDatabaseFactoryMemory;

/// Bellekte duran, diske yazmayan boş bir depo açar.
Future<Depo> bosDepo() async => Depo.ac(
  await veritabaniniFabrikadanAc(newDatabaseFactoryMemory(), veritabaniAdi),
);

/// Uygulamayı verilen ekran boyutunda, boş kayıtlarla açar.
Future<Depo> uygulamayiAc(WidgetTester tester, Size boyut) async {
  tester.view.physicalSize = boyut;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  // Veritabanı gerçek zamanda açılır; testin sahte saati onu bekletirdi.
  final depo = (await tester.runAsync(bosDepo))!;
  await tester.pumpWidget(NetTutucuUygulamasi(depo: depo));
  await tester.pumpAndSettle();
  return depo;
}

Future<void> dokun(WidgetTester tester, Finder hedef) async {
  await tester.ensureVisible(hedef);
  await tester.pumpAndSettle();
  await tester.tap(hedef);
  await tester.pumpAndSettle();
}
