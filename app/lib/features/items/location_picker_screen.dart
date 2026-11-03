import 'package:material_ui/material_ui.dart';

import 'location_pick.dart';

/// TODO(ajan): Bu ekran henüz yazılmadı (iskelet).
class LocationPickerScreen extends StatelessWidget {
  const LocationPickerScreen({super.key, this.initial});

  final LocationPick? initial;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Konum seç')),
      body: const Center(child: Text('Konum seç (yapım aşamasında)')),
    );
  }
}
