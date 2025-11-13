// lib/screens/car_wash_details_page.dart

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:washify_app/models/car_wash_model.dart';
import 'package:washify_app/models/service_model.dart';
import 'package:washify_app/widgets/custom_button.dart';
import 'package:intl/intl.dart';

class CarWashDetailsPage extends StatefulWidget {
  final CarWash carWash;
  const CarWashDetailsPage({super.key, required this.carWash});

  @override
  State<CarWashDetailsPage> createState() => _CarWashDetailsPageState();
}

class _CarWashDetailsPageState extends State<CarWashDetailsPage> {
  late Future<List<Service>> _servicesFuture;
  final _supabase = Supabase.instance.client;

  @override
  void initState() {
    super.initState();
    _servicesFuture = _getServices();
  }

  Future<List<Service>> _getServices() async {
    try {
      final response = await _supabase
          .from('services')
          .select()
          .eq('car_wash_id', widget.carWash.id);
      return response.map((json) => Service.fromJson(json)).toList();
    } catch (e) {
      debugPrint('Error fetching services for details page: $e');
      throw Exception('No se pudieron cargar los servicios');
    }
  }

  Future<String?> _validateBooking(DateTime bookingTime) async {
    // 1. Validar horario de atención
    final openingTime = widget.carWash.openingTimeOfDay;
    final closingTime = widget.carWash.closingTimeOfDay;
    final capacity = widget.carWash.capacityPerHour;

    if (openingTime == null || closingTime == null || capacity == null) {
      return 'Este lavadero no ha configurado sus horarios o capacidad.';
    }

    final timeOfDay = TimeOfDay.fromDateTime(bookingTime);
    final datePart = DateTime(bookingTime.year, bookingTime.month, bookingTime.day);
    final openingDateTime = datePart.add(Duration(hours: openingTime.hour, minutes: openingTime.minute));
    final closingDateTime = datePart.add(Duration(hours: closingTime.hour, minutes: closingTime.minute));
    final bookingTimeDateTime = datePart.add(Duration(hours: timeOfDay.hour, minutes: timeOfDay.minute));

    if (bookingTimeDateTime.isBefore(openingDateTime) || bookingTimeDateTime.isAfter(closingDateTime)) {
      return 'El horario seleccionado está fuera del horario de atención.';
    }

    // 2. Validar capacidad
    final startOfHour = DateTime(bookingTime.year, bookingTime.month, bookingTime.day, bookingTime.hour);
    final endOfHour = startOfHour.add(const Duration(hours: 1));

    try {
      final response = await _supabase
          .from('bookings')
          .select()
          .eq('car_wash_id', widget.carWash.id)
          .gte('booking_time', startOfHour.toIso8601String())
          .lt('booking_time', endOfHour.toIso8601String());

      final existingBookings = response.length;

      if (existingBookings != null && existingBookings >= capacity) {
        return 'No hay más cupos disponibles para esta hora.';
      }
    } catch (e) {
      return 'Error al verificar la capacidad. Inténtalo de nuevo.';
    }

    return null; // Sin errores
  }


  Future<void> _showBookingDialog(List<Service> services) async {
    final currentUser = _supabase.auth.currentUser;
    if (currentUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Debes iniciar sesión para reservar.')),
      );
      return;
    }

    Service? selectedService = services.isNotEmpty ? services.first : null;
    DateTime selectedDate = DateTime.now();
    TimeOfDay selectedTime = TimeOfDay.fromDateTime(DateTime.now().add(const Duration(hours: 1)));
    String? validationError;
    bool isValidating = true;

    // Validar la hora inicial
    Future<void> initialValidation() async {
      final initialBookingTime = DateTime(selectedDate.year, selectedDate.month, selectedDate.day, selectedTime.hour, selectedTime.minute);
      validationError = await _validateBooking(initialBookingTime);
      isValidating = false;
    }
    
    await initialValidation();


    final confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            
            Future<void> onDateTimeChanged() async {
              setDialogState(() {
                isValidating = true;
                validationError = null;
              });
              final bookingTime = DateTime(selectedDate.year, selectedDate.month, selectedDate.day, selectedTime.hour, selectedTime.minute);
              final error = await _validateBooking(bookingTime);
              setDialogState(() {
                validationError = error;
                isValidating = false;
              });
            }

