import 'package:blacklabelcs/async_value_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/i18n/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../data/datasources/realtime_service.dart';
import '../../data/models/models.dart';
import '../../providers/providers.dart';
import '../shared/widgets/bl_components.dart';

class ChatScreen extends ConsumerStatefulWidget {
  final String reservationId;
  const ChatScreen({super.key, required this.reservationId});

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final _messageCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  final List<ChatMessage> _messages = [];
  RealtimeChannel? _channel;
  bool _loading = true;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _loadHistory();
    _subscribeRealtime();
    ref.read(chatRepoProvider).markRead(widget.reservationId);
  }

  Future<void> _loadHistory() async {
    try {
      final history = await ref
          .read(chatRepoProvider)
          .history(widget.reservationId);
      if (!mounted) return;
      setState(() {
        _messages.addAll(history);
        _loading = false;
      });
      _scrollToBottom();
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _subscribeRealtime() {
    _channel = RealtimeService.instance.subscribeToChatMessages(
      reservationId: widget.reservationId,
      onMessage: (message) {
        if (!mounted) return;
        if (_messages.any((m) => m.id == message.id)) return;
        setState(() => _messages.add(message));
        _scrollToBottom();
        ref.read(chatRepoProvider).markRead(widget.reservationId);
      },
    );
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  Future<void> _send() async {
    final text = _messageCtrl.text.trim();
    if (text.isEmpty || _sending) return;

    setState(() => _sending = true);
    try {
      final sent = await ref
          .read(chatRepoProvider)
          .send(widget.reservationId, text);
      if (!mounted) return;
      setState(() {
        _messages.add(sent);
        _messageCtrl.clear();
      });
      _scrollToBottom();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Impossible d\'envoyer le message'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  void dispose() {
    if (_channel != null) RealtimeService.instance.unsubscribe(_channel!);
    _messageCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(stringsProvider);
    final myId = ref.watch(authProvider).valueOrNull?.id;

    return Scaffold(
      backgroundColor: BLColors.black,
      appBar: BLAppBar(title: strings.t('chat')),
      body: SafeArea(
        child: Column(
          children: [
            // Zone des messages
            Expanded(
              child: _loading
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: BLColors.gold,
                        strokeWidth: 2,
                      ),
                    )
                  : _messages.isEmpty
                  ? _buildEmptyState(strings)
                  : ListView.builder(
                      controller: _scrollCtrl,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      itemCount: _messages.length,
                      itemBuilder: (_, i) {
                        final m = _messages[i];
                        final isMine = m.senderId == myId;
                        return _ChatBubble(message: m, isMine: isMine);
                      },
                    ),
            ),

            // Barre de saisie inférieure
            Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
              decoration: const BoxDecoration(
                color: BLColors.blackCard,
                border: Border(
                  top: BorderSide(color: BLColors.divider, width: 0.5),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: BLColors.blackElevated,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: BLColors.divider, width: 0.5),
                      ),
                      child: TextField(
                        controller: _messageCtrl,
                        style: BLTextStyles.bodyMedium.copyWith(
                          color: BLColors.textPrimary,
                        ),
                        cursorColor: BLColors.gold,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: InputDecoration(
                          hintText: strings.t('type_a_message'),
                          hintStyle: BLTextStyles.bodyMedium.copyWith(
                            color: BLColors.textMuted,
                          ),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 12,
                          ),
                        ),
                        onSubmitted: (_) => _send(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(24),
                      onTap: _sending ? null : _send,
                      child: Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: BLColors.gold,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: BLColors.gold.withOpacity(0.2),
                              blurRadius: 8,
                            ),
                          ],
                        ),
                        child: _sending
                            ? const Padding(
                                padding: EdgeInsets.all(13),
                                child: CircularProgressIndicator(
                                  color: BLColors.textOnGold,
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(
                                Icons.arrow_upward_rounded,
                                color: BLColors.textOnGold,
                                size: 20,
                              ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(AppStrings strings) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(
              color: BLColors.blackElevated,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.chat_bubble_outline_rounded,
              color: BLColors.gold,
              size: 32,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Aucun message pour le moment',
            style: BLTextStyles.headingSmall.copyWith(
              color: BLColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Posez vos questions ou donnez des indications à votre chauffeur.',
            style: BLTextStyles.bodySmall.copyWith(
              color: BLColors.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

// === BULLE DE CONVERSATION ===
class _ChatBubble extends StatelessWidget {
  final ChatMessage message;
  final bool isMine;

  const _ChatBubble({required this.message, required this.isMine});

  @override
  Widget build(BuildContext context) {
    final formattedTime = DateFormat('HH:mm').format(message.createdAt);

    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),
        decoration: BoxDecoration(
          color: isMine ? BLColors.gold.withOpacity(0.12) : BLColors.blackCard,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(isMine ? 16 : 4),
            bottomRight: Radius.circular(isMine ? 4 : 16),
          ),
          border: Border.all(
            color: isMine ? BLColors.gold.withOpacity(0.35) : BLColors.divider,
            width: 0.5,
          ),
        ),
        child: Column(
          crossAxisAlignment: isMine
              ? CrossAxisAlignment.end
              : CrossAxisAlignment.start,
          children: [
            Text(
              message.message,
              style: BLTextStyles.bodyMedium.copyWith(
                color: BLColors.textPrimary,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              formattedTime,
              style: TextStyle(
                color: isMine
                    ? BLColors.gold.withOpacity(0.8)
                    : BLColors.textMuted,
                fontSize: 9,
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
