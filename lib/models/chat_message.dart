class ChatMessage {
  final String type;
  final String username;
  final String userId;
  final String text;
  final DateTime timestamp;
  final String? to;

  ChatMessage(
      {required this.type,
      this.username = '',
      this.userId = '',
      required this.text,
      required this.timestamp,
      this.to});

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    return ChatMessage(
      type: json['type'] ?? 'chat',
      username: json['username'] ?? 'System',
      userId: json['username'] ?? '',
      text: json['text'] ?? json['message'],
      timestamp:
          DateTime.parse(json['timestamp'] ?? DateTime.now().toIso8601String()),
      to: json['to'],
    );
  }

  bool get isPrivate => type == 'private_message';
  bool get isSystem => type == 'system';
}
