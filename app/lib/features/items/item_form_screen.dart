import 'package:material_ui/material_ui.dart';

import '../../data/models/item.dart';

/// TODO(ajan): Bu ekran henüz yazılmadı (iskelet).
class ItemFormScreen extends StatelessWidget {
  const ItemFormScreen({super.key, this.type, this.itemId});

  final ItemType? type;
  final String? itemId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Yeni ilan')),
      body: const Center(child: Text('Yeni ilan (yapım aşamasında)')),
    );
  }
}
