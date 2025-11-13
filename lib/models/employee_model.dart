// lib/models/employee_model.dart
class Employee {
  final String id;
  final String name;
  final String email;
  final String role;
  final DateTime createdAt;
  final String carWashId;

  Employee({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    required this.createdAt,
    required this.carWashId,
  });

  factory Employee.fromJson(Map<String, dynamic> json) {
    return Employee(
      id: json['id'] as String,
      name: json['name'] as String,
      email: json['email'] as String,
      role: json['role'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
      carWashId: json['car_wash_id'] as String,
    );
  }
}