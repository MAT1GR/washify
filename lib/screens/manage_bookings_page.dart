// lib/screens/manage_bookings_page.dart

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:washify_app/models/booking_model.dart';
import 'package:washify_app/models/car_wash_model.dart';
// Necesitarás añadir 'intl' a tu pubspec.yaml

class ManageBookingsPage extends StatefulWidget {
  final CarWash carWash;
  const ManageBookingsPage({super.key, required this.carWash});

  @override
  State<ManageBookingsPage> createState() => _ManageBookingsPageState();
}

class _ManageBookingsPageState extends State<ManageBookingsPage> {
  final _supabase = Supabase.instance.client;
  late Future<List<Booking>> _bookingsFuture;

  @override
  void initState() {
    super.initState();
    _bookingsFuture = _getBookings();
  }

  Future<List<Booking>> _getBookings() async {
    try {
      // Hacemos un "join" para obtener también el nombre del servicio
      final response = await _supabase
          .from('bookings')
          .select('*, services(name)')
          .eq('car_wash_id', widget.carWash.id)
          .order('booking_time', ascending: true);
      return response.map((json) => Booking.fromJson(json)).toList();
    } catch (e) {
      debugPrint('Error fetching bookings for manager: $e');
      throw Exception('No se pudieron cargar las reservas');
    }
  }
  
  void _refreshBookings() {
    setState(() {
      _bookingsFuture = _getBookings();
    });
  }

  Future<void> _updateBookingStatus(String bookingId, String newStatus) async {
    try {
      await _supabase
          .from('bookings')
          .update({'status': newStatus})
          .eq('id', bookingId);
      _refreshBookings();
    } catch (e) {
      if(mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: const Text('Error al actualizar la reserva'), backgroundColor: Theme.of(context).colorScheme.error),
        );
      }
    }
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Reservas del Lavadero')),
      body: FutureBuilder<List<Booking>>(
        future: _bookingsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          final bookings = snapshot.data ?? [];
          if (bookings.isEmpty) {
            return const Center(child: Text('No hay reservas para mostrar.'));
          }

          return ListView.builder(
            itemCount: bookings.length,
            itemBuilder: (context, index) {
              final booking = bookings[index];
              final formattedDate = DateFormat('dd/MM/yyyy, HH:mm').format(booking.bookingTime.toLocal());

              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                child: ListTile(
                  title: Text(booking.serviceName ?? 'Servicio no encontrado', style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text('Fecha: $formattedDate\nEstado: ${booking.status}'),
                  trailing: PopupMenuButton<String>(
                    onSelected: (value) => _updateBookingStatus(booking.id, value),
                    itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
                      const PopupMenuItem<String>(value: 'confirmado', child: Text('Confirmar')),
                      const PopupMenuItem<String>(value: 'completado', child: Text('Completar')),
                      const PopupMenuItem<String>(value: 'cancelado', child: Text('Cancelar')),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class DateFormat {
  DateFormat(String s);
  
  format(DateTime local) {}
}