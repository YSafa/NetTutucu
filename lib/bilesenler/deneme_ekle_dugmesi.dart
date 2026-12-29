import 'package:material_ui/material_ui.dart';

import '../uygulama.dart';

/// Deneme ekle ekranını açan sarı düğme (Ana sayfa ve Geçmiş'te kullanılır).
class DenemeEkleDugmesi extends StatelessWidget {
  const DenemeEkleDugmesi({super.key});

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      onPressed: () => Navigator.pushNamed(context, Adresler.denemeEkle),
      icon: const Icon(Icons.add),
      label: const Text('Deneme ekle'),
    );
  }
}
