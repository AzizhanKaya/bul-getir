import 'package:material_ui/material_ui.dart';

/// TODO(ajan): Bu ekran henüz yazılmadı (iskelet).
class ChatScreen extends StatelessWidget {
  const ChatScreen({super.key, required this.conversationId});

  final String conversationId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Sohbet')),
      body: const Center(child: Text('Sohbet (yapım aşamasında)')),
    );
  }
}
