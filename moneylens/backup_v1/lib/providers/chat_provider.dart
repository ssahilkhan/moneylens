import 'package:flutter/material.dart';
import '../models/chat_session.dart';
import '../models/chat_message.dart';
import '../services/chat_service.dart';

class ChatProvider extends ChangeNotifier {
  final ChatService _chatService = ChatService();

  List<ChatSession> _sessions = [];
  ChatSession? _currentSession;
  List<ChatMessage> _messages = [];
  bool _isLoadingSessions = false;
  bool _isLoadingMessages = false;
  bool _isSending = false;

  List<ChatSession> get sessions => _sessions;
  ChatSession? get currentSession => _currentSession;
  List<ChatMessage> get messages => _messages;
  bool get isLoadingSessions => _isLoadingSessions;
  bool get isLoadingMessages => _isLoadingMessages;
  bool get isSending => _isSending;

  Future<void> loadSessions() async {
    _isLoadingSessions = true;
    notifyListeners();
    try {
      _sessions = await _chatService.getSessions();
    } catch (_) {
      _sessions = [];
    }
    _isLoadingSessions = false;
    notifyListeners();
  }

  Future<void> loadMessages(int sessionId) async {
    _isLoadingMessages = true;
    _messages = [];
    notifyListeners();
    try {
      _messages = await _chatService.getMessages(sessionId);
    } catch (_) {
      _messages = [];
    }
    _isLoadingMessages = false;
    notifyListeners();
  }

  Future<ChatSession?> createSession({String? title}) async {
    try {
      final session = await _chatService.createSession(title: title);
      _sessions.insert(0, session);
      await selectSession(session);
      notifyListeners();
      return session;
    } catch (_) {
      return null;
    }
  }

  Future<void> selectSession(ChatSession? session) async {
    _currentSession = session;
    if (session == null) {
      _messages = [];
      notifyListeners();
      return;
    }
    notifyListeners();
    await loadMessages(session.id);
  }

  Future<void> deleteSession(int id) async {
    try {
      await _chatService.deleteSession(id);
      _sessions.removeWhere((s) => s.id == id);
      if (_currentSession?.id == id) {
        _currentSession = null;
        _messages = [];
      }
      notifyListeners();
    } catch (_) {}
  }

  Future<String?> sendMessage(String message) async {
    if (_currentSession == null) return null;
    _isSending = true;
    notifyListeners();
    try {
      final res = await _chatService.chatWithMoney(
        message,
        sessionId: _currentSession!.id,
      );
      await loadMessages(_currentSession!.id);
      await loadSessions();
      _isSending = false;
      notifyListeners();
      return res['reply'] as String?;
    } catch (_) {
      _isSending = false;
      notifyListeners();
      return null;
    }
  }
}
