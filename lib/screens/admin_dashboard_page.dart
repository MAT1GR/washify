// lib/screens/admin_dashboard_page.dart

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:washify_app/models/car_wash_model.dart';
import 'package:washify_app/screens/edit_car_wash_page.dart';
import 'package:washify_app/screens/main_page.dart';
import 'package:washify_app/widgets/custom_button.dart';

class AdminDashboardPage extends StatefulWidget {
  const AdminDashboardPage({super.key});

  @override
  State<AdminDashboardPage> createState() => _AdminDashboardPageState();
}

class _AdminDashboardPageState extends State<AdminDashboardPage> {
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
      final response =
          await _supabase
              .from('car_washes')
              .select()
              .eq('owner_id', user.id)
              .single(); // Usamos .single() porque esperamos un solo resultado

      return CarWash.fromJson(response);
    } catch (error) {
      // Si no encuentra un lavadero (error PostgrestException), retornamos null.
      debugPrint("No se encontró un lavadero para este admin: $error");
      return null;
    }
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
    final user = _supabase.auth.currentUser;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Panel de Administrador'),
        actions: [
          IconButton(icon: const Icon(Icons.logout), onPressed: _signOut),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Bienvenido, Dueño de Lavadero',
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
            ),
            Text(user?.email ?? ''),
            const SizedBox(height: 32),

            // Usamos un FutureBuilder para mostrar el botón correcto
            FutureBuilder<CarWash?>(
              future: _carWashFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final carWash = snapshot.data;

                if (carWash != null) {
                  // Si el admin tiene un lavadero, mostramos el botón para editarlo
                  return CustomButton(
                    text: 'Gestionar mi Lavadero',
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder:
                              (context) => EditCarWashPage(carWash: carWash),
                        ),
                      ).then((_) {
                        // Refrescamos los datos cuando volvemos de la pantalla de edición
                        setState(() {
                          _carWashFuture = _fetchMyCarWash();
                        });
                      });
                    },
                  );
                } else {
                  // Si no tiene, mostramos un botón para crearlo (funcionalidad futura)
                  return CustomButton(
                    text: 'Crear mi Lavadero',
                    onPressed: () {
                      // TODO: Navegar a una pantalla de creación
                    },
                  );
                }
              },
            ),
            const SizedBox(height: 16),
            CustomButton(
              text: 'Ver Estadísticas',
              onPressed: () {},
              isSecondary: true,
            ),
          ],
        ),
      ),
    );
  }
}
