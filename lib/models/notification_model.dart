class NotificationModel {
  final String id;
  final String userId;
  final String title;
  final String message;
  final DateTime date;

  NotificationModel({
    required this.id,
    required this.userId,
    required this.title,
    required this.message,
    required this.date,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'userId': userId,
    'title': title,
    'message': message,
    'date': date.toIso8601String(),
  };

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    try {
      return NotificationModel(
        id: json['id'] as String? ?? '',
        userId: json['userId'] as String? ?? '',
        title: json['title'] as String? ?? '',
        message: json['message'] as String? ?? '',
        date:
            DateTime.tryParse(json['date'] as String? ?? '') ?? DateTime.now(),
      );
    } catch (e) {
      throw FormatException('Failed to parse Notification: $e');
    }
  }

  void validate() {
    if (id.isEmpty) throw Exception('Notification ID cannot be empty');
    if (userId.isEmpty) throw Exception('User ID cannot be empty');
    if (title.isEmpty) throw Exception('Title cannot be empty');
    if (message.isEmpty) throw Exception('Message cannot be empty');
    if (date.isAfter(DateTime.now().add(const Duration(seconds: 1)))) {
      throw Exception('Date cannot be in the future');
    }
  }
}
