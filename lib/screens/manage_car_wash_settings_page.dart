// lib/screens/manage_car_wash_settings_page.dart
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:washify_app/models/car_wash_model.dart';

class ManageCarWashSettingsPage extends StatefulWidget {
  final CarWash carWash;

  const ManageCarWashSettingsPage({super.key, required this.carWash});

  @override
  State<ManageCarWashSettingsPage> createState() =>
      _ManageCarWashSettingsPageState();
}

class _ManageCarWashSettingsPageState extends State<ManageCarWashSettingsPage> {
  final _supabase = Supabase.instance.client;
  final _formKey = GlobalKey<FormState>();
  final _capacityController = TextEditingController();
  TimeOfDay? _openingTime;
  TimeOfDay? _closingTime;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _openingTime = widget.carWash.openingTimeOfDay;
    _closingTime = widget.carWash.closingTimeOfDay;
    _capacityController.text = widget.carWash.capacityPerHour?.toString() ?? '';
  }

  Future<void> _selectTime(BuildContext context, bool isOpeningTime) async {
    final initialTime = (isOpeningTime ? _openingTime : _closingTime) ?? TimeOfDay.now();
    final newTime = await showTimePicker(
      context: context,
      initialTime: initialTime,
    );
    if (newTime != null) {
      setState(() {
        if (isOpeningTime) {
          _openingTime = newTime;
        } else {
          _closingTime = newTime;
        }
      });
    }
  }

  Future<void> _saveSettings() async {
    if (!_formKey.currentState!.validate()) return;
    if (_openingTime == null || _closingTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Por favor, selecciona un horario de apertura y cierre')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      await _supabase.from('car_washes').update({
        'opening_time': '${_openingTime!.hour.toString().padLeft(2, '0')}:${_openingTime!.minute.toString().padLeft(2, '0')}',
        'closing_time': '${_closingTime!.hour.toString().padLeft(2, '0')}:${_closingTime!.minute.toString().padLeft(2, '0')}',
        'capacity_per_hour': int.tryParse(_capacityController.text.trim()),
      }).eq('id', widget.carWash.id);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Configuración guardada con éxito')),
        );
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('No se pudo guardar la configuración: $e'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Horarios y Capacidad')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16.0),
          children: [
            ListTile(
              title: const Text('Horario de Apertura'),
              subtitle: Text(_openingTime?.format(context) ?? 'No establecido'),
              trailing: const Icon(Icons.edit_outlined),
              onTap: () => _selectTime(context, true),
            ),
            ListTile(
              title: const Text('Horario de Cierre'),
              subtitle: Text(_closingTime?.format(context) ?? 'No establecido'),
              trailing: const Icon(Icons.edit_outlined),
              onTap: () => _selectTime(context, false),
            ),
            const SizedBox(height: 20),
            TextFormField(
              controller: _capacityController,
              decoration: const InputDecoration(
                labelText: 'Capacidad de autos por hora',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.number,
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Por favor, ingresa un número';
                }
                if (int.tryParse(value) == null) {
                  return 'Por favor, ingresa un número válido';
                }
                return null;
              },
            ),
            const SizedBox(height: 30),
            ElevatedButton(
              onPressed: _isLoading ? null : _saveSettings,
              child: Text(_isLoading ? 'Guardando...' : 'Guardar Configuración'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _capacityController.dispose();
    super.dispose();
  }
}
