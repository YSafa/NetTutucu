import 'package:material_ui/material_ui.dart';

/// Yan yana seçeneklerden biri seçilen düğme grubu.
class Secim<T> extends StatelessWidget {
  const Secim({
    super.key,
    required this.secenekler,
    required this.secili,
    required this.secildi,
  });

  final Map<T, String> secenekler;
  final T secili;
  final ValueChanged<T> secildi;

  @override
  Widget build(BuildContext context) {
    final renkler = Theme.of(context).colorScheme;
    return SegmentedButton<T>(
      showSelectedIcon: false,
      style: SegmentedButton.styleFrom(
        selectedBackgroundColor: renkler.primaryContainer,
        selectedForegroundColor: renkler.onSurface,
        foregroundColor: renkler.onSurfaceVariant,
        side: BorderSide(color: renkler.outlineVariant),
      ),
      segments: [
        for (final MapEntry(key: deger, value: ad) in secenekler.entries)
          ButtonSegment(value: deger, label: Text(ad)),
      ],
      selected: {secili},
      onSelectionChanged: (secim) => secildi(secim.single),
    );
  }
}
