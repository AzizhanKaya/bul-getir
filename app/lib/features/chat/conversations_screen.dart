import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/widgets/empty_state.dart';
import '../../data/models/conversation.dart';
import '../../data/repositories/chat_repository.dart';
import 'widgets/conversation_tile.dart';

/// Mesajlar: kullanıcının sohbetleri, son mesaja göre yeniden eskiye.
class ConversationsScreen extends StatefulWidget {
  const ConversationsScreen({super.key});

  @override
  State<ConversationsScreen> createState() => _ConversationsScreenState();
}

class _ConversationsScreenState extends State<ConversationsScreen> {
  late final ChatRepository _chat = context.read<ChatRepository>();
  late final Stream<List<Conversation>> _conversations = _chat.watchConversations();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mesajlar')),
      body: StreamBuilder<List<Conversation>>(
        stream: _conversations,
        builder: (context, snap) {
          if (snap.hasError) {
            return const EmptyState(
              icon: Icons.error_outline_rounded,
              title: 'Mesajlar yüklenemedi',
              message: 'Biraz sonra tekrar dene.',
            );
          }
          final list = snap.data;
          if (list == null) return const Center(child: CircularProgressIndicator());
          if (list.isEmpty) {
            return const EmptyState(
              icon: Icons.chat_bubble_outline_rounded,
              title: 'Henüz mesajın yok',
              message: 'Bir ilanın detayından ilan sahibine yazabilirsin.',
            );
          }
          final me = _chat.currentUserId;
          return ListView.separated(
            padding: const EdgeInsets.only(bottom: 24),
            itemCount: list.length,
            separatorBuilder: (_, _) => const Divider(indent: 76),
            itemBuilder: (context, i) {
              final c = list[i];
              return ConversationTile(
                key: ValueKey(c.id),
                conversation: c,
                me: me,
                onTap: () => context.push('/chats/${c.id}'),
              );
            },
          );
        },
      ),
    );
  }
}
