// lib/screens/account_page.dart

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:washify_app/screens/manager_dashboard_page.dart';
import 'package:washify_app/screens/profile_page.dart';
import 'package:washify_app/screens/super_admin_dashboard_page.dart';
import 'package:washify_app/screens/login_page.dart';

class AccountPage extends StatefulWidget {
  const AccountPage({super.key});

  @override
  State<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends State<AccountPage> {
  final _supabase = Supabase.instance.client;

  Future<String?> _getUserRole() async {
    final user = _supabase.auth.currentUser;
    if (user == null) return null;

    try {
      final response = await _supabase
          .from('profiles')
          .select('role')
          .eq('id', user.id)
          .single();
      return response['role'] as String?;
    } catch (e) {
      debugPrint("Error al verificar el rol: $e");
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = _supabase.auth.currentSession;
    if (session == null) {
      return const LoginPage();
    }

    return FutureBuilder<String?>(
      future: _getUserRole(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }

        if (snapshot.hasError || !snapshot.hasData) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: const Text('No se pudo verificar tu rol. Asegúrate de tener conexión.'),
                  backgroundColor: Theme.of(context).colorScheme.error,
                ),
              );
            }
          });
          return const ProfilePage();
        }

        final role = snapshot.data;
        switch (role) {
          case 'superadmin':
            return const SuperAdminDashboardPage();
          case 'gerente':
            return const ManagerDashboardPage();
          default:
            return const ProfilePage();
        }
      },
    );
  }
}