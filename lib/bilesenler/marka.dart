import 'package:material_ui/material_ui.dart';

/// Uygulamanın simgesi ve adı.
class Marka extends StatelessWidget {
  const Marka({super.key});

  @override
  Widget build(BuildContext context) {
    final renkler = Theme.of(context).colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: renkler.primary,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(Icons.trending_up, color: renkler.onPrimary, size: 22),
        ),
        const SizedBox(width: 10),
        // Flexible: yazı boyutu büyütülmüş cihazlarda ad taşmaz, kısalır.
        Flexible(
          child: Text(
            'Net Tutucu',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: renkler.onSurface,
              fontSize: 19,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
            ),
          ),
        ),
      ],
    );
  }
}
