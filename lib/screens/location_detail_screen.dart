import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:intl/intl.dart';
import '../models/safe_location.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';

/// Tela de detalhes: mostra informações completas de um local
/// escolhido pelo usuário (mapa, data/hora, coordenadas, observações
/// e foto).
class LocationDetailScreen extends StatelessWidget {
  final SafeLocation location;

  const LocationDetailScreen({super.key, required this.location});

  @override
  Widget build(BuildContext context) {
    final dateStr = DateFormat('dd/MM/yyyy').format(location.dateTime);
    final timeStr = DateFormat('HH:mm:ss').format(location.dateTime);

    return Scaffold(
      appBar: AppBar(
        title: Text(location.name),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: () async {
              final confirmed = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Excluir local?'),
                  content: Text('Deseja realmente excluir "${location.name}"?'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: const Text('Cancelar'),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      style: TextButton.styleFrom(
                          foregroundColor: AppTheme.dangerColor),
                      child: const Text('Excluir'),
                    ),
                  ],
                ),
              );
              if (confirmed == true && context.mounted) {
                await StorageService().removeLocation(location.id);
                Navigator.pop(context);
              }
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Mapa
            SizedBox(
              height: 250,
              child: GoogleMap(
                initialCameraPosition: CameraPosition(
                  target: LatLng(location.latitude, location.longitude),
                  zoom: 16,
                ),
                markers: {
                  Marker(
                    markerId: MarkerId(location.id),
                    position: LatLng(location.latitude, location.longitude),
                    infoWindow: InfoWindow(title: location.name),
                    icon: BitmapDescriptor.defaultMarkerWithHue(
                      location.isSafeCheckIn
                          ? BitmapDescriptor.hueGreen
                          : BitmapDescriptor.hueAzure,
                    ),
                  ),
                },
                zoomControlsEnabled: false,
                myLocationButtonEnabled: false,
              ),
            ),

            // Informações
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (location.isSafeCheckIn)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          vertical: 10, horizontal: 16),
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: AppTheme.safeColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                            color: AppTheme.safeColor.withValues(alpha: 0.4)),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.verified_user, color: AppTheme.safeColor),
                          SizedBox(width: 10),
                          Text(
                            'Check-in de Local Seguro',
                            style: TextStyle(
                              color: AppTheme.safeColor,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),

                  _infoTile(Icons.calendar_today, 'Data', dateStr),
                  _infoTile(Icons.access_time, 'Horário', timeStr),
                  _infoTile(
                    Icons.my_location,
                    'Latitude',
                    location.latitude.toStringAsFixed(6),
                  ),
                  _infoTile(
                    Icons.explore,
                    'Longitude',
                    location.longitude.toStringAsFixed(6),
                  ),
                  if (location.notes != null && location.notes!.isNotEmpty)
                    _infoTile(Icons.notes, 'Observações', location.notes!),

                  // Foto
                  if (location.photoPath != null &&
                      File(location.photoPath!).existsSync()) ...[
                    const SizedBox(height: 16),
                    const Text(
                      'Foto registrada',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.file(
                        File(location.photoPath!),
                        width: double.infinity,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoTile(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 22, color: AppTheme.primaryColor),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(color: Colors.grey, fontSize: 13),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
