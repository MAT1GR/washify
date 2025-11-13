// lib/screens/manage_bookings_page.dart

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:washify_app/models/booking_model.dart';
import 'package:washify_app/models/car_wash_model.dart';

class ManageBookingsPage extends StatefulWidget {
  final CarWash carWash;
  const ManageBookingsPage({super.key, required this.carWash});

  @override
  State<ManageBookingsPage> createState() => _ManageBookingsPageState();
}

class _ManageBookingsPageState extends State<ManageBookingsPage>
    with SingleTickerProviderStateMixin {
  final _supabase = Supabase.instance.client;
  late TabController _tabController;
  late Future<List<Booking>> _bookingsFuture;

  final List<String> _tabs = ['Pendiente', 'Confirmado', 'En Proceso', 'Completado'];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _tabs.length, vsync: this);
    _bookingsFuture = _getBookings();
  }

  Future<List<Booking>> _getBookings() async {
    try {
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
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: const Text('Error al actualizar la reserva'),
              backgroundColor: Theme.of(context).colorScheme.error),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gestionar Reservas'),
        bottom: TabBar(
          controller: _tabController,
          tabs: _tabs.map((String title) => Tab(text: title)).toList(),
        ),
      ),
      body: FutureBuilder<List<Booking>>(
        future: _bookingsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          final allBookings = snapshot.data ?? [];
          return TabBarView(
            controller: _tabController,
            children: _tabs.map((tabTitle) {
              final filteredBookings = allBookings
                  .where((b) => b.status.toLowerCase() == tabTitle.toLowerCase())
                  .toList();
              if (filteredBookings.isEmpty) {
                return Center(child: Text('No hay reservas con estado "$tabTitle".'));
              }
              return _buildBookingsList(filteredBookings);
            }).toList(),
          );
        },
      ),
    );
  }

  ListView _buildBookingsList(List<Booking> bookings) {
    return ListView.builder(
      itemCount: bookings.length,
      itemBuilder: (context, index) {
        final booking = bookings[index];
        final formattedDate =
            DateFormat('dd/MM/yyyy, HH:mm').format(booking.bookingTime.toLocal());

        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: ListTile(
            title: Text(booking.serviceName ?? 'Servicio no encontrado',
                style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text('Fecha: $formattedDate'),
            trailing: PopupMenuButton<String>(
              onSelected: (value) => _updateBookingStatus(booking.id, value),
              itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
                const PopupMenuItem<String>(
                    value: 'confirmado', child: Text('Confirmar')),
                const PopupMenuItem<String>(
                    value: 'en_proceso', child: Text('Poner en Proceso')),
                const PopupMenuItem<String>(
                    value: 'completado', child: Text('Completar')),
                const PopupMenuItem<String>(
                    value: 'cancelado', child: Text('Cancelar')),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }
}