            return AlertDialog(
              title: const Text('Realizar Reserva'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DropdownButtonFormField<Service>(
                      value: selectedService,
                      items: services.map((service) {
                        return DropdownMenuItem<Service>(
                          value: service,
                          child: Text('${service.name} (\$${service.price})'),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setDialogState(() => selectedService = value);
                      },
                      decoration: const InputDecoration(labelText: 'Servicio'),
                    ),
                    const SizedBox(height: 20),
                    Text('Selecciona Fecha y Hora', style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        ElevatedButton.icon(
                          icon: const Icon(Icons.calendar_today),
                          label: Text(DateFormat('dd/MM/yyyy').format(selectedDate)),
                          onPressed: () async {
                            final date = await showDatePicker(
                              context: context,
                              initialDate: selectedDate,
                              firstDate: DateTime.now(),
                              lastDate: DateTime.now().add(const Duration(days: 30)),
                            );
                            if (date != null) {
                              setDialogState(() => selectedDate = date);
                              await onDateTimeChanged();
                            }
                          },
                        ),
                        ElevatedButton.icon(
                          icon: const Icon(Icons.access_time),
                          label: Text(selectedTime.format(context)),
                          onPressed: () async {
                            final time = await showTimePicker(
                              context: context,
                              initialTime: selectedTime,
                            );
                            if (time != null) {
                              setDialogState(() => selectedTime = time);
                              await onDateTimeChanged();
                            }
                          },
                        ),
                      ],
                    ),
                    if (isValidating)
                      const Padding(
                        padding: EdgeInsets.only(top: 16.0),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (validationError != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 16.0),
                        child: Text(
                          validationError!,
                          style: TextStyle(color: Theme.of(context).colorScheme.error),
                        ),
                      ),
                  ],
                ),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.of(dialogContext).pop(false), child: const Text('Cancelar')),
                FilledButton(
                  onPressed: selectedService == null || validationError != null || isValidating
                      ? null
                      : () => Navigator.of(dialogContext).pop(true),
                  child: const Text('Confirmar Reserva'),
                ),
              ],
            );
          },
        );
      },
    );

    if (confirmed == true && selectedService != null) {
      final Service serviceToBook = selectedService!;
      final bookingDateTime = DateTime(
        selectedDate.year,
        selectedDate.month,
        selectedDate.day,
        selectedTime.hour,
        selectedTime.minute,
      );

      try {
        await _supabase.from('bookings').insert({
          'user_id': currentUser.id,
          'car_wash_id': widget.carWash.id,
          'service_id': serviceToBook.id,
          'booking_time': bookingDateTime.toIso8601String(),
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('¡Reserva creada con éxito!'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error al crear la reserva: $e'),
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textStyles = Theme.of(context).textTheme;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 250.0,
            pinned: true,
            stretch: true,
            backgroundColor: colors.primary,
            iconTheme: const IconThemeData(color: Colors.white),
            flexibleSpace: FlexibleSpaceBar(
              title: Text(
                widget.carWash.name,
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
              background: Stack(
                fit: StackFit.expand,
                children: [
                  Image.network(
                    widget.carWash.imageUrl,
                    fit: BoxFit.cover,
                    loadingBuilder: (context, child, loadingProgress) {
                      if (loadingProgress == null) return child;
                      return const Center(child: CircularProgressIndicator());
                    },
                    errorBuilder: (context, error, stackTrace) => const Icon(Icons.hide_image, size: 50, color: Colors.grey),
                  ),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.transparent, Colors.black54],
                        stops: [0.6, 1.0],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.location_on_outlined, color: colors.primary, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          // --- CORRECCIÓN AQUÍ ---
                          widget.carWash.fullAddress,
                          style: textStyles.bodyLarge,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Icon(Icons.star, color: Colors.amber, size: 20),
                      const SizedBox(width: 4),
                      Text(
                        widget.carWash.rating.toString(),
                        style: textStyles.bodyLarge?.copyWith(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  const Divider(height: 40),
                  Text(
                    'Servicios Disponibles',
                    style: textStyles.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  FutureBuilder<List<Service>>(
                    future: _servicesFuture,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      if (snapshot.hasError) {
                        return const Center(child: Text('No se pudieron cargar los servicios.'));
                      }
                      if (!snapshot.hasData || snapshot.data!.isEmpty) {
                        return const Center(child: Text('Este lavadero no tiene servicios registrados.'));
                      }
                      final services = snapshot.data!;
                      return Column(
                        children: services.map((service) => _buildServiceItem(
                          Icons.wash_outlined,
                          service.name,
                          '\$${service.price.toStringAsFixed(2)}',
                          colors,
                        )).toList(),
                      );
                    },
                  ),
                  const Divider(height: 40),
                  Text(
                    'Ubicación',
                    style: textStyles.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 200,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: FlutterMap(
                        options: MapOptions(
                          initialCenter: widget.carWash.location,
                          initialZoom: 16.0,
                        ),
                        children: [
                          TileLayer(
                            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                            userAgentPackageName: 'com.washify.app',
                          ),
                          MarkerLayer(
                            markers: [
                              Marker(
                                point: widget.carWash.location,
                                child: Icon(Icons.location_pin, color: colors.secondary, size: 40),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.all(16.0),
        child: FutureBuilder<List<Service>>(
          future: _servicesFuture,
          builder: (context, snapshot) {
            final services = snapshot.data;
            return CustomButton(
              text: 'Reservar Turno',
              onPressed: (services != null && services.isNotEmpty)
                  ? () => _showBookingDialog(services)
                  : null,
            );
          },
        ),
      ),
    );
  }

  Widget _buildServiceItem(
    IconData icon,
    String title,
    String price,
    ColorScheme colors,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        children: [
          Icon(icon, color: colors.primary, size: 24),
          const SizedBox(width: 16),
          Expanded(child: Text(title, style: const TextStyle(fontSize: 16))),
          Text(
            price,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}