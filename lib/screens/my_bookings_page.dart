// lib/screens/my_bookings_page.dart

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:washify_app/models/booking_model.dart';
import 'package:intl/intl.dart';

class MyBookingsPage extends StatefulWidget {
  const MyBookingsPage({super.key});

  @override
  State<MyBookingsPage> createState() => _MyBookingsPageState();
}

class _MyBookingsPageState extends State<MyBookingsPage> {
  final _supabase = Supabase.instance.client;
  late Future<List<Booking>> _myBookingsFuture;

  @override
  void initState() {
    super.initState();
    _myBookingsFuture = _getMyBookings();
  }

  Future<List<Booking>> _getMyBookings() async {
    final user = _supabase.auth.currentUser;
    if (user == null) return [];

    try {
      // Hacemos un "join" para obtener el nombre del servicio y del lavadero
      final response = await _supabase
          .from('bookings')
          .select('*, services(name), car_washes(name)')
          .eq('user_id', user.id)
          .order('booking_time', ascending: false);
      return response.map((json) => Booking.fromJson(json)).toList();
    } catch (e) {
      debugPrint('Error fetching my bookings: $e');
      throw Exception('No se pudieron cargar tus reservas');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mis Reservas')),
      body: FutureBuilder<List<Booking>>(
        future: _myBookingsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          final bookings = snapshot.data ?? [];
          if (bookings.isEmpty) {
            return const Center(child: Text('Aún no has realizado ninguna reserva.'));
          }

          return ListView.builder(
            itemCount: bookings.length,
            itemBuilder: (context, index) {
              final booking = bookings[index];
              final formattedDate = DateFormat('dd/MM/yyyy, HH:mm').format(booking.bookingTime.toLocal());

              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                child: ListTile(
                  title: Text(booking.carWashName ?? 'Lavadero', style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text('Servicio: ${booking.serviceName}\nFecha: $formattedDate'),
                  trailing: Chip(
                    label: Text(booking.status),
                    backgroundColor: _getStatusColor(booking.status),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'confirmado':
        return Colors.blue.shade100;
      case 'completado':
        return Colors.green.shade100;
      case 'cancelado':
        return Colors.red.shade100;
      default:
        return Colors.grey.shade300;
    }
  }
}