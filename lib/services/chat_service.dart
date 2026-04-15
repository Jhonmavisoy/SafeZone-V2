import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/chat_message.dart';

class ChatService {
  final _supabase = Supabase.instance.client;

  /// Obtener mensajes históricos entre dos usuarios
  /// NOTA: Para seguridad real, configure RLS en Supabase:
  /// "Users can only select messages where sender_id = auth.uid() OR receiver_id = auth.uid()"
  Future<List<ChatMessage>> getMessagesBetween(
    String user1,
    String user2,
  ) async {
    try {
      final response = await _supabase
          .from('messages')
          .select()
          .or(
            'and(sender_id.eq.$user1,receiver_id.eq.$user2),and(sender_id.eq.$user2,receiver_id.eq.$user1)',
          )
          .order('created_at', ascending: true)
          .limit(100); // Limitar para no sobrecargar

      return (response as List)
          .map((data) => ChatMessage.fromMap(data))
          .toList();
    } catch (e) {
      return [];
    }
  }

  /// Enviar mensaje
  Future<void> sendMessage(ChatMessage message) async {
    await _supabase.from('messages').insert(message.toMap());
  }

  /// Obtener lista de usuarios con los que se ha chateado
  Future<List<String>> getChattedUsers(String currentUserId) async {
    try {
      final response = await _supabase
          .from('messages')
          .select('sender_id, receiver_id')
          .or('sender_id.eq.$currentUserId,receiver_id.eq.$currentUserId')
          .limit(200);

      final Set<String> users = {};
      for (var data in (response as List)) {
        final senderId = data['sender_id'] as String?;
        final receiverId = data['receiver_id'] as String?;
        if (senderId != null && senderId != currentUserId) users.add(senderId);
        if (receiverId != null && receiverId != currentUserId) {
          users.add(receiverId);
        }
      }
      return users.toList();
    } catch (e) {
      return [];
    }
  }

  /// Stream en tiempo real de mensajes entre dos usuarios.
  /// IMPORTANTE: Este stream filtra en cliente. Configura RLS en Supabase
  /// para que los usuarios solo reciban sus propios mensajes.
  Stream<List<ChatMessage>> getMessagesStream(String user1, String user2) {
    return _supabase
        .from('messages')
        .stream(primaryKey: ['id'])
        .order('created_at')
        .map(
          (data) => data
              .map((map) => ChatMessage.fromMap(map))
              .where(
                (msg) =>
                    (msg.senderId == user1 && msg.receiverId == user2) ||
                    (msg.senderId == user2 && msg.receiverId == user1),
              )
              .toList(),
        );
  }
}

final chatService = ChatService();
