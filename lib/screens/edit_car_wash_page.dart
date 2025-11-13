// lib/screens/edit_car_wash_page.dart
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:washify_app/models/car_wash_model.dart';
import 'package:washify_app/widgets/custom_button.dart';

class EditCarWashPage extends StatefulWidget {
  final CarWash carWash;
  const EditCarWashPage({super.key, required this.carWash});

  @override
  State<EditCarWashPage> createState() => _EditCarWashPageState();
}

class _EditCarWashPageState extends State<EditCarWashPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _imageUrlController;
  late final TextEditingController _provinceController;
  late final TextEditingController _cityController;
  late final TextEditingController _streetAddressController;
  late final TextEditingController _streetNumberController;

  final _supabase = Supabase.instance.client;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.carWash.name);
    _imageUrlController = TextEditingController(text: widget.carWash.imageUrl);
    _provinceController = TextEditingController(text: widget.carWash.province);
    _cityController = TextEditingController(text: widget.carWash.city);
    _streetAddressController = TextEditingController(text: widget.carWash.streetAddress);
    _streetNumberController = TextEditingController(text: widget.carWash.streetNumber);
  }
  
  Future<Map<String, double>?> _geocodeAddress() async {
    final address =
        '${_streetAddressController.text} ${_streetNumberController.text}, ${_cityController.text}, ${_provinceController.text}';
    final url = Uri.parse('https://nominatim.openstreetmap.org/search?q=${Uri.encodeComponent(address)}&format=json&limit=1');

    try {
      final response = await http.get(url, headers: {'User-Agent': 'WashifyApp/1.0'});
      if (response.statusCode == 200) {
        final results = json.decode(response.body) as List;
        if (results.isNotEmpty) {
          final lat = double.parse(results.first['lat']);
          final lon = double.parse(results.first['lon']);
          return {'latitude': lat, 'longitude': lon};
        }
      }
    } catch (e) {
      debugPrint("Error de geocodificación: $e");
    }
    return null;
  }

  Future<void> _updateCarWash() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() { _isLoading = true; });

    final coordinates = await _geocodeAddress();
     if (coordinates == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: const Text('No se pudo encontrar la ubicación. Verifica la dirección.'),
          backgroundColor: Theme.of(context).colorScheme.error,
        ));
      }
      setState(() { _isLoading = false; });
      return;
    }

    try {
      await _supabase.from('car_washes').update({
        'name': _nameController.text.trim(),
        'image_url': _imageUrlController.text.trim(),
        'province': _provinceController.text.trim(),
        'city': _cityController.text.trim(),
        'street_address': _streetAddressController.text.trim(),
        'street_number': _streetNumberController.text.trim(),
        'latitude': coordinates['latitude'],
        'longitude': coordinates['longitude'],
      }).eq('id', widget.carWash.id);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Lavadero actualizado con éxito'),
          backgroundColor: Colors.green,
        ));
        Navigator.of(context).pop();
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: const Text('Error al actualizar el lavadero'),
          backgroundColor: Theme.of(context).colorScheme.error,
        ));
      }
    }

    if (mounted) {
      setState(() { _isLoading = false; });
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _imageUrlController.dispose();
    _provinceController.dispose();
    _cityController.dispose();
    _streetAddressController.dispose();
    _streetNumberController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Editar mi Lavadero')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16.0),
          children: [
            TextFormField(controller: _nameController, decoration: const InputDecoration(labelText: 'Nombre del Lavadero', border: OutlineInputBorder()), validator: (v) => v!.isEmpty ? 'Requerido' : null),
            const SizedBox(height: 16),
            TextFormField(controller: _provinceController, decoration: const InputDecoration(labelText: 'Provincia', border: OutlineInputBorder()), validator: (v) => v!.isEmpty ? 'Requerido' : null),
            const SizedBox(height: 16),
            TextFormField(controller: _cityController, decoration: const InputDecoration(labelText: 'Ciudad', border: OutlineInputBorder()), validator: (v) => v!.isEmpty ? 'Requerido' : null),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(child: TextFormField(controller: _streetAddressController, decoration: const InputDecoration(labelText: 'Dirección (Calle)', border: OutlineInputBorder()), validator: (v) => v!.isEmpty ? 'Requerido' : null)),
                const SizedBox(width: 16),
                SizedBox(width: 100, child: TextFormField(controller: _streetNumberController, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Número', border: OutlineInputBorder()), validator: (v) => v!.isEmpty ? 'Requerido' : null)),
              ],
            ),
            const SizedBox(height: 16),
            TextFormField(controller: _imageUrlController, decoration: const InputDecoration(labelText: 'URL de Foto', border: OutlineInputBorder()), validator: (v) {
              if (v == null || v.isEmpty) return 'Requerido';
              if (!Uri.tryParse(v)!.isAbsolute) return 'URL no válida';
              return null;
            }),
            const SizedBox(height: 24),
            if (_isLoading)
              const Center(child: CircularProgressIndicator())
            else
              CustomButton(text: 'Guardar Cambios', onPressed: _updateCarWash),
          ],
        ),
      ),
    );
  }
}