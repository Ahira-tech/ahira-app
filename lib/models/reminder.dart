class Reminder {
  final int id;
  final String task;
  final String? date;
  final String? time;
  final String priority;
  final int completed;

  const Reminder({
    required this.id,
    required this.task,
    this.date,
    this.time,
    this.priority = 'normal',
    this.completed = 0,
  });

  bool get isDone => completed == 1;

  factory Reminder.fromJson(Map<String, dynamic> json) => Reminder(
        id: json['id'] is int
            ? json['id'] as int
            : int.tryParse(json['id']?.toString() ?? '') ?? 0,
        task: json['task']?.toString() ?? '',
        date: json['date']?.toString(),
        time: json['time']?.toString(),
        priority: json['priority']?.toString() ?? 'normal',
        completed: json['completed'] is int
            ? json['completed'] as int
            : int.tryParse(json['completed']?.toString() ?? '') ?? 0,
      );

  Reminder copyWith({
    int? id,
    String? task,
    String? date,
    String? time,
    String? priority,
    int? completed,
  }) {
    return Reminder(
      id: id ?? this.id,
      task: task ?? this.task,
      date: date ?? this.date,
      time: time ?? this.time,
      priority: priority ?? this.priority,
      completed: completed ?? this.completed,
    );
  }
}

class ChatMessage {
  final String role;
  final String content;
  final DateTime timestamp;

  ChatMessage({
    required this.role,
    required this.content,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();

  bool get isUser => role == 'user';

  Map<String, dynamic> toJson() => {
        'role': role,
        'content': content,
        'timestamp': timestamp.toIso8601String(),
      };

  factory ChatMessage.fromJson(Map<String, dynamic> json) => ChatMessage(
        role: json['role'] as String? ?? 'assistant',
        content: json['content'] as String? ?? '',
        timestamp: DateTime.tryParse(json['timestamp'] as String? ?? ''),
      );
}
