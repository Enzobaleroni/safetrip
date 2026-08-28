import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart' as latlong;
import '../services/location_service.dart';
import '../theme/app_theme.dart';
import '../utils/error_handler.dart';

/// Exibe o mapa em tela cheia, com todos os gestos liberados
/// (arrastar, zoom por pinça, duplo toque) e atualização de
/// localização em tempo real via stream de GPS.
class FullscreenMapScreen extends StatefulWidget {
  final double latitude;
  final double longitude;
  final String title;
  final String markerLabel;

  const FullscreenMapScreen({
    super.key,
    required this.latitude,
    required this.longitude,
    this.title = 'Mapa',
    this.markerLabel = 'Local',
  });

  @override
  State<FullscreenMapScreen> createState() => _FullscreenMapScreenState();
}

class _FullscreenMapScreenState extends State<FullscreenMapScreen> {
  final MapController _mapController = MapController();
  final LocationService _locationService = LocationService();

  late latlong.LatLng _current = latlong.LatLng(
    widget.latitude,
    widget.longitude,
  );

  StreamSubscription<Position>? _positionSubscription;
  bool _followMe = true;

  @override
  void initState() {
    super.initState();
    _positionSubscription = _locationService.getPositionStream().listen(
          (position) {
        if (!mounted) return;
        setState(() {
          _current = latlong.LatLng(position.latitude, position.longitude);
        });
        if (_followMe) {
          _mapController.move(_current, _mapController.camera.zoom);
        }
      },
      onError: (e) {
        if (mounted) ErrorHandler.show(context, e);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _current,
              initialZoom: 15,
              minZoom: 3,
              maxZoom: 19,
              interactionOptions: const InteractionOptions(
                flags: InteractiveFlag.all,
              ),
              onPositionChanged: (camera, hasGesture) {
                if (hasGesture && _followMe) {
                  setState(() => _followMe = false);
                }
              },
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.seuapp.safetrip',
              ),
              MarkerLayer(
                markers: [
                  Marker(
                    point: _current,
                    width: 46,
                    height: 46,
                    child: Icon(
                      Icons.location_on,
                      color: AppTheme.primaryColor,
                      size: 46,
                    ),
                  ),
                ],
              ),
              RichAttributionWidget(
                alignment: AttributionAlignment.bottomLeft,
                attributions: [
                  TextSourceAttribution('© OpenStreetMap', onTap: () {}),
                ],
              ),
            ],
          ),
          Positioned(
            right: 16,
            bottom: 16,
            child: FloatingActionButton(
              heroTag: 'fullscreen_follow',
              backgroundColor:
              _followMe ? AppTheme.primaryColor : Colors.white,
              foregroundColor: _followMe ? Colors.white : AppTheme.primaryColor,
              tooltip: _followMe
                  ? 'Seguindo sua localização'
                  : 'Centralizar e seguir novamente',
              onPressed: () {
                setState(() => _followMe = true);
                _mapController.move(_current, _mapController.camera.zoom);
              },
              child: Icon(
                _followMe ? Icons.my_location : Icons.location_searching,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _positionSubscription?.cancel();
    _mapController.dispose();
    super.dispose();
  }
}
