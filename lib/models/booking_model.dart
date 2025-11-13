// lib/models/booking_model.dart

class Booking {
  final String id;
  final String userId;
  final String carWashId;
  final String serviceId;
  final DateTime bookingTime;
  final String status;
  final DateTime createdAt;

  final String? serviceName;
  final String? carWashName;

  Booking({
    required this.id,
    required this.userId,
    required this.carWashId,
    required this.serviceId,
    required this.bookingTime,
    required this.status,
    required this.createdAt,
    this.serviceName,
    this.carWashName,
  });

  factory Booking.fromJson(Map<String, dynamic> json) {
    return Booking(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      carWashId: json['car_wash_id'] as String,
      serviceId: json['service_id'] as String,
      bookingTime: DateTime.parse(json['booking_time'] as String),
      status: json['status'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
      serviceName: json['services']?['name'] as String?,
      carWashName: json['car_washes']?['name'] as String?,
    );
  }
}