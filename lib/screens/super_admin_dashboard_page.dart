// lib/screens/super_admin_dashboard_page.dart

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:washify_app/models/profile_model.dart';
import 'package:washify_app/screens/main_page.dart';
// No necesitamos 'custom_button.dart' aquí

class SuperAdminDashboardPage extends StatefulWidget {
  const SuperAdminDashboardPage({super.key});

  @override
  State<SuperAdminDashboardPage> createState() => _SuperAdminDashboardPageState();
}

class _SuperAdminDashboardPageState extends State<SuperAdminDashboardPage> {
  final _supabase = Supabase.instance.client;
  final _emailController = TextEditingController();
  late Future<List<Profile>> _managersFuture;

  @override
  void initState() {
    super.initState();
    _managersFuture = _getManagers();
  }

  Future<List<Profile>> _getManagers() async {
    try {
      final response = await _supabase
          .from('profiles')
          .select()
          .eq('role', 'gerente');
      return response.map((json) => Profile.fromJson(json)).toList();
    } catch (e) {
      debugPrint('Error fetching managers: $e');
      throw Exception('No se pudieron cargar los gerentes');
    }
  }

  Future<void> _inviteManager() async {
    final email = _emailController.text.trim();
    if (email.isEmpty) return;

    try {
      // --- CORRECCIÓN AQUÍ ---
      // La opción 'shouldCreateUser' se pasa como un parámetro nombrado directo.
      await _supabase.auth.signInWithOtp(
        email: email,
        shouldCreateUser: true,
      );
      
      // NOTA IMPORTANTE: La creación del perfil del gerente con su rol
      // se debe hacer con un Trigger en la base de datos de Supabase.
      // Esto asegura que el perfil se cree solo cuando el usuario acepte la
      // invitación y complete su registro. He eliminado la inserción directa
      // desde aquí porque causaría un error.

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Invitación enviada con éxito'),
            backgroundColor: Colors.green,
          ),
        );
        _emailController.clear();
        // Refrescamos la lista por si el perfil fue creado por un trigger
        setState(() {
          _managersFuture = _getManagers();
        });
      }
    } on AuthException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al invitar: ${e.message}'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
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
    return Scaffold(
      appBar: AppBar(
        title: const Text('Panel de SuperAdmin'),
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
              'Gestión de Gerentes',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _emailController,
                    decoration: const InputDecoration(
                      hintText: 'Correo del nuevo gerente',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.emailAddress,
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: _inviteManager,
                  child: const Text('Invitar'),
                ),
              ],
            ),
            const Divider(height: 32),
            Text(
              'Gerentes Registrados',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            Expanded(
              child: FutureBuilder<List<Profile>>(
                future: _managersFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return Center(child: Text('Error: ${snapshot.error}'));
                  }
                  final managers = snapshot.data ?? [];
                  if (managers.isEmpty) {
                    return const Center(child: Text('No hay gerentes registrados.'));
                  }
                  return ListView.builder(
                    itemCount: managers.length,
                    itemBuilder: (context, index) {
                      final manager = managers[index];
                      return ListTile(
                        leading: const Icon(Icons.business_center_outlined),
                        title: Text(manager.email),
                        subtitle: Text(manager.role),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}