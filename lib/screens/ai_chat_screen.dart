import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../services/ai_service.dart';
import 'api_key_screen.dart';

class AiChatScreen extends StatefulWidget {
  const AiChatScreen({super.key});

  @override
  State<AiChatScreen> createState() => _AiChatScreenState();
}

class _AiChatScreenState extends State<AiChatScreen> {
  final _ctrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  final List<_Msg> _messages = [];
  final List<Map<String, dynamic>> _history = [];
  bool _loading = false;
  String? _apiKey;

  static const _suggestions = [
    'Which rooms are free this weekend?',
    'What is the total revenue today?',
    'List all active bookings',
    'Which guests have food orders?',
  ];

  @override
  void initState() {
    super.initState();
    _loadKey();
  }

  Future<void> _loadKey() async {
    final key = await AiService.getApiKey();
    setState(() => _apiKey = key);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _send(String text) async {
    final msg = text.trim();
    if (msg.isEmpty || _loading || _apiKey == null) return;
    _ctrl.clear();

    setState(() {
      _messages.add(_Msg(text: msg, isUser: true));
      _loading = true;
    });
    _scrollToBottom();

    try {
      final provider = context.read<AppProvider>();
      final reply = await AiService.chat(
        userMessage: msg,
        provider: provider,
        history: List.from(_history),
        apiKey: _apiKey!,
      );
      _history.add({'role': 'user', 'content': msg});
      _history.add({'role': 'assistant', 'content': reply});
      setState(() {
        _messages.add(_Msg(text: reply, isUser: false));
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _messages.add(_Msg(text: 'Error: $e', isUser: false, isError: true));
        _loading = false;
      });
    }
    _scrollToBottom();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('AI Front Desk'),
        backgroundColor: const Color(0xFF4A148C),
        foregroundColor: Colors.white,
        actions: [
          if (_messages.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.clear_all),
              tooltip: 'Clear chat',
              onPressed: () => setState(() {
                _messages.clear();
                _history.clear();
              }),
            ),
          IconButton(
            icon: const Icon(Icons.key),
            tooltip: 'API Key',
            onPressed: () async {
              final result = await Navigator.push<bool>(
                context,
                MaterialPageRoute(builder: (_) => const ApiKeyScreen()),
              );
              if (result == true) await _loadKey();
            },
          ),
        ],
      ),
      body: _apiKey == null ? _KeyGate() : _ChatBody(
        messages: _messages,
        loading: _loading,
        ctrl: _ctrl,
        scrollCtrl: _scrollCtrl,
        suggestions: _suggestions,
        onSend: _send,
        showSuggestions: _messages.isEmpty,
      ),
    );
  }
}

class _KeyGate extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.auto_awesome, size: 64, color: Color(0xFF4A148C)),
            const SizedBox(height: 16),
            const Text('AI Front Desk',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text(
              'Add your Anthropic API key to start asking questions in plain language.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey[600]),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () async {
                final result = await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(builder: (_) => const ApiKeyScreen()),
                );
                if (result == true && context.mounted) {
                  (context.findAncestorStateOfType<_AiChatScreenState>())
                      ?._loadKey();
                }
              },
              icon: const Icon(Icons.key),
              label: const Text('Add API Key'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF4A148C),
                foregroundColor: Colors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChatBody extends StatelessWidget {
  final List<_Msg> messages;
  final bool loading;
  final TextEditingController ctrl;
  final ScrollController scrollCtrl;
  final List<String> suggestions;
  final bool showSuggestions;
  final Future<void> Function(String) onSend;

  const _ChatBody({
    required this.messages,
    required this.loading,
    required this.ctrl,
    required this.scrollCtrl,
    required this.suggestions,
    required this.showSuggestions,
    required this.onSend,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: ListView(
            controller: scrollCtrl,
            padding: const EdgeInsets.all(12),
            children: [
              if (showSuggestions) ...[
                const Padding(
                  padding: EdgeInsets.only(bottom: 8),
                  child: Text('Ask me anything:',
                      style: TextStyle(color: Colors.grey)),
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: suggestions
                      .map((s) => ActionChip(
                            label: Text(s, style: const TextStyle(fontSize: 12)),
                            onPressed: () => onSend(s),
                          ))
                      .toList(),
                ),
                const SizedBox(height: 16),
              ],
              ...messages.map((m) => _Bubble(msg: m)),
              if (loading) const _TypingIndicator(),
            ],
          ),
        ),
        _InputBar(ctrl: ctrl, loading: loading, onSend: onSend),
      ],
    );
  }
}

class _Bubble extends StatelessWidget {
  final _Msg msg;

  const _Bubble({required this.msg});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: msg.isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        constraints:
            BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.78),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: msg.isError
              ? Colors.red[50]
              : msg.isUser
                  ? const Color(0xFF4A148C)
                  : Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(msg.isUser ? 16 : 4),
            bottomRight: Radius.circular(msg.isUser ? 4 : 16),
          ),
          boxShadow: [
            BoxShadow(
                color: Colors.black12,
                blurRadius: 4,
                offset: const Offset(0, 2))
          ],
        ),
        child: Text(
          msg.text,
          style: TextStyle(
            color: msg.isError
                ? Colors.red[800]
                : msg.isUser
                    ? Colors.white
                    : Colors.black87,
          ),
        ),
      ),
    );
  }
}

class _TypingIndicator extends StatelessWidget {
  const _TypingIndicator();

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: const [
            BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 2))
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _Dot(delay: 0),
            const SizedBox(width: 4),
            _Dot(delay: 150),
            const SizedBox(width: 4),
            _Dot(delay: 300),
          ],
        ),
      ),
    );
  }
}

class _Dot extends StatefulWidget {
  final int delay;
  const _Dot({required this.delay});

  @override
  State<_Dot> createState() => _DotState();
}

class _DotState extends State<_Dot> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 600))
      ..repeat(reverse: true);
    _anim = Tween<double>(begin: 0.3, end: 1).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut),
    );
    Future.delayed(Duration(milliseconds: widget.delay), () {
      if (mounted) _ctrl.forward();
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _anim,
      child: Container(
        width: 8,
        height: 8,
        decoration: const BoxDecoration(
            color: Color(0xFF4A148C), shape: BoxShape.circle),
      ),
    );
  }
}

class _InputBar extends StatelessWidget {
  final TextEditingController ctrl;
  final bool loading;
  final Future<void> Function(String) onSend;

  const _InputBar(
      {required this.ctrl, required this.loading, required this.onSend});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 8, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
              color: Colors.black12, blurRadius: 8, offset: const Offset(0, -2))
        ],
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: ctrl,
                maxLines: null,
                textInputAction: TextInputAction.send,
                onSubmitted: onSend,
                decoration: InputDecoration(
                  hintText: 'Ask about rooms, bookings, revenue...',
                  filled: true,
                  fillColor: const Color(0xFFF5F5F5),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton(
              onPressed: loading ? null : () => onSend(ctrl.text),
              icon: loading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.send),
              style: IconButton.styleFrom(
                backgroundColor: const Color(0xFF4A148C),
                foregroundColor: Colors.white,
                disabledBackgroundColor: Colors.grey[300],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Msg {
  final String text;
  final bool isUser;
  final bool isError;

  const _Msg({required this.text, required this.isUser, this.isError = false});
}
