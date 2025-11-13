// lib/screens/manage_employees_page.dart

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:washify_app/models/car_wash_model.dart';
import 'package:washify_app/models/employee_model.dart';

class ManageEmployeesPage extends StatefulWidget {
  final CarWash carWash;
  const ManageEmployeesPage({super.key, required this.carWash});

  @override
  State<ManageEmployeesPage> createState() => _ManageEmployeesPageState();
}

class _ManageEmployeesPageState extends State<ManageEmployeesPage> {
  final _supabase = Supabase.instance.client;
  late Future<List<Employee>> _employeesFuture;

  @override
  void initState() {
    super.initState();
    _employeesFuture = _getEmployees();
  }

  Future<List<Employee>> _getEmployees() async {
    try {
      final response = await _supabase
          .from('employees')
          .select()
          .eq('car_wash_id', widget.carWash.id)
          .order('name');
      return response.map((json) => Employee.fromJson(json)).toList();
    } catch (e) {
      debugPrint('Error fetching employees: $e');
      throw Exception('No se pudieron cargar los empleados');
    }
  }

  void _refreshEmployees() {
    setState(() {
      _employeesFuture = _getEmployees();
    });
  }

  void _showInviteEmployeeDialog() {
    final formKey = GlobalKey<FormState>();
    final emailController = TextEditingController();
    final roleController = TextEditingController(text: 'Lavador'); // Rol por defecto

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Invitar Nuevo Empleado'),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(controller: emailController, decoration: const InputDecoration(labelText: 'Email del Empleado'), keyboardType: TextInputType.emailAddress, validator: (v) => v!.isEmpty ? 'Requerido' : null),
                const SizedBox(height: 16),
                TextFormField(controller: roleController, decoration: const InputDecoration(labelText: 'Rol (e.g., Lavador, Cajero)'), validator: (v) => v!.isEmpty ? 'Requerido' : null),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancelar')),
            ElevatedButton(
              onPressed: () async {
                if (formKey.currentState!.validate()) {
                  try {
                    final managerId = _supabase.auth.currentUser!.id;
                    
                    await _supabase.from('invitations').insert({
                      'email': emailController.text.trim(),
                      'role': 'empleado',
                      'car_wash_id': widget.carWash.id,
                      'invited_by': managerId,
                    });
                    
                    // --- CORRECCIÓN IMPORTANTE AQUÍ ---
                    // La llamada correcta a la función de Supabase
                    await _supabase.auth.signInWithOtp(
                      email: emailController.text.trim(),
                      shouldCreateUser: true, // Se pasa como un parámetro directo
                    );

                    if (mounted) Navigator.of(context).pop();
                    if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Invitación enviada con éxito'), backgroundColor: Colors.green));
                    
                    // Refrescamos la lista en caso de que el trigger funcione instantáneamente (aunque el empleado no aparecerá hasta que se registre)
                    _refreshEmployees();

                  } catch (e) {
                     if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        content: Text('Error al enviar invitación: ${e.toString()}'),
                        backgroundColor: Theme.of(context).colorScheme.error,
                      ));
                    }
                  }
                }
              },
              child: const Text('Enviar Invitación'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Gestionar Empleados')),
      body: FutureBuilder<List<Employee>>(
        future: _employeesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          final employees = snapshot.data ?? [];
          if (employees.isEmpty) {
            return const Center(child: Text('Aún no has invitado a ningún empleado.'));
          }
          return ListView.builder(
            itemCount: employees.length,
            itemBuilder: (context, index) {
              final employee = employees[index];
              return Card(
                 margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                child: ListTile(
                  leading: const Icon(Icons.person_outline),
                  title: Text(employee.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(employee.email),
                  trailing: Text(employee.role),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showInviteEmployeeDialog,
        tooltip: 'Invitar Empleado',
        child: const Icon(Icons.add),
      ),
    );
  }
}