import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoActivityIndicator;
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/widgets/app_icons.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/illustration.dart';
import '../../core/widgets/ios_page.dart';
import '../../data/models/conversation.dart';
import '../../data/models/item.dart';
import '../../data/repositories/chat_repository.dart';
import '../../data/repositories/item_repository.dart';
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
  ItemRepository? _items;

  /// Konusu ilan olan sohbetlerde ilanın türü (konu ikonu için).
  final Map<String, ItemType> _itemTypes = {};
  final Set<String> _requested = {};

  @override
  void initState() {
    super.initState();
    try {
      _items = context.read<ItemRepository>();
    } on ProviderNotFoundException {
      _items = null;
    }
  }

  /// İlan türleri bir kez okunur; yerelde yoksa depo sunucudan getirir.
  void _lookupTypes(List<Conversation> list) {
    final items = _items;
    if (items == null) return;
    for (final c in list) {
      if (c.subjectType != 'item' || c.subjectId.isEmpty || !_requested.add(c.subjectId)) continue;
      items.getItem(c.subjectId).then((item) {
        if (item != null && mounted) setState(() => _itemTypes[c.subjectId] = item.type);
      }).catchError((Object e) {
        debugPrint('İlan türü okunamadı: $e');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Conversation>>(
      stream: _conversations,
      builder: (context, snap) {
        return LargeTitlePage(
          title: 'Mesajlar',
          grouped: false,
          slivers: [_body(snap)],
        );
      },
    );
  }

  Widget _body(AsyncSnapshot<List<Conversation>> snap) {
    if (snap.hasError) {
      return const SliverFillRemaining(
        hasScrollBody: false,
        child: EmptyState(
          icon: AppIcons.warning,
          title: 'Mesajlar yüklenemedi',
          message: 'Bağlantınızı kontrol edip biraz sonra tekrar deneyin.',
        ),
      );
    }
    final list = snap.data;
    if (list == null) {
      return const SliverFillRemaining(
        hasScrollBody: false,
        child: Center(child: CupertinoActivityIndicator()),
      );
    }
    if (list.isEmpty) {
      return const SliverFillRemaining(
        hasScrollBody: false,
        child: EmptyState(
          icon: AppIcons.chat,
          illustration: Illustrations.emptyMessages,
          title: 'Henüz mesajınız yok',
          message: 'Bir ilanın ayrıntısından ilan sahibine yazabilirsiniz.',
        ),
      );
    }
    _lookupTypes(list);
    final me = _chat.currentUserId;
    return SliverPadding(
      padding: const EdgeInsets.only(bottom: 24),
      sliver: SliverList.builder(
        itemCount: list.length,
        itemBuilder: (context, i) {
          final c = list[i];
          return ConversationTile(
            key: ValueKey(c.id),
            conversation: c,
            me: me,
            itemType: _itemTypes[c.subjectId],
            separator: i < list.length - 1,
            onTap: () => context.push('/chats/${c.id}'),
          );
        },
      ),
    );
  }
}
