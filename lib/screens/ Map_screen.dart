import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../models/safe_location.dart';
import '../services/location_service.dart';
import '../services/storage_service.dart';
import '../services/media_service.dart';
import '../theme/app_theme.dart';
import '../utils/error_handler.dart';
import 'locations_list_screen.dart';
import 'bluetooth_screen.dart';
import 'add_location_screen.dart';

/// Tela principal da funcionalidade: concentra a atividade principal
/// que o usuário realiza no app (GPS, mapa e check-in seguro).
class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final LocationService _locationService = LocationService();
  final StorageService _storageService = StorageService();
  final MediaService _mediaService = MediaService();

  Position? _currentPosition;
  bool _isLoading = false;
  bool _isSafeCheckInLoading = false;
  GoogleMapController? _mapController;
  final Set<Marker> _markers = {};

  @override
  void initState() {
    super.initState();
    _initLocation();
  }

  Future<void> _initLocation() async {
    setState(() => _isLoading = true);
    try {
      final cached = await _storageService.loadLastPosition();
      if (cached != null && mounted && _currentPosition == null) {
        setState(() {
          _currentPosition = cached;
          _updateMarker(cached);
        });
      }

      final position = await _locationService.getCurrentPosition();
      if (mounted) {
        setState(() {
          _currentPosition = position ?? _currentPosition;
          _isLoading = false;
          if (_currentPosition != null) {
            _updateMarker(_currentPosition!);
          }
        });
        if (position != null) {
          await _storageService.saveLastPosition(position);
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ErrorHandler.show(context, e);
      }
    }
  }

  void _updateMarker(Position position) {
    _markers.clear();
    _markers.add(
      Marker(
        markerId: const MarkerId('current_location'),
        position: LatLng(position.latitude, position.longitude),
        infoWindow: const InfoWindow(title: 'Você está aqui'),
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
      ),
    );
  }

  Future<void> _refreshLocation() async {
    setState(() => _isLoading = true);
    try {
      final position = await _locationService.getCurrentPosition();
      if (!mounted) return;
      setState(() {
        _currentPosition = position ?? _currentPosition;
        _isLoading = false;
        if (_currentPosition != null) {
          _updateMarker(_currentPosition!);
          _mapController?.animateCamera(
            CameraUpdate.newLatLngZoom(
              LatLng(_currentPosition!.latitude, _currentPosition!.longitude),
              16,
            ),
          );
        }
      });
      if (position != null) {
        await _storageService.saveLastPosition(position);
      } else {
        ErrorHandler.showMessage(
          context,
          'Não foi possível atualizar o GPS. Verifique a permissão de localização.',
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ErrorHandler.show(context, e);
      }
    }
  }

  Future<void> _safeCheckIn() async {
    setState(() => _isSafeCheckInLoading = true);

    try {
      final position = await _locationService.getCurrentPosition();
      if (position == null) {
        ErrorHandler.showMessage(
          context,
          'Não foi possível obter a localização. Verifique as permissões nas Configurações.',
        );
        return;
      }

      final photo = await _mediaService.takePhoto();
      final now = DateTime.now();

      final safeLocation = SafeLocation(
        id: const Uuid().v4(),
        name: 'Check-in Seguro',
        latitude: position.latitude,
        longitude: position.longitude,
        dateTime: now,
        photoPath: photo?.path,
        isSafeCheckIn: true,
        notes: 'Registro automático de local seguro',
      );

      await _storageService.addLocation(safeLocation);
      await _storageService.saveLastPosition(position);

      if (mounted) {
        ErrorHandler.showSuccess(
          context,
          'Local seguro registrado em ${DateFormat('dd/MM/yyyy HH:mm').format(now)}.',
        );
        setState(() {
          _currentPosition = position;
          _updateMarker(position);
        });
      }
    } catch (e) {
      if (mounted) {
        ErrorHandler.show(context, e, fallback: 'Não foi possível registrar o local seguro.');
      }
    } finally {
      if (mounted) {
        setState(() => _isSafeCheckInLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Column(
          children: [
            Text('Mapa e check-in'),
            Text(
              'Atividade principal',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w400),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.bluetooth),
            tooltip: 'Dispositivos Bluetooth',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const BluetoothScreen()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.list_alt),
            tooltip: 'Meus Locais',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const LocationsListScreen()),
              );
            },
          ),
        ],
      ),
      body: _isLoading && _currentPosition == null
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 180),
        child: Column(
          children: [
            _buildCoordinatesCard(),
            _buildMiniMap(),
          ],
        ),
      ),
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FloatingActionButton(
            heroTag: 'add',
            mini: true,
            backgroundColor: AppTheme.primaryColor,
            tooltip: 'Cadastrar local',
            onPressed: () async {
              try {
                final result = await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => AddLocationScreen(
                      initialPosition: _currentPosition,
                    ),
                  ),
                );
                if (result == true && mounted) {
                  ErrorHandler.showSuccess(context, 'Local adicionado com sucesso.');
                }
              } catch (e) {
                if (mounted) ErrorHandler.show(context, e);
              }
            },
            child: const Icon(Icons.add_location_alt),
          ),
          const SizedBox(height: 12),
          FloatingActionButton(
            heroTag: 'refresh',
            mini: true,
            backgroundColor: Colors.white,
            foregroundColor: AppTheme.primaryColor,
            tooltip: 'Atualizar GPS',
            onPressed: _refreshLocation,
            child: _isLoading
                ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
                : const Icon(Icons.my_location),
          ),
          const SizedBox(height: 12),
          FloatingActionButton.extended(
            heroTag: 'safe',
            backgroundColor: AppTheme.safeColor,
            onPressed: _isSafeCheckInLoading ? null : _safeCheckIn,
            icon: _isSafeCheckInLoading
                ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            )
                : const Icon(Icons.verified_user),
            label: Text(
              _isSafeCheckInLoading ? 'Registrando...' : 'Estou em um local seguro',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }

  Widget _buildCoordinatesCard() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.all(12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.location_on, color: AppTheme.primaryColor),
              const SizedBox(width: 8),
              Text(
                'Localização atual',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (_currentPosition != null) ...[
            _coordRow('Latitude', _currentPosition!.latitude.toStringAsFixed(6)),
            const SizedBox(height: 6),
            _coordRow('Longitude', _currentPosition!.longitude.toStringAsFixed(6)),
            const SizedBox(height: 6),
            _coordRow(
              'Precisão',
              '± ${_currentPosition!.accuracy.toStringAsFixed(1)} m',
            ),
          ] else
            const Text(
              'Localização indisponível. Toque em Tentar novamente ou abra Configurações.',
              style: TextStyle(color: Colors.grey),
            ),
        ],
      ),
    );
  }

  Widget _buildMiniMap() {
    return Container(
      height: 200,
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: _currentPosition == null
            ? _buildLocationError()
            : GoogleMap(
          key: ValueKey(
            '${_currentPosition!.latitude.toStringAsFixed(5)},'
                '${_currentPosition!.longitude.toStringAsFixed(5)}',
          ),
          initialCameraPosition: CameraPosition(
            target: LatLng(
              _currentPosition!.latitude,
              _currentPosition!.longitude,
            ),
            zoom: 15,
          ),
          markers: _markers,
          myLocationEnabled: true,
          myLocationButtonEnabled: false,
          zoomControlsEnabled: false,
          compassEnabled: false,
          mapToolbarEnabled: false,
          rotateGesturesEnabled: false,
          tiltGesturesEnabled: false,
          scrollGesturesEnabled: false,
          zoomGesturesEnabled: false,
          liteModeEnabled: true,
          onMapCreated: (controller) {
            _mapController = controller;
          },
        ),
      ),
    );
  }

  Widget _coordRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: Colors.grey)),
        Text(
          value,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            fontFamily: 'monospace',
          ),
        ),
      ],
    );
  }

  Widget _buildLocationError() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.location_off, size: 36, color: Colors.grey[400]),
          const SizedBox(height: 8),
          const Text(
            'Não foi possível obter a localização',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14),
          ),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            onPressed: _refreshLocation,
            icon: const Icon(Icons.refresh, size: 18),
            label: const Text('Tentar novamente'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _mapController?.dispose();
    super.dispose();
  }
}
