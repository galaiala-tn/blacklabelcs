import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/models.dart';

class RealtimeService {
  RealtimeService._();
  static final RealtimeService instance = RealtimeService._();

  final SupabaseClient _client = Supabase.instance.client;

  /// Subscribes to new chat_messages rows for a given reservation.
  /// Caller is responsible for unsubscribing via `_client.removeChannel(channel)`
  /// (typically in dispose()).
  RealtimeChannel subscribeToChatMessages({
    required String reservationId,
    required void Function(ChatMessage message) onMessage,
  }) {
    final channel = _client
        .channel('chat:$reservationId')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'chat_messages',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'reservation_id',
            value: reservationId,
          ),
          callback: (payload) {
            onMessage(ChatMessage.fromJson(payload.newRecord));
          },
        )
        .subscribe();

    return channel;
  }

  /// Subscribes to new notifications rows for the current user — this is
  /// the "push" mechanism for this app (see backend NotificationsService).
  RealtimeChannel subscribeToNotifications({
    required String userId,
    required void Function(Map<String, dynamic> notification) onNotification,
  }) {
    final channel = _client
        .channel('notifications:$userId')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'notifications',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'user_id',
            value: userId,
          ),
          callback: (payload) => onNotification(payload.newRecord),
        )
        .subscribe();

    return channel;
  }

  Future<void> unsubscribe(RealtimeChannel channel) => _client.removeChannel(channel);
}
