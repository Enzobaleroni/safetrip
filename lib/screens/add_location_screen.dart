import 'dart:io';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:uuid/uuid.dart';
import '../models/safe_location.dart';
import '../services/location_service.dart';
import '../services/storage_service.dart';
import '../services/media_service.dart';
import '../theme/app_theme.dart';
import '../utils/error_handler.dart';

/// Tela de cadastro/configuração: usa formulário para criar ou editar
/// os dados de um local (nome, observações, localização e foto).
class AddLocationScreen extends StatefulWidget {
  final Position? initialPosition;
  final SafeLocation? existing;

  const AddLocationScreen({
    super.key,
    this.initialPosition,
    this.existing,
  });

  @override
  State<AddLocationScreen> createState() => _AddLocationScreenState();
}

class _AddLocationScreenState extends State<AddLocationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _notesController = TextEditingController();

  final LocationService _locationService = LocationService();
  final StorageService _storageService = StorageService();
  final MediaService _mediaService = MediaService();

  Position? _position;
  File? _photo;
  bool _isLoading = false;
  bool _isGettingLocation = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    if (existing != null) {
      _nameController.text = existing.name;
      _notesController.text = existing.notes ?? '';
      _position = Position(
        latitude: existing.latitude,
        longitude: existing.longitude,
        timestamp: existing.dateTime,
        accuracy: 0,
        altitude: 0,
        altitudeAccuracy: 0,
        heading: 0,
        headingAccuracy: 0,
        speed: 0,
        speedAccuracy: 0,
      );
      if (existing.photoPath != null) {
        _photo = File(existing.photoPath!);
      }
    } else {
      _position = widget.initialPosition;
      if (_position == null) {
        _getCurrentLocation();
      }
    }
  }

  bool get _isEditing => widget.existing != null;

  Future<void> _getCurrentLocation() async {
    setState(() => _isGettingLocation = true);
    final pos = await _locationService.getCurrentPosition();
    if (mounted) {
      setState(() {
        _position = pos;
        _isGettingLocation = false;
      });
    }
  }

  Future<void> _takePhoto() async {
    final photo = await _mediaService.takePhoto();
    if (photo != null && mounted) {
      setState(() => _photo = photo);
    }
  }

  Future<void> _pickFromGallery() async {
    final image = await _mediaService.pickFromGallery();
    if (image != null && mounted) {
      setState(() => _photo = image);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_position == null) {
      ErrorHandler.showMessage(
        context,
        'Localização necessária. Atualize o GPS ou libere a permissão nas Configurações.',
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final location = SafeLocation(
        id: widget.existing?.id ?? const Uuid().v4(),
        name: _nameController.text.trim(),
        latitude: _position!.latitude,
        longitude: _position!.longitude,
        dateTime: widget.existing?.dateTime ?? DateTime.now(),
        photoPath: _photo?.path,
        isSafeCheckIn: widget.existing?.isSafeCheckIn ?? false,
        notes: _notesController.text.trim().isEmpty
            ? null
            : _notesController.text.trim(),
      );

      if (_isEditing) {
        await _storageService.updateLocation(location);
      } else {
        await _storageService.addLocation(location);
      }

      if (mounted) {
        Navigator.pop(context, location);
      }
    } catch (e) {
      if (mounted) {
        ErrorHandler.show(
          context,
          e,
          fallback: 'Não foi possível salvar o local. Os dados anteriores foram mantidos.',
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Editar local' : 'Cadastrar local'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Nome do local
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Nome do local *',
                  hintText: 'Ex: Hotel, Estação, Hospital...',
                  prefixIcon: Icon(Icons.place),
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Informe um nome para o local';
                  }
                  return null;
                },
                textCapitalization: TextCapitalization.sentences,
              ),
              const SizedBox(height: 16),

              // Observações
              TextFormField(
                controller: _notesController,
                decoration: const InputDecoration(
                  labelText: 'Observações (opcional)',
                  prefixIcon: Icon(Icons.notes),
                  border: OutlineInputBorder(),
                ),
                maxLines: 3,
                textCapitalization: TextCapitalization.sentences,
              ),
              const SizedBox(height: 24),

              // Localização
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Localização',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          if (_isGettingLocation)
                            const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          else
                            IconButton(
                              icon: const Icon(Icons.refresh),
                              onPressed: _getCurrentLocation,
                              tooltip: 'Atualizar localização',
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      if (_position != null) ...[
                        Text(
                          'Lat: ${_position!.latitude.toStringAsFixed(6)}',
                          style: const TextStyle(fontFamily: 'monospace'),
                        ),
                        Text(
                          'Lng: ${_position!.longitude.toStringAsFixed(6)}',
                          style: const TextStyle(fontFamily: 'monospace'),
                        ),
                      ] else
                        const Text(
                          'Aguardando localização...',
                          style: TextStyle(color: Colors.grey),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Foto
              const Text(
                'Foto do local',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const SizedBox(height: 12),
              if (_photo != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.file(
                    _photo!,
                    height: 200,
                    width: double.infinity,
                    fit: BoxFit.cover,
                  ),
                )
              else
                Container(
                  height: 160,
                  decoration: BoxDecoration(
                    color: Colors.grey[200],
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey[300]!),
                  ),
                  child: const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.photo_camera, size: 48, color: Colors.grey),
                        SizedBox(height: 8),
                        Text('Nenhuma foto selecionada',
                            style: TextStyle(color: Colors.grey)),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _takePhoto,
                      icon: const Icon(Icons.camera_alt),
                      label: const Text('Câmera'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _pickFromGallery,
                      icon: const Icon(Icons.photo_library),
                      label: const Text('Galeria'),
                    ),
                  ),
                ],
              ),
              if (_photo != null) ...[
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: () => setState(() => _photo = null),
                  icon: const Icon(Icons.delete, color: AppTheme.dangerColor),
                  label: const Text('Remover foto',
                      style: TextStyle(color: AppTheme.dangerColor)),
                ),
              ],
              const SizedBox(height: 32),

              // Botão salvar
              ElevatedButton(
                onPressed: _isLoading ? null : _save,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: _isLoading
                    ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
                    : Text(
                  _isEditing ? 'Salvar alterações' : 'Salvar local',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _notesController.dispose();
    super.dispose();
  }
}
