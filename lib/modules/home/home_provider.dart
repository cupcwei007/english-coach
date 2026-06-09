import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/network/api_endpoints.dart';
import '../../core/network/web_socket_client.dart';
import '../../core/storage/secure_storage.dart';
import '../../models/message.dart';
import '../auth/auth_provider.dart';

class ConversationState {
  final List<Message> messages;
  final bool isConnected;
  final bool isAssistantTyping;
  final String typingBuffer;
  final String? conversationId;

  const ConversationState({
    this.messages = const [],
    this.isConnected = false,
    this.isAssistantTyping = false,
    this.typingBuffer = '',
    this.conversationId,
  });

  ConversationState copyWith({
    List<Message>? messages,
    bool? isConnected,
    bool? isAssistantTyping,
    String? typingBuffer,
    String? conversationId,
  }) {
    return ConversationState(
      messages: messages ?? this.messages,
      isConnected: isConnected ?? this.isConnected,
      isAssistantTyping: isAssistantTyping ?? this.isAssistantTyping,
      typingBuffer: typingBuffer ?? this.typingBuffer,
      conversationId: conversationId ?? this.conversationId,
    );
  }
}

class ConversationNotifier extends StateNotifier<ConversationState> {
  final WebSocketClient _wsClient = WebSocketClient();
  final SecureStorage _secureStorage;
  StreamSubscription? _messageSubscription;

  ConversationNotifier({required SecureStorage secureStorage})
      : _secureStorage = secureStorage,
        super(const ConversationState()) {
    _messageSubscription = _wsClient.messages.listen(_handleMessage);
  }

  Future<void> connectToConversation(String conversationId) async {
    state = state.copyWith(conversationId: conversationId);
    try {
      final token = await _secureStorage.getAccessToken();
      await _wsClient.connect(
        ApiEndpoints.wsConversation(conversationId),
        token: token,
      );
      state = state.copyWith(isConnected: true);
    } catch (e) {
      state = state.copyWith(isConnected: false);
    }
  }

  void sendMessage(String content) {
    if (!state.isConnected) return;

    final userMessage = Message(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      conversationId: state.conversationId ?? '',
      role: MessageRole.user,
      content: content,
      createdAt: DateTime.now(),
    );

    state = state.copyWith(
      messages: [...state.messages, userMessage],
      isAssistantTyping: true,
      typingBuffer: '',
    );

    _wsClient.send({
      'type': 'user_message',
      'content': content,
    });
  }

  void _handleMessage(Map<String, dynamic> data) {
    final type = data['type'] as String?;

    switch (type) {
      case 'assistant_chunk':
        state = state.copyWith(
          typingBuffer: state.typingBuffer + (data['content'] as String),
        );
        break;
      case 'assistant_done':
        final assistantMessage = Message(
          id: data['messageId'] as String,
          conversationId: state.conversationId ?? '',
          role: MessageRole.assistant,
          content: state.typingBuffer,
          createdAt: DateTime.now(),
        );
        state = state.copyWith(
          messages: [...state.messages, assistantMessage],
          isAssistantTyping: false,
          typingBuffer: '',
        );
        break;
      case 'error':
        state = state.copyWith(isAssistantTyping: false, typingBuffer: '');
        break;
    }
  }

  Future<void> clearConversation() async {
    await _wsClient.disconnect();
    state = const ConversationState();
    await connectToConversation('new');
  }

  @override
  void dispose() {
    _messageSubscription?.cancel();
    _wsClient.dispose();
    super.dispose();
  }
}

final conversationProvider =
    StateNotifierProvider<ConversationNotifier, ConversationState>((ref) {
  final secureStorage = ref.watch(secureStorageProvider);
  return ConversationNotifier(secureStorage: secureStorage);
});
