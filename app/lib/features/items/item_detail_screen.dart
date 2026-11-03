import 'package:material_ui/material_ui.dart';

/// TODO(ajan): Bu ekran henüz yazılmadı (iskelet).
class ItemDetailScreen extends StatelessWidget {
  const ItemDetailScreen({super.key, required this.itemId});

  final String itemId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('İlan')),
      body: const Center(child: Text('İlan (yapım aşamasında)')),
    );
  }
}
