class CoachMessage {
  const CoachMessage({
    required this.id,
    required this.role,
    required this.content,
    required this.createdAt,
  });

  final String id;
  final String role; // 'user' or 'assistant'
  final String content;
  final DateTime createdAt;

  bool get isUser => role == 'user';

  factory CoachMessage.fromMap(Map<String, dynamic> map, {String? id}) {
    return CoachMessage(
      id: id ?? (map['id'] as String? ?? ''),
      role: (map['role'] as String?) ?? 'assistant',
      content: (map['content'] as String?) ?? '',
      createdAt: DateTime.tryParse((map['createdAt'] as String?) ?? '') ??
          DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'role': role,
      'content': content,
      'createdAt': createdAt.toIso8601String(),
    };
  }
}
