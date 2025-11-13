// lib/screens/map_page.dart
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:washify_app/models/car_wash_model.dart';
import 'package:washify_app/screens/car_wash_details_page.dart';

class MapPage extends StatefulWidget {
  const MapPage({super.key});

  @override
  State<MapPage> createState() => _MapPageState();
}

class _MapPageState extends State<MapPage> {
  // Quitamos 'late final' para poder refrescar la data
  Future<List<CarWash>>? _carWashesFuture;
  final _supabase = Supabase.instance.client;

  CarWash? _selectedCarWash;

  @override
  void initState() {
    super.initState();
    // Cargamos los datos la primera vez
    _carWashesFuture = _getCarWashes();
  }

  Future<List<CarWash>> _getCarWashes() async {
    try {
      final response = await _supabase.from('car_washes').select();
      final carWashes = response.map((json) => CarWash.fromJson(json)).toList();
      return carWashes;
    } catch (e) {
      debugPrint('Error fetching car washes: $e');
      throw Exception('No se pudieron cargar los lavaderos');
    }
  }

  // Nueva función para refrescar
  void _refreshCarWashes() {
    setState(() {
      _carWashesFuture = _getCarWashes();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: FutureBuilder<List<CarWash>>(
        future: _carWashesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text('No se encontraron lavaderos.'));
          }
          final carWashes = snapshot.data!;
          return _buildMapUI(context, carWashes);
        },
      ),
    );
  }

  Widget _buildMapUI(BuildContext context, List<CarWash> carWashes) {
    final colors = Theme.of(context).colorScheme;
    final textStyles = Theme.of(context).textTheme;

    return Stack(
      children: [
        FlutterMap(
          options: MapOptions(
            initialCenter: const LatLng(-32.9444, -60.6506),
            initialZoom: 14.0,
            onTap: (_, __) => setState(() => _selectedCarWash = null),
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.washify.app',
            ),
            MarkerLayer(
              markers: carWashes.map((carWash) {
                return Marker(
                  width: 40.0,
                  height: 40.0,
                  point: carWash.location,
                  child: GestureDetector(
                    onTap: () => setState(() => _selectedCarWash = carWash),
                    child: Icon(
                      Icons.location_pin,
                      color: _selectedCarWash?.id == carWash.id ? colors.secondary : colors.primary,
                      size: 40.0,
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
        Positioned(
          top: 50,
          left: 15,
          right: 15,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(30.0),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 10, offset: const Offset(0, 5))],
            ),
            child: Row(
              children: [
                Icon(Icons.search, color: colors.primary),
                const SizedBox(width: 10),
                const Expanded(
                  child: TextField(
                    decoration: InputDecoration(
                      hintText: 'Buscar lavadero por nombre o zona...',
                      border: InputBorder.none,
                    ),
                  ),
                ),
                // Botón de Refresco
                CircleAvatar(
                  backgroundColor: colors.secondaryContainer,
                  child: IconButton(
                    icon: Icon(Icons.refresh, color: colors.onSecondaryContainer),
                    onPressed: _refreshCarWashes,
                    tooltip: 'Refrescar Mapa',
                  ),
                ),
              ],
            ),
          ),
        ),
        AnimatedPositioned(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
          bottom: _selectedCarWash != null ? 15 : -200,
          left: 15,
          right: 15,
          child: _buildCarWashInfoCard(context, colors, textStyles),
        ),
      ],
    );
  }

  Widget _buildCarWashInfoCard(BuildContext context, ColorScheme colors, TextTheme textStyles) {
    if (_selectedCarWash == null) return const SizedBox.shrink();
    return Card(
      elevation: 8.0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.0)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_selectedCarWash!.name, style: textStyles.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text(_selectedCarWash!.fullAddress, style: textStyles.bodyMedium?.copyWith(color: colors.onSurfaceVariant)),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(Icons.star, color: Colors.amber, size: 20),
                const SizedBox(width: 4),
                Text(_selectedCarWash!.rating.toString(), style: textStyles.bodyLarge?.copyWith(fontWeight: FontWeight.bold)),
                const Spacer(),
                FilledButton(
                  onPressed: () {
                    Navigator.push(context,
                      MaterialPageRoute(builder: (context) => CarWashDetailsPage(carWash: _selectedCarWash!)),
                    ).then((_){
                      // Opcional: refrescar al volver de la página de detalles
                      _refreshCarWashes();
                    });
                  },
                  child: const Text('Ver Detalles'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}