import 'package:material_ui/material_ui.dart';

/// TODO(ajan): Bu ekran henüz yazılmadı (iskelet).
class DraftsScreen extends StatelessWidget {
  const DraftsScreen({super.key});


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Taslaklar')),
      body: const Center(child: Text('Taslaklar (yapım aşamasında)')),
    );
  }
}
