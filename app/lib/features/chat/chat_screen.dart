import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/badges.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/item_photo.dart';
import '../../core/widgets/user_avatar.dart';
import '../../data/models/chat_message.dart';
import '../../data/models/conversation.dart';
import '../../data/models/item.dart';
import '../../data/repositories/chat_repository.dart';
import '../../data/repositories/item_repository.dart';
import 'widgets/chat_day.dart';
import 'widgets/message_bubble.dart';

/// Tek bir sohbet: konu şeridi, mesaj balonları ve mesaj yazma alanı.
class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, required this.conversationId});

  final String conversationId;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> with WidgetsBindingObserver {
  late final ChatRepository _chat = context.read<ChatRepository>();
  late final Stream<Conversation?> _conversation;
  StreamSubscription<List<ChatMessage>>? _messagesSub;

  final _input = TextEditingController();
  final _scroll = ScrollController();

  List<ChatMessage>? _messages;
  String? _lastIncomingId;
  bool _lookupDone = false;

  String get _id => widget.conversationId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _chat.activeConversationId = _id;
    _conversation = _chat.watchConversation(_id);
    _messagesSub = _chat.watchMessages(_id).listen(_onMessages, onError: (Object e) {
      debugPrint('Mesajlar okunamadı: $e');
      if (mounted) setState(() => _messages ??= const []);
    });
    // Bildirimden açıldıysa sohbet henüz yerelde olmayabilir.
    _chat.getConversation(_id).whenComplete(() {
      if (mounted) setState(() => _lookupDone = true);
    });
    unawaited(_chat.markRead(_id));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (_chat.activeConversationId == _id) _chat.activeConversationId = null;
    _messagesSub?.cancel();
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Uygulama arka plandayken bu sohbetin mesajları için de bildirim gelsin.
    if (state == AppLifecycleState.resumed) {
      _chat.activeConversationId = _id;
      unawaited(_chat.markRead(_id));
    } else if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) {
      if (_chat.activeConversationId == _id) _chat.activeConversationId = null;
    }
  }

  void _onMessages(List<ChatMessage> list) {
    if (!mounted) return;
    final previous = _messages;
    setState(() => _messages = list);

    final me = _chat.currentUserId;
    ChatMessage? lastIncoming;
    for (final m in list.reversed) {
      if (m.senderId != me) {
        lastIncoming = m;
        break;
      }
    }
    if (lastIncoming != null && lastIncoming.id != _lastIncomingId) {
      _lastIncomingId = lastIncoming.id;
      unawaited(_chat.markRead(_id));
    }
    // Yeni mesaj geldiğinde listeyi en alta kaydır.
    if (previous != null && list.isNotEmpty && (previous.isEmpty || previous.last.id != list.last.id)) {
      _scrollToBottom();
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients || _scroll.offset <= 0) return;
      _scroll.animateTo(0, duration: const Duration(milliseconds: 250), curve: Curves.easeOutCubic);
    });
  }

  Future<void> _send() async {
    final text = _input.text.trim();
    if (text.isEmpty) return;
    _input.clear();
    try {
      await _chat.sendMessage(_id, text);
    } catch (e) {
      if (!mounted) return;
      if (_input.text.isEmpty) _input.text = text;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e is ChatFailure ? e.message : 'Mesaj gönderilemedi. Tekrar dene.')),
      );
    }
  }

  Future<void> _openSubject(Conversation c) async {
    if (c.subjectType != 'item') return;
    // İlan sayfasındayken bu sohbetin mesajları bildirim olarak gelsin.
    if (_chat.activeConversationId == _id) _chat.activeConversationId = null;
    await context.push('/items/${c.subjectId}');
    if (!mounted) return;
    _chat.activeConversationId = _id;
    unawaited(_chat.markRead(_id));
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Conversation?>(
      stream: _conversation,
      builder: (context, snap) {
        final c = snap.data;
        final me = _chat.currentUserId;
        if (c == null) {
          final missing = _lookupDone && snap.connectionState == ConnectionState.active;
          return Scaffold(
            appBar: AppBar(title: const Text('Sohbet')),
            body: missing
                ? const EmptyState(
                    icon: Icons.forum_outlined,
                    title: 'Sohbet bulunamadı',
                    message: 'Bu sohbet silinmiş olabilir ya da internet bağlantın yok.',
                  )
                : const Center(child: CircularProgressIndicator()),
          );
        }
        final name = c.otherUserName(me);
        return Scaffold(
          appBar: AppBar(
            titleSpacing: 0,
            title: Row(
              children: [
                UserAvatar(name: name, size: 36),
                const SizedBox(width: Gap.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                      Text(c.subjectTitle,
                          maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.bodySmall),
                    ],
                  ),
                ),
              ],
            ),
          ),
          body: Column(
            children: [
              _SubjectStrip(conversation: c, onTap: c.subjectType == 'item' ? () => _openSubject(c) : null),
              Expanded(child: _buildMessages(me)),
              _InputBar(controller: _input, onSend: _send),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMessages(String me) {
    final messages = _messages;
    if (messages == null) return const Center(child: CircularProgressIndicator());

    // Kronolojik sıra: bilgi notu, gün ayraçları ve balonlar. Liste ters
    // çizilir ki en yeni mesaj altta olsun ve klavye açılınca görünür kalsın.
    final entries = <Widget>[const _SafetyNote()];
    for (var i = 0; i < messages.length; i++) {
      final m = messages[i];
      final prev = i > 0 ? messages[i - 1] : null;
      final next = i + 1 < messages.length ? messages[i + 1] : null;
      if (prev == null || !isSameDay(prev.createdAt, m.createdAt)) {
        entries.add(DaySeparator(key: ValueKey('day_${m.createdAt.year}_${m.createdAt.month}_${m.createdAt.day}'),
            date: m.createdAt));
      }
      final mine = m.senderId == me;
      entries.add(Align(
        key: ValueKey(m.id),
        alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
        child: MessageBubble(
          message: m,
          isMine: mine,
          tail: isGroupTail(m, next),
          onRetry: () => _chat.retryMessage(m.id),
        ),
      ));
    }
    if (messages.isEmpty) entries.add(const _NoMessagesHint());

    return ListView.builder(
      controller: _scroll,
      reverse: true,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(Gap.md, Gap.sm, Gap.md, Gap.sm),
      itemCount: entries.length,
      itemBuilder: (context, i) => entries[entries.length - 1 - i],
    );
  }
}

/// Sohbetin konusu (ilan veya QR etiket). İlan ise dokununca ilan açılır.
class _SubjectStrip extends StatefulWidget {
  const _SubjectStrip({required this.conversation, this.onTap});
  final Conversation conversation;
  final VoidCallback? onTap;

  @override
  State<_SubjectStrip> createState() => _SubjectStripState();
}

class _SubjectStripState extends State<_SubjectStrip> {
  ItemRepository? _items;
  Stream<Item?>? _item;
  bool _fetched = false;

  @override
  void initState() {
    super.initState();
    final c = widget.conversation;
    if (c.subjectType == 'item' && c.subjectId.isNotEmpty) {
      try {
        _items = context.read<ItemRepository>();
        _item = _items!.watchItem(c.subjectId);
      } on ProviderNotFoundException {
        _items = null;
      }
    }
  }

  /// İlan yerel önbellekte yoksa bir kez sunucudan getirilir.
  void _fetchOnce() {
    final items = _items;
    if (_fetched || items == null) return;
    _fetched = true;
    Future.microtask(() => items.getItem(widget.conversation.subjectId)).catchError((Object e) {
      debugPrint('İlan getirilemedi: $e');
      return null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final stream = _item;
    if (stream == null) return _strip(context, null);
    return StreamBuilder<Item?>(
      stream: stream,
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.active && snap.data == null) _fetchOnce();
        return _strip(context, snap.data);
      },
    );
  }

  Widget _strip(BuildContext context, Item? item) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final c = widget.conversation;
    final isTag = c.subjectType == 'tag';
    final title = item?.title ?? (c.subjectTitle.isNotEmpty ? c.subjectTitle : (isTag ? 'QR etiket' : 'İlan'));

    Widget leading;
    if (item != null) {
      leading = ItemPhoto(item: item, size: 40);
    } else {
      leading = Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(Gap.radiusSm),
        ),
        child: Icon(isTag ? Icons.qr_code_2_rounded : Icons.inventory_2_outlined,
            size: 20, color: scheme.onSurfaceVariant),
      );
    }

    return Material(
      color: scheme.surface,
      child: InkWell(
        onTap: widget.onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(horizontal: Gap.lg, vertical: Gap.sm),
          decoration: BoxDecoration(border: Border(bottom: BorderSide(color: scheme.outlineVariant))),
          child: Row(
            children: [
              leading,
              const SizedBox(width: Gap.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(isTag ? 'QR etiket hakkında' : 'İlan hakkında',
                        style: theme.textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant)),
                    const SizedBox(height: 2),
                    Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.titleSmall),
                  ],
                ),
              ),
              if (item != null) ...[
                const SizedBox(width: Gap.sm),
                item.status == ItemStatus.resolved
                    ? StatusBadge(item.status, dense: true)
                    : TypeBadge(item.type, dense: true),
              ],
              if (widget.onTap != null) ...[
                const SizedBox(width: Gap.xs),
                Icon(Icons.chevron_right_rounded, color: scheme.onSurfaceVariant),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Güvenlik notu (listenin en üstünde).
class _SafetyNote extends StatelessWidget {
  const _SafetyNote();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(Gap.xs, Gap.sm, Gap.xs, Gap.xs),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: Gap.md, vertical: Gap.md),
        decoration: BoxDecoration(
          color: scheme.surfaceContainer,
          borderRadius: BorderRadius.circular(Gap.radius),
          border: Border.all(color: scheme.outlineVariant),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.shield_outlined, size: 18, color: scheme.primary),
            const SizedBox(width: Gap.sm),
            Expanded(
              child: Text(
                'Telefon numaranı paylaşmadan buradan anlaşabilirsin. '
                'Teslim için kampüste kalabalık bir yer seçin.',
                style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NoMessagesHint extends StatelessWidget {
  const _NoMessagesHint();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Gap.xxl, horizontal: Gap.xl),
      child: Text(
        'Henüz mesaj yok. İlk mesajı sen yaz.',
        textAlign: TextAlign.center,
        style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
      ),
    );
  }
}

/// Mesaj yazma alanı ve gönder düğmesi.
class _InputBar extends StatelessWidget {
  const _InputBar({required this.controller, required this.onSend});
  final TextEditingController controller;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(top: BorderSide(color: scheme.outlineVariant)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Gap.md, Gap.sm, Gap.sm, Gap.sm),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: TextField(
                  controller: controller,
                  minLines: 1,
                  maxLines: 5,
                  maxLength: ChatRepository.maxLength,
                  keyboardType: TextInputType.multiline,
                  textCapitalization: TextCapitalization.sentences,
                  buildCounter: (context, {required currentLength, required isFocused, required maxLength}) =>
                      currentLength > (maxLength ?? 0) - 200
                          ? Text('$currentLength/$maxLength', style: theme.textTheme.labelSmall)
                          : null,
                  decoration: InputDecoration(
                    hintText: 'Mesaj yaz',
                    isDense: true,
                    filled: true,
                    fillColor: scheme.surfaceContainerLow,
                    contentPadding: const EdgeInsets.symmetric(horizontal: Gap.lg, vertical: Gap.md),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(22),
                      borderSide: BorderSide(color: scheme.outlineVariant),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(22),
                      borderSide: BorderSide(color: scheme.outlineVariant),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(22),
                      borderSide: BorderSide(color: scheme.primary, width: 1.4),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: Gap.sm),
              ValueListenableBuilder<TextEditingValue>(
                valueListenable: controller,
                builder: (context, value, _) {
                  final canSend = value.text.trim().isNotEmpty;
                  return IconButton.filled(
                    onPressed: canSend ? onSend : null,
                    tooltip: 'Gönder',
                    style: IconButton.styleFrom(minimumSize: const Size(46, 46)),
                    icon: const Icon(Icons.send_rounded, size: 20),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
