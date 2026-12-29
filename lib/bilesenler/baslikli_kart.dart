import 'package:material_ui/material_ui.dart';

/// Başlığı, istenirse altında açıklaması olan kart.
class BaslikliKart extends StatelessWidget {
  const BaslikliKart({
    super.key,
    required this.baslik,
    this.aciklama,
    required this.icerik,
  });

  final String baslik;
  final String? aciklama;
  final Widget icerik;

  @override
  Widget build(BuildContext context) {
    final aciklama = this.aciklama;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              baslik,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            if (aciklama != null) ...[
              const SizedBox(height: 4),
              Text(
                aciklama,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            const SizedBox(height: 16),
            icerik,
          ],
        ),
      ),
    );
  }
}
