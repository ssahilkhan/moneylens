import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_tts/flutter_tts.dart';
import '../../config/theme.dart';
import '../../providers/chat_provider.dart';
import '../../models/chat_session.dart';
import '../../models/chat_message.dart';
import '../../widgets/ai_mascot.dart';

class AiChatScreen extends StatefulWidget {
  const AiChatScreen({super.key});

  @override
  State<AiChatScreen> createState() => _AiChatScreenState();
}

class _AiChatScreenState extends State<AiChatScreen> {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  final _focusNode = FocusNode();
  FlutterTts? _tts;
  bool _isSpeaking = false;

  final List<String> _suggestions = [
    'Where did my money go?',
    'Can I buy a laptop?',
    'How much can I save?',
    'What is my biggest spending?',
    'Am I spending too much on food?',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ChatProvider>().loadSessions();
    });
    _initTts();
  }

  Future<void> _initTts() async {
    try {
      _tts = FlutterTts();
      await _tts?.setLanguage('en-IN');
      await _tts?.setSpeechRate(0.5);
      await _tts?.setPitch(1.1);
      _tts?.setCompletionHandler(() {
        if (mounted) setState(() => _isSpeaking = false);
      });
      _tts?.setErrorHandler((_) {
        if (mounted) setState(() => _isSpeaking = false);
      });
    } catch (_) {}
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    _focusNode.dispose();
    _tts?.stop();
    super.dispose();
  }

  Future<void> _sendMessage(String text) async {
    if (text.trim().isEmpty) return;
    final chatProvider = context.read<ChatProvider>();
    if (chatProvider.currentSession == null) {
      await chatProvider.createSession();
    }
    _messageController.clear();
    await chatProvider.sendMessage(text.trim());
    _scrollToBottom();
    _focusNode.requestFocus();
  }

  Future<void> _startNewChat() async {
    final chatProvider = context.read<ChatProvider>();
    await chatProvider.createSession();
    _scrollToBottom();
  }

  Future<void> _handleSpeak(String text) async {
    if (_tts == null) return;
    if (_isSpeaking) {
      await _tts?.stop();
      setState(() => _isSpeaking = false);
      return;
    }
    if (text.isEmpty) return;
    setState(() => _isSpeaking = true);
    try {
      await _tts?.speak(text);
    } catch (_) {
      setState(() => _isSpeaking = false);
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _buildAppBar(),
      body: context.watch<ChatProvider>().currentSession == null
          ? _buildSessionList()
          : _buildChatView(),
    );
  }

  AppBar _buildAppBar() {
    final chatProvider = context.watch<ChatProvider>();
    final hasSession = chatProvider.currentSession != null;

    return AppBar(
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AiMascot(
            size: 32,
            isSpeaking: _isSpeaking,
            onTap: () => _handleSpeak(
              chatProvider.messages.isNotEmpty
                  ? chatProvider.messages.last.content
                  : '',
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'MoneyLens AI',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
              if (hasSession)
                Text(
                  chatProvider.currentSession!.title.length > 25
                      ? '${chatProvider.currentSession!.title.substring(0, 25)}...'
                      : chatProvider.currentSession!.title,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppTheme.textSecondary,
                  ),
                ),
            ],
          ),
        ],
      ),
      leading: hasSession
          ? IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: () {
                final cp = context.read<ChatProvider>();
                cp.selectSession(null);
              },
            )
          : null,
      actions: [
        if (hasSession)
          IconButton(
            icon: const Icon(Icons.speaker_notes_outlined),
            onPressed: _isSpeaking
                ? () => _handleSpeak('')
                : () => _handleSpeak(
                      chatProvider.messages.isNotEmpty
                          ? chatProvider.messages.last.content
                          : '',
                    ),
            tooltip: _isSpeaking ? 'Stop' : 'Read aloud',
          ),
        IconButton(
          icon: const Icon(Icons.add_comment_outlined),
          onPressed: _startNewChat,
          tooltip: 'New chat',
        ),
      ],
    );
  }

  Widget _buildSessionList() {
    final chatProvider = context.watch<ChatProvider>();

    return Column(
      children: [
        const SizedBox(height: 16),
        AiMascot(
          size: 100,
          isSpeaking: _isSpeaking,
          onTap: () {},
        ),
        const SizedBox(height: 8),
        const Text(
          'Your Financial Coach',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: AppTheme.textPrimary,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Ask anything about your money',
          style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
        ),
        const SizedBox(height: 24),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _startNewChat,
              icon: const Icon(Icons.add),
              label: const Text('New Chat'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.electricBlue,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 24),
        if (chatProvider.isLoadingSessions)
          const Padding(
            padding: EdgeInsets.all(32),
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        else if (chatProvider.sessions.isNotEmpty) ...[
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Icon(Icons.history, size: 16, color: AppTheme.textSecondary),
                SizedBox(width: 6),
                Text(
                  'Recent Chats',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppTheme.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: chatProvider.sessions.length,
              itemBuilder: (context, index) {
                final session = chatProvider.sessions[index];
                return _buildSessionTile(session);
              },
            ),
          ),
        ] else ...[
          const Spacer(),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: _suggestions.map((s) {
                return GestureDetector(
                  onTap: () async {
                    await _startNewChat();
                    _sendMessage(s);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(
                      color: AppTheme.cardLight,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                          color: Colors.white.withOpacity(0.05)),
                    ),
                    child: Text(
                      s,
                      style: const TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ],
    );
  }

  Widget _buildSessionTile(ChatSession session) {
    final dateStr = _formatDate(session.updatedAt);
    return Card(
      color: AppTheme.cardLight,
      margin: const EdgeInsets.symmetric(vertical: 3),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
        leading: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppTheme.electricBlue, AppTheme.purple],
            ),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(Icons.chat_rounded, color: Colors.white, size: 18),
        ),
        title: Text(
          session.title,
          style: const TextStyle(
            color: AppTheme.textPrimary,
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          dateStr,
          style: const TextStyle(
            color: AppTheme.textSecondary,
            fontSize: 11,
          ),
        ),
        trailing: IconButton(
          icon: const Icon(Icons.delete_outline,
              color: AppTheme.textMuted, size: 20),
          onPressed: () => _deleteSession(session),
        ),
        onTap: () {
          context.read<ChatProvider>().selectSession(session);
        },
      ),
    );
  }

  void _deleteSession(ChatSession session) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.cardDark,
        title: const Text('Delete Chat?',
            style: TextStyle(color: AppTheme.textPrimary)),
        content: const Text('This will delete all messages in this chat.',
            style: TextStyle(color: AppTheme.textSecondary)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              context.read<ChatProvider>().deleteSession(session.id);
            },
            child: const Text('Delete',
                style: TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );
  }

  Widget _buildChatView() {
    final chatProvider = context.watch<ChatProvider>();

    return Column(
      children: [
        Expanded(
          child: chatProvider.isLoadingMessages
              ? const Center(child: CircularProgressIndicator(strokeWidth: 2))
              : chatProvider.messages.isEmpty
                  ? _buildEmptyChat()
                  : ListView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.all(16),
                      itemCount: chatProvider.messages.length,
                      itemBuilder: (context, index) {
                        final msg = chatProvider.messages[index];
                        return _buildMessageBubble(msg);
                      },
                    ),
        ),
        if (chatProvider.isSending)
          const Padding(
            padding: EdgeInsets.only(bottom: 8),
            child: SizedBox(
              height: 16,
              width: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ),
        _buildInputBar(),
      ],
    );
  }

  Widget _buildEmptyChat() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AiMascot(size: 80, isSpeaking: _isSpeaking, onTap: () {}),
          const SizedBox(height: 16),
          const Text(
            'Ask me anything!',
            style: TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: _suggestions.take(3).map((s) {
                return GestureDetector(
                  onTap: () => _sendMessage(s),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(
                      color: AppTheme.cardLight,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                          color: Colors.white.withOpacity(0.05)),
                    ),
                    child: Text(
                      s,
                      style: const TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(ChatMessage msg) {
    final isUser = msg.role == 'user';
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!isUser) ...[
            AiMascot(
              size: 28,
              isSpeaking: _isSpeaking,
              onTap: () => _handleSpeak(msg.content),
            ),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: GestureDetector(
              onLongPress: isUser ? null : () => _handleSpeak(msg.content),
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: isUser
                      ? AppTheme.electricBlue.withOpacity(0.2)
                      : AppTheme.cardDark,
                  borderRadius: BorderRadius.circular(20).copyWith(
                    bottomRight: isUser ? const Radius.circular(4) : null,
                    bottomLeft: isUser ? null : const Radius.circular(4),
                  ),
                  border: isUser
                      ? Border.all(
                          color: AppTheme.electricBlue.withOpacity(0.3))
                      : null,
                ),
                child: Text(
                  msg.content,
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 14,
                    height: 1.4,
                  ),
                ),
              ),
            ),
          ),
          if (isUser) const SizedBox(width: 8),
        ],
      ),
    );
  }

  Widget _buildInputBar() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.cardDark,
        border: Border(
          top: BorderSide(color: Colors.white.withOpacity(0.05)),
        ),
      ),
      child: SafeArea(
        child: Row(
          children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: AppTheme.cardLight,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: TextField(
                  controller: _messageController,
                  focusNode: _focusNode,
                  style: const TextStyle(color: AppTheme.textPrimary),
                  decoration: const InputDecoration(
                    hintText: 'Ask about your money...',
                    hintStyle: TextStyle(color: AppTheme.textMuted),
                    border: InputBorder.none,
                    filled: false,
                  ),
                  onSubmitted: _sendMessage,
                ),
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: () => _sendMessage(_messageController.text),
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppTheme.electricBlue, AppTheme.purple],
                  ),
                  borderRadius: BorderRadius.circular(22),
                ),
                child: const Icon(Icons.send_rounded,
                    color: Colors.white, size: 20),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inHours < 1) return '${diff.inMinutes}m ago';
    if (diff.inDays < 1) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return '${date.day}/${date.month}/${date.year}';
  }
}
