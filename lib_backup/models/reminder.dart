class Reminder {
  final int    id;
  final String task;
  final String? date;
  final String? time;
  final String priority;
  final int    completed;

  const Reminder({
    required this.id,
    required this.task,
    this.date,
    this.time,
    this.priority = 'normal',
    this.completed = 0,
  });

  bool get isDone => completed == 1;

  factory Reminder.fromJson(Map<String, dynamic> j) => Reminder(
    id:        j['id'],
    task:      j['task'],
    date:      j['date'],
    time:      j['time'],
    priority:  j['priority'] ?? 'normal',
    completed: j['completed'] ?? 0,
  );
}

class ChatMessage {
  final String role;    // 'user' or 'assistant'
  final String content;
  final DateTime timestamp;

  ChatMessage({required this.role, required this.content, DateTime? timestamp})
      : timestamp = timestamp ?? DateTime.now();

  bool get isUser => role == 'user';
}
