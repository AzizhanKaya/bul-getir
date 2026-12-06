import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoActivityIndicator, CupertinoTextField;
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_icons.dart';
import '../../core/widgets/badges.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/ios_page.dart';
import '../../core/widgets/item_photo.dart';
import '../../core/widgets/user_avatar.dart';
import '../../data/models/chat_message.dart';
import '../../data/models/conversation.dart';
import '../../data/models/item.dart';
import '../../data/repositories/chat_repository.dart';
import '../../data/repositories/item_repository.dart';
import 'widgets/chat_day.dart';
import 'widgets/message_bubble.dart';

/// Tek bir sohbet (iMessage düzeni): konu şeridi, mesaj balonları ve mesaj
/// yazma alanı.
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
      if (!mounted || !_scroll.hasClients || _scroll.offset <= 0) return;
      if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
        _scroll.jumpTo(0);
      } else {
        _scroll.animateTo(0, duration: const Duration(milliseconds: 250), curve: Curves.easeOutCubic);
      }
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
        SnackBar(
          content: Text(e is ChatFailure
              ? e.message
              : 'Mesaj gönderilemedi. Bağlantınızı kontrol edip tekrar deneyin.'),
        ),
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
          return InlinePage(
            title: 'Sohbet',
            grouped: false,
            body: missing
                ? const EmptyState(
                    icon: AppIcons.chat,
                    title: 'Sohbet bulunamadı',
                    message: 'Bu sohbet silinmiş olabilir ya da internet bağlantınız yok. '
                        'Bağlantınızı kontrol edip tekrar deneyin.',
                  )
                : const Center(child: CupertinoActivityIndicator()),
          );
        }
        final name = c.otherUserName(me);
        return InlinePage(
          title: name,
          grouped: false,
          titleWidget: _ChatTitle(name: name, subject: _subjectTitle(c)),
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
    if (messages == null) return const Center(child: CupertinoActivityIndicator());

    String? lastMineId;
    for (final m in messages.reversed) {
      if (m.senderId == me) {
        lastMineId = m.id;
        break;
      }
    }

    // Kronolojik sıra: gizlilik notu, zaman ayraçları ve balonlar. Liste ters
    // çizilir ki en yeni mesaj altta olsun ve klavye açılınca görünür kalsın.
    final entries = <Widget>[const _PrivacyHint()];
    for (var i = 0; i < messages.length; i++) {
      final m = messages[i];
      final prev = i > 0 ? messages[i - 1] : null;
      final next = i + 1 < messages.length ? messages[i + 1] : null;
      if (startsTimeSection(prev?.createdAt, m.createdAt)) {
        entries.add(DaySeparator(key: ValueKey('time_${m.id}'), date: m.createdAt));
      }
      final mine = m.senderId == me;
      entries.add(Align(
        key: ValueKey(m.id),
        alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
        child: MessageBubble(
          message: m,
          isMine: mine,
          tail: isGroupTail(m, next),
          showStatus: m.id == lastMineId,
          onRetry: () => _chat.retryMessage(m.id),
        ),
      ));
    }

    return ListView.builder(
      controller: _scroll,
      reverse: true,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(Gap.md, Gap.sm, Gap.md, Gap.xs),
      itemCount: entries.length,
      itemBuilder: (context, i) => entries[entries.length - 1 - i],
    );
  }
}

String _subjectTitle(Conversation c) =>
    c.subjectTitle.isNotEmpty ? c.subjectTitle : (c.subjectType == 'tag' ? 'QR etiket' : 'İlan');

