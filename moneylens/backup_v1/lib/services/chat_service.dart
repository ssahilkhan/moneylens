import 'api_service.dart';
import '../models/chat_session.dart';
import '../models/chat_message.dart';

class ChatService {
  final ApiService _api = ApiService();

  Future<List<ChatSession>> getSessions() async {
    final res = await _api.get('/chat/sessions');
    return (res['sessions'] as List)
        .map((s) => ChatSession.fromJson(s))
        .toList();
  }

  Future<ChatSession> createSession({String? title}) async {
    final res = await _api.post('/chat/sessions', {
      if (title != null) 'title': title,
    });
    return ChatSession.fromJson(res['session']);
  }

  Future<ChatSession> updateSession(int id, {required String title}) async {
    final res = await _api.put('/chat/sessions/$id', {'title': title});
    return ChatSession.fromJson(res['session']);
  }

  Future<void> deleteSession(int id) async {
    await _api.delete('/chat/sessions/$id');
  }

  Future<List<ChatMessage>> getMessages(int sessionId) async {
    final res = await _api.get('/chat/sessions/$sessionId/messages');
    return (res['messages'] as List)
        .map((m) => ChatMessage.fromJson(m))
        .toList();
  }

  Future<Map<String, dynamic>> chatWithMoney(
    String message, {
    int? sessionId,
  }) async {
    final res = await _api.post('/ai/chat', {
      'message': message,
      if (sessionId != null) 'session_id': sessionId,
    });
    return res;
  }
}
