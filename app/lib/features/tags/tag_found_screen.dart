import 'package:material_ui/material_ui.dart';

/// TODO(ajan): Bu ekran henüz yazılmadı (iskelet).
class TagFoundScreen extends StatelessWidget {
  const TagFoundScreen({super.key, required this.tagId});

  final String tagId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Etiket bulundu')),
      body: const Center(child: Text('Etiket bulundu (yapım aşamasında)')),
    );
  }
}