/// Gezinme çubuğu başlığı: küçük avatar, ad ve sohbetin konusu.
class _ChatTitle extends StatelessWidget {
  const _ChatTitle({required this.name, required this.subject});
  final String name;
  final String subject;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Semantics(
      header: true,
      label: '$name, $subject',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          UserAvatar(name: name, size: 30),
          const SizedBox(width: Gap.sm),
          Flexible(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.subheadline.copyWith(color: p.label, fontWeight: FontWeight.w600)),
                Text(subject,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.caption1.copyWith(color: p.secondaryLabel)),
              ],
            ),
          ),
        ],
      ),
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
    final p = AppPalette.of(context);
    final c = widget.conversation;
    final isTag = c.subjectType == 'tag';
    final title = item?.title ?? _subjectTitle(c);

    const thumb = 36.0;
    final Widget leading = item != null
        ? ItemPhoto(item: item, size: thumb, borderRadius: 6)
        : Container(
            width: thumb,
            height: thumb,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: p.tertiaryFill, borderRadius: BorderRadius.circular(6)),
            child: Icon(isTag ? AppIcons.qr : AppIcons.listing, size: 18, color: p.secondaryLabel),
          );

    final Widget? badge = item == null
        ? null
        : item.status == ItemStatus.resolved
            ? StatusBadge(item.status, dense: true)
            : TypeBadge(item.type, dense: true);

    return Semantics(
      button: widget.onTap != null,
      label: '${isTag ? 'QR etiket' : 'İlan'}: $title'
          '${item != null ? ', ${item.status == ItemStatus.resolved ? item.status.label : item.type.label}' : ''}',
      excludeSemantics: true,
      child: Material(
        color: p.cell,
        child: InkWell(
          onTap: widget.onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 52),
            padding: const EdgeInsets.symmetric(horizontal: Gap.page, vertical: Gap.sm),
            decoration: BoxDecoration(border: Border(bottom: BorderSide(color: p.separator, width: 0.5))),
            child: Row(
              children: [
                leading,
                const SizedBox(width: Gap.md),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.subheadline.copyWith(color: p.label, fontWeight: FontWeight.w600)),
                      if (isTag)
                        Text('QR etiket', style: AppText.footnote.copyWith(color: p.secondaryLabel)),
                    ],
                  ),
                ),
                if (badge != null) ...[const SizedBox(width: Gap.sm), badge],
                if (widget.onTap != null) ...[
                  const SizedBox(width: Gap.sm),
                  Icon(AppIcons.forward, size: 14, color: p.tertiaryLabel),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Akışın en üstündeki küçük gizlilik notu.
class _PrivacyHint extends StatelessWidget {
  const _PrivacyHint();

  static const String text = 'Telefon numaranızı paylaşmadan buradan anlaşabilirsiniz. '
      'Teslim için kampüste kalabalık bir yer seçin.';

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final style = AppText.footnote.copyWith(color: p.secondaryLabel);
    return Padding(
      padding: const EdgeInsets.fromLTRB(Gap.xl, Gap.md, Gap.xl, Gap.xs),
      child: Semantics(
        label: text,
        excludeSemantics: true,
        child: Text.rich(
          TextSpan(children: [
            WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: Padding(
                padding: const EdgeInsets.only(right: 4),
                child: Icon(AppIcons.shield, size: 13, color: p.secondaryLabel),
              ),
            ),
            const TextSpan(text: text),
          ]),
          textAlign: TextAlign.center,
          style: style,
        ),
      ),
    );
  }
}

/// Mesaj yazma alanı: kapsül metin alanı ve gönder düğmesi.
class _InputBar extends StatelessWidget {
  const _InputBar({required this.controller, required this.onSend});
  final TextEditingController controller;
  final VoidCallback onSend;

  /// Sayaç, sınıra bu kadar karakter kalınca görünür.
  static const int _counterThreshold = 200;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: p.background,
        border: Border(top: BorderSide(color: p.separator, width: 0.5)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Gap.md, 2, Gap.xs, 2),
          child: ValueListenableBuilder<TextEditingValue>(
            valueListenable: controller,
            builder: (context, value, _) {
              final canSend = value.text.trim().isNotEmpty;
              final length = value.text.characters.length;
              final showCounter = length > ChatRepository.maxLength - _counterThreshold;
              return Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: Gap.xs),
                      child: CupertinoTextField(
                        controller: controller,
                        placeholder: 'Mesaj',
                        minLines: 1,
                        maxLines: 5,
                        maxLength: ChatRepository.maxLength,
                        keyboardType: TextInputType.multiline,
                        textCapitalization: TextCapitalization.sentences,
                        cursorColor: p.tint,
                        style: AppText.body.copyWith(color: p.label),
                        placeholderStyle: AppText.body.copyWith(color: p.placeholder),
                        padding: const EdgeInsets.fromLTRB(14, 7, 14, 7),
                        suffix: showCounter
                            ? Padding(
                                padding: const EdgeInsets.only(right: 12, bottom: 9),
                                child: Text(
                                  '$length/${ChatRepository.maxLength}',
                                  style: AppText.caption2.copyWith(
                                    color: length >= ChatRepository.maxLength ? p.danger : p.secondaryLabel,
                                  ),
                                ),
                              )
                            : null,
                        decoration: BoxDecoration(
                          color: p.cell,
                          border: Border.all(color: p.separator, width: 1),
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                    ),
                  ),
                  Semantics(
                    button: true,
                    enabled: canSend,
                    label: 'Gönder',
                    excludeSemantics: true,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: canSend ? onSend : null,
                      child: SizedBox.square(
                        key: const ValueKey('send-button'),
                        dimension: Gap.minTap,
                        child: Center(
                          child: Icon(AppIcons.send, size: 32, color: canSend ? p.tint : p.tertiaryLabel),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
