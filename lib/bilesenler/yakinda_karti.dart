import 'package:material_ui/material_ui.dart';

/// Henüz yapılmamış ekranların yerini tutan geçici kart.
/// İlgili adım yapılınca yerine gerçek içerik gelecek.
class YakindaKarti extends StatelessWidget {
  const YakindaKarti({super.key, required this.simge, required this.metin});

  final IconData simge;
  final String metin;

  @override
  Widget build(BuildContext context) {
    final renkler = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 48),
        child: Column(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: renkler.primaryContainer,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(simge, color: renkler.onPrimaryContainer),
            ),
            const SizedBox(height: 14),
            const Text(
              'Yakında',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Text(
              metin,
              textAlign: TextAlign.center,
              style: TextStyle(color: renkler.onSurfaceVariant, height: 1.5),
            ),
          ],
        ),
      ),
    );
  }
}
