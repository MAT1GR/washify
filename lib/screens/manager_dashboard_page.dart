// lib/screens/manager_dashboard_page.dart

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:washify_app/models/car_wash_model.dart';
import 'package:washify_app/screens/create_car_wash_page.dart';
import 'package:washify_app/screens/edit_car_wash_page.dart';
import 'package:washify_app/screens/main_page.dart';
import 'package:washify_app/screens/manage_bookings_page.dart';
import 'package:washify_app/screens/manage_car_wash_settings_page.dart';
import 'package:washify_app/screens/manage_employees_page.dart';
import 'package:washify_app/screens/manage_services_page.dart';
import 'package:washify_app/widgets/custom_button.dart';

class ManagerDashboardPage extends StatefulWidget {
  const ManagerDashboardPage({super.key});
  
  @override
  State<ManagerDashboardPage> createState() => _ManagerDashboardPageState();
}

class _ManagerDashboardPageState extends State<ManagerDashboardPage> {
  final _supabase = Supabase.instance.client;
  late Future<CarWash?> _carWashFuture;

  @override
  void initState() {
    super.initState();
    _carWashFuture = _fetchMyCarWash();
  }

  Future<CarWash?> _fetchMyCarWash() async {
    final user = _supabase.auth.currentUser;
    if (user == null) return null;

    try {
      final response = await _supabase
          .from('car_washes')
          .select()
          .eq('owner_id', user.id)
          .single();
      return CarWash.fromJson(response);
    } catch (error) {
      debugPrint("No se encontró un lavadero para este gerente: $error");
      return null;
    }
  }

  void _refreshDashboard() {
    setState(() {
      _carWashFuture = _fetchMyCarWash();
    });
  }

  Future<void> _signOut() async {
    await _supabase.auth.signOut();
    if (mounted) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (context) => const MainPage()),
        (Route<dynamic> route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Panel de Gerente'),
        backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: _signOut,
            tooltip: 'Cerrar Sesión',
          ),
        ],
      ),
      body: FutureBuilder<CarWash?>(
        future: _carWashFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final carWash = snapshot.data;

          if (carWash == null) {
            return _buildCreateCarWashView();
          }

          return _buildDashboardView(carWash);
        },
      ),
    );
  }

  // Vista para cuando el gerente AÚN NO tiene un lavadero
  Widget _buildCreateCarWashView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.store_outlined, size: 80, color: Colors.grey),
            const SizedBox(height: 20),
            const Text(
              'Aún no tienes un lavadero registrado.',
              style: TextStyle(fontSize: 18),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            CustomButton(
              text: 'Crear mi Lavadero Ahora',
              onPressed: () async {
                final result = await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(builder: (context) => const CreateCarWashPage()),
                );
                if (result == true) {
                  _refreshDashboard();
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  // --- NUEVO WIDGET PARA EL PANEL DE CONTROL CON TARJETAS ---
  Widget _buildDashboardView(CarWash carWash) {
    return ListView(
      padding: const EdgeInsets.all(16.0),
      children: [
        // Encabezado
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Gestionando',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            Text(
              carWash.name,
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
          ],
        ),
        const SizedBox(height: 24),
        
        // Cuadrícula de acciones
        GridView.count(
          crossAxisCount: 2, // 2 columnas
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
          children: [
            _buildDashboardCard(
              context: context,
              icon: Icons.calendar_month_outlined,
              title: 'Reservas',
              subtitle: 'Ver turnos pendientes',
              onTap: () {
                Navigator.push(context, MaterialPageRoute(builder: (context) => ManageBookingsPage(carWash: carWash)));
              },
            ),
            _buildDashboardCard(
              context: context,
              icon: Icons.wash_outlined,
              title: 'Servicios',
              subtitle: 'Gestionar precios y tipos',
              onTap: () {
                Navigator.push(context, MaterialPageRoute(builder: (context) => ManageServicesPage(carWash: carWash)));
              },
            ),
            _buildDashboardCard(
              context: context,
              icon: Icons.people_alt_outlined,
              title: 'Empleados',
              subtitle: 'Administrar personal',
              onTap: () {
                Navigator.push(context, MaterialPageRoute(builder: (context) => ManageEmployeesPage(carWash: carWash)));
              },
            ),
            _buildDashboardCard(
              context: context,
              icon: Icons.edit_location_alt_outlined,
              title: 'Información',
              subtitle: 'Editar datos del local',
              onTap: () {
                Navigator.push(context, MaterialPageRoute(builder: (context) => EditCarWashPage(carWash: carWash)))
                    .then((_) => _refreshDashboard());
              },
            ),
            _buildDashboardCard(
              context: context,
              icon: Icons.timer_outlined,
              title: 'Horarios y Capacidad',
              subtitle: 'Definir disponibilidad',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => ManageCarWashSettingsPage(carWash: carWash),
                  ),
                ).then((result) {
                  if (result == true) {
                    _refreshDashboard();
                  }
                });
              },
            ),
          ],
        ),
      ],
    );
  }

  // --- WIDGET REUTILIZABLE PARA LAS TARJETAS DEL PANEL ---
  Widget _buildDashboardCard({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      clipBehavior: Clip.antiAlias, // Para que el InkWell respete los bordes
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 40, color: colors.primary),
              const SizedBox(height: 12),
              Text(title, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
      ),
    );
  }
}