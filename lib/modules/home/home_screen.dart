import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../services/speech_service.dart';
import '../../services/tts_service.dart';
import 'home_provider.dart';
import 'widgets/chat_bubble.dart';
import 'widgets/voice_input_button.dart';

final speechServiceProvider = Provider<SpeechService>((ref) {
  return SpeechService();
});

final ttsServiceProvider = Provider<TtsService>((ref) {
  return TtsService();
});

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final _textController = TextEditingController();
  final _scrollController = ScrollController();
  final _chatFocusNode = FocusNode();
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    _initializeServices();
  }

  Future<void> _initializeServices() async {
    if (_initialized) return;
    _initialized = true;

    final speechService = ref.read(speechServiceProvider);
    final ttsService = ref.read(ttsServiceProvider);
    final conversationNotifier = ref.read(conversationProvider.notifier);

    await speechService.initialize();
    await ttsService.initialize();

    await conversationNotifier.connectToConversation('new');

    speechService.onResult.listen((text) {
      if (text.isNotEmpty && mounted) {
        conversationNotifier.sendMessage(text);
        _scrollToBottom();
      }
    });

    setState(() {});
  }

  @override
  void dispose() {
    _textController.dispose();
    _scrollController.dispose();
    _chatFocusNode.dispose();
    super.dispose();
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

  void _handleSendText() {
    final text = _textController.text.trim();
    if (text.isEmpty) return;

    ref.read(conversationProvider.notifier).sendMessage(text);
    _textController.clear();
    _chatFocusNode.unfocus();
    _scrollToBottom();
  }

  void _handleVoiceInput() {
    final speechService = ref.read(speechServiceProvider);
    if (speechService.isListening) {
      speechService.stopListening();
    } else {
      speechService.startListening();
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final conversationState = ref.watch(conversationProvider);
    final speechService = ref.watch(speechServiceProvider);

    return GestureDetector(
      onTap: () => _chatFocusNode.unfocus(),
      child: Scaffold(
        appBar: AppBar(
          title: const Text('AI Conversation'),
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh_rounded, size: 22),
              tooltip: 'New Conversation',
              onPressed: () async {
                await ref.read(conversationProvider.notifier).clearConversation();
              },
            ),
          ],
        ),
        body: Column(
          children: [
            Expanded(
              child: conversationState.messages.isEmpty &&
                      !conversationState.isAssistantTyping
                  ? _buildWelcomeMessage()
                  : _buildMessageList(conversationState),
            ),
            _buildInputBar(conversationState, speechService),
          ],
        ),
      ),
    );
  }

  Widget _buildWelcomeMessage() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: const Color(0xFF50C878).withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Icon(
                Icons.smart_toy_rounded,
                size: 36,
                color: Color(0xFF50C878),
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Start Practicing English',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: Color(0xFF1A1A2E),
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Tap the microphone and speak in English.\nYour AI coach will respond and help you improve.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: Color(0xFF9E9E9E),
                height: 1.6,
              ),
            ),
            const SizedBox(height: 32),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _buildSuggestionChip('Tell me about yourself'),
                _buildSuggestionChip('How to prepare for a meeting?'),
                _buildSuggestionChip('Practice a job interview'),
                _buildSuggestionChip('Daily office conversation'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSuggestionChip(String text) {
    return GestureDetector(
      onTap: () {
        ref.read(conversationProvider.notifier).sendMessage(text);
        _scrollToBottom();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFE0E0E0)),
        ),
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 13,
            color: Color(0xFF666666),
          ),
        ),
      ),
    );
  }

  Widget _buildMessageList(ConversationState state) {
    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.only(top: 12, bottom: 8),
      itemCount: state.messages.length + (state.isAssistantTyping ? 1 : 0),
      itemBuilder: (context, index) {
        if (index < state.messages.length) {
          return ChatBubble(message: state.messages[index]);
        }
        return _buildTypingIndicator(state.typingBuffer);
      },
    );
  }

  Widget _buildTypingIndicator(String buffer) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: const Color(0xFF50C878).withOpacity(0.15),
            child: const Icon(
              Icons.smart_toy_rounded,
              size: 18,
              color: Color(0xFF50C878),
            ),
          ),
          const SizedBox(width: 10),
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(18),
                  topRight: Radius.circular(18),
                  bottomRight: Radius.circular(18),
                  bottomLeft: Radius.circular(4),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.04),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: buffer.isEmpty
                  ? Row(
                      children: [
                        _buildDot(0),
                        const SizedBox(width: 4),
                        _buildDot(1),
                        const SizedBox(width: 4),
                        _buildDot(2),
                      ],
                    )
                  : Text(
                      buffer,
                      style: const TextStyle(
                        color: Color(0xFF333333),
                        fontSize: 15,
                        height: 1.4,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDot(int index) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.3, end: 1.0),
      duration: const Duration(milliseconds: 600),
      curve: Curves.easeInOut,
      builder: (context, value, child) {
        return Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0xFFBDBDBD).withOpacity(value),
          ),
        );
      },
    );
  }

  Widget _buildInputBar(
    ConversationState state,
    SpeechService speechService,
  ) {
    final isListening = speechService.isListening;

    return Container(
      padding: EdgeInsets.only(
        left: 16,
        right: 8,
        top: 10,
        bottom: MediaQuery.of(context).padding.bottom + 10,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFFF5F5F5),
                borderRadius: BorderRadius.circular(26),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _textController,
                      focusNode: _chatFocusNode,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _handleSendText(),
                      style: const TextStyle(fontSize: 15),
                      decoration: InputDecoration(
                        hintText: isListening
                            ? 'Listening...'
                            : 'Type or speak in English...',
                        hintStyle: TextStyle(
                          color: isListening
                              ? const Color(0xFFE74C3C)
                              : const Color(0xFFBDBDBD),
                          fontSize: 14,
                        ),
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.only(
                          left: 20,
                          right: 8,
                          top: 12,
                          bottom: 12,
                        ),
                      ),
                    ),
                  ),
                  if (_textController.text.isNotEmpty)
                    IconButton(
                      icon: Icon(
                        Icons.send_rounded,
                        color: Theme.of(context).colorScheme.primary,
                        size: 22,
                      ),
                      onPressed: _handleSendText,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 40,
                        minHeight: 40,
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          VoiceInputButton(
            isListening: isListening,
            onPressed: _handleVoiceInput,
          ),
        ],
      ),
    );
  }
}
