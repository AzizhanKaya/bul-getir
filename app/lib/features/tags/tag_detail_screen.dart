import 'package:material_ui/material_ui.dart';

/// TODO(ajan): Bu ekran henüz yazılmadı (iskelet).
class TagDetailScreen extends StatelessWidget {
  const TagDetailScreen({super.key, required this.tagId});

  final String tagId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Etiket')),
      body: const Center(child: Text('Etiket (yapım aşamasında)')),
    );
  }
}
