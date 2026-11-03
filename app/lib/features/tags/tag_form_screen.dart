import 'package:material_ui/material_ui.dart';

/// TODO(ajan): Bu ekran henüz yazılmadı (iskelet).
class TagFormScreen extends StatelessWidget {
  const TagFormScreen({super.key, this.tagId});

  final String? tagId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Yeni etiket')),
      body: const Center(child: Text('Yeni etiket (yapım aşamasında)')),
    );
  }
}
