// lib/models/car_wash_model.dart
import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

class CarWash {
  final String id;
  final String name;
  final LatLng location;
  final String imageUrl;
  final double rating;
  final String? province;
  final String? city;
  final String? streetAddress;
  final String? streetNumber;
  final String? openingTime; // Formato "HH:mm"
  final String? closingTime; // Formato "HH:mm"
  final int? capacityPerHour;

  String get fullAddress {
    final parts = [streetAddress, streetNumber, city, province];
    return parts.where((p) => p != null && p.isNotEmpty).join(', ');
  }

  CarWash({
    required this.id,
    required this.name,
    required this.location,
    required this.imageUrl,
    required this.rating,
    this.province,
    this.city,
    this.streetAddress,
    this.streetNumber,
    this.openingTime,
    this.closingTime,
    this.capacityPerHour,
  });

  factory CarWash.fromJson(Map<String, dynamic> json) {
    final lat = (json['latitude'] as num? ?? 0.0).toDouble();
    final lon = (json['longitude'] as num? ?? 0.0).toDouble();
    return CarWash(
      id: json['id'] as String,
      name: json['name'] as String,
      location: LatLng(lat, lon),
      imageUrl: json['image_url'] as String,
      rating: (json['rating'] as num? ?? 0.0).toDouble(),
      province: json['province'] as String?,
      city: json['city'] as String?,
      streetAddress: json['street_address'] as String?,
      streetNumber: json['street_number'] as String?,
      openingTime: json['opening_time'] as String?,
      closingTime: json['closing_time'] as String?,
      capacityPerHour: json['capacity_per_hour'] as int?,
    );
  }

  TimeOfDay? get openingTimeOfDay {
    if (openingTime == null) return null;
    final parts = openingTime!.split(':');
    return TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
  }

  TimeOfDay? get closingTimeOfDay {
    if (closingTime == null) return null;
    final parts = closingTime!.split(':');
    return TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
  }
} 