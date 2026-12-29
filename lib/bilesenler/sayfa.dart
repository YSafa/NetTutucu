import 'package:material_ui/material_ui.dart';

/// Bütün ekranların ortak gövdesi: başlık, açıklama, düğmeler ve içerik.
///
/// Sayfa kaydırılabilir; geniş ekranda içerik ortalanır ve fazla yayılmaz.
class Sayfa extends StatelessWidget {
  const Sayfa({
    super.key,
    required this.baslik,
    required this.aciklama,
    required this.icerik,
    this.dugmeler = const [],
  });

  final String baslik;
  final String aciklama;
  final Widget icerik;
  final List<Widget> dugmeler;

  @override
  Widget build(BuildContext context) {
    final renkler = Theme.of(context).colorScheme;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1080),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // header: true, ekran okuyucuya bunun başlık olduğunu söyler.
                Semantics(
                  header: true,
                  child: Text(
                    baslik,
                    style: TextStyle(
                      color: renkler.onSurface,
                      fontSize: 34,
                      height: 1.2,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -1,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  aciklama,
                  style: TextStyle(
                    color: renkler.onSurfaceVariant,
                    fontSize: 15,
                  ),
                ),
                if (dugmeler.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  // Düğmeler sığmazsa alt satıra geçer.
                  Wrap(spacing: 8, runSpacing: 8, children: dugmeler),
                ],
                const SizedBox(height: 20),
                icerik,
              ],
            ),
          ),
        ),
      ),
    );
  }
}
