import 'package:material_ui/material_ui.dart';

import '../../data/models/item.dart';

/// TODO(ajan): Bu ekran henüz yazılmadı (iskelet).
class ItemListScreen extends StatelessWidget {
  const ItemListScreen({super.key, required this.type});

  final ItemType type;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('İlanlar')),
      body: const Center(child: Text('İlanlar (yapım aşamasında)')),
    );
  }
}
