// lib/models/service_model.dart
class Service {
  final String id;
  final String name;
  final String description;
  final double price;
  final int estimatedTime;
  final String carWashId;

  Service({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.estimatedTime,
    required this.carWashId,
  });

  factory Service.fromJson(Map<String, dynamic> json) {
    return Service(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String,
      price: (json['price'] as num).toDouble(),
      estimatedTime: json['estimated_time'] as int,
      carWashId: json['car_wash_id'] as String,
    );
  }
}