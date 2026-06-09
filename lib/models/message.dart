enum MessageRole {
  system,
  user,
  assistant;

  String get value {
    switch (this) {
      case MessageRole.system:
        return 'SYSTEM';
      case MessageRole.user:
        return 'USER';
      case MessageRole.assistant:
        return 'ASSISTANT';
    }
  }

  static MessageRole fromValue(String value) {
    switch (value) {
      case 'SYSTEM':
        return MessageRole.system;
      case 'USER':
        return MessageRole.user;
      case 'ASSISTANT':
        return MessageRole.assistant;
      default:
        return MessageRole.user;
    }
  }
}

class Message {
  final String id;
  final String conversationId;
  final MessageRole role;
  final String content;
  final String? audioUrl;
  final DateTime createdAt;

  const Message({
    required this.id,
    required this.conversationId,
    required this.role,
    required this.content,
    this.audioUrl,
    required this.createdAt,
  });

  factory Message.fromJson(Map<String, dynamic> json) {
    return Message(
      id: json['id'] as String,
      conversationId: json['conversationId'] as String,
      role: MessageRole.fromValue(json['role'] as String),
      content: json['content'] as String,
      audioUrl: json['audioUrl'] as String?,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }

  bool get isUser => role == MessageRole.user;
  bool get isAssistant => role == MessageRole.assistant;
}
