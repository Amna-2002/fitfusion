enum SubscriptionStatus { active, expired }

class Subscription {
  final String id;
  final String name;
  final double price;
  final String duration;
  final SubscriptionStatus status;
  final DateTime expiryDate;
  final String userId;
  final String? gymId;

  Subscription({
    required this.id,
    required this.name,
    required this.price,
    required this.duration,
    required this.status,
    required this.expiryDate,
    required this.userId,
    this.gymId,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'price': price,
    'duration': duration,
    'status': status.toString().split('.').last,
    'expiryDate': expiryDate.toIso8601String(),
    'userId': userId,
    if (gymId != null) 'gymId': gymId,
  };

  factory Subscription.fromJson(Map<String, dynamic> json) => Subscription(
    id: json['id'],
    name: json['name'],
    price: json['price'],
    duration: json['duration'],
    status: SubscriptionStatus.values.firstWhere(
      (e) => e.toString().split('.').last == json['status'],
    ),
    expiryDate: DateTime.parse(json['expiryDate']),
    userId: json['userId'],
    gymId: json['gymId'],
  );
}
