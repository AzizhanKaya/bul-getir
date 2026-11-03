import 'package:material_ui/material_ui.dart';

import '../../data/models/item.dart';

/// TODO(ajan): Bu ekran henüz yazılmadı (iskelet).
class ItemsMapScreen extends StatelessWidget {
  const ItemsMapScreen({super.key, this.type});

  final ItemType? type;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Harita')),
      body: const Center(child: Text('Harita (yapım aşamasında)')),
    );
  }
}
