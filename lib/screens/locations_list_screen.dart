import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/safe_location.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import 'location_detail_screen.dart';

class LocationsListScreen extends StatefulWidget {
  /// Se true, a tela já abre com o campo de busca em foco.
  final bool startWithSearch;

  const LocationsListScreen({super.key, this.startWithSearch = false});

  @override
  State<LocationsListScreen> createState() => _LocationsListScreenState();
}

class _LocationsListScreenState extends State<LocationsListScreen> {
  final StorageService _storageService = StorageService();
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();

  List<SafeLocation> _locations = [];
  bool _isLoading = true;
  bool _isSearching = false;

  @override
  void initState() {
    super.initState();
    _isSearching = widget.startWithSearch;
    _loadLocations();
    if (widget.startWithSearch) {
      // Foca o campo de busca assim que a tela é montada
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _searchFocusNode.requestFocus();
      });
    }
  }

  Future<void> _loadLocations() async {
    setState(() => _isLoading = true);
    final locations = await _storageService.loadLocations();
    if (mounted) {
      setState(() {
        _locations = locations;
        _isLoading = false;
      });
    }
  }

  List<SafeLocation> get _filteredLocations {
    final query = _searchController.text.trim().toLowerCase();
    if (query.isEmpty) return _locations;
    return _locations.where((loc) {
      final nameMatch = loc.name.toLowerCase().contains(query);
      final notesMatch = loc.notes?.toLowerCase().contains(query) ?? false;
      return nameMatch || notesMatch;
    }).toList();
  }

  Future<void> _deleteLocation(SafeLocation location) async {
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
            style: TextButton.styleFrom(foregroundColor: AppTheme.dangerColor),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await _storageService.removeLocation(location.id);
      _loadLocations();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Local excluído'),
            backgroundColor: AppTheme.safeColor,
          ),
        );
      }
    }
  }

  void _toggleSearch() {
    setState(() {
      _isSearching = !_isSearching;
      if (!_isSearching) {
        _searchController.clear();
      }
    });
    if (_isSearching) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _searchFocusNode.requestFocus();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: _isSearching
            ? TextField(
          controller: _searchController,
          focusNode: _searchFocusNode,
          autofocus: true,
          style: const TextStyle(color: Colors.white),
          cursorColor: Colors.white,
          decoration: const InputDecoration(
            hintText: 'Buscar por nome ou observação...',
            hintStyle: TextStyle(color: Colors.white70),
            border: InputBorder.none,
          ),
          onChanged: (_) => setState(() {}),
        )
            : const Text('Meus Locais'),
        actions: [
          IconButton(
            icon: Icon(_isSearching ? Icons.close : Icons.search),
            tooltip: _isSearching ? 'Fechar busca' : 'Buscar',
            onPressed: _toggleSearch,
          ),
          if (!_isSearching)
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: _loadLocations,
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _filteredLocations.isEmpty
          ? _buildEmptyState()
          : RefreshIndicator(
        onRefresh: _loadLocations,
        child: ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: _filteredLocations.length,
          itemBuilder: (context, index) {
            final loc = _filteredLocations[index];
            return _buildLocationCard(loc);
          },
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    final hasQuery = _searchController.text.trim().isNotEmpty;
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            hasQuery ? Icons.search_off : Icons.place_outlined,
            size: 80,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            hasQuery ? 'Nenhum resultado encontrado' : 'Nenhum local cadastrado',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 8),
          Text(
            hasQuery
                ? 'Tente buscar por outro termo'
                : 'Adicione locais importantes ou\nuse o botão de check-in seguro',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey[600]),
          ),
        ],
      ),
    );
  }

  Widget _buildLocationCard(SafeLocation loc) {
    final dateStr = DateFormat('dd/MM/yyyy').format(loc.dateTime);
    final timeStr = DateFormat('HH:mm').format(loc.dateTime);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => LocationDetailScreen(location: loc),
            ),
          );
          _loadLocations(); // recarrega caso tenha sido editado/excluído
        },
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              // Miniatura da foto ou ícone
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: loc.photoPath != null && File(loc.photoPath!).existsSync()
                    ? Image.file(
                  File(loc.photoPath!),
                  width: 70,
                  height: 70,
                  fit: BoxFit.cover,
                )
                    : Container(
                  width: 70,
                  height: 70,
                  color: loc.isSafeCheckIn
                      ? AppTheme.safeColor.withOpacity(0.15)
                      : AppTheme.primaryColor.withOpacity(0.15),
                  child: Icon(
                    loc.isSafeCheckIn
                        ? Icons.verified_user
                        : Icons.place,
                    color: loc.isSafeCheckIn
                        ? AppTheme.safeColor
                        : AppTheme.primaryColor,
                    size: 32,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              // Informações
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            loc.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (loc.isSafeCheckIn)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.safeColor.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Text(
                              'SEGURO',
                              style: TextStyle(
                                color: AppTheme.safeColor,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$dateStr às $timeStr',
                      style: TextStyle(color: Colors.grey[600], fontSize: 13),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${loc.latitude.toStringAsFixed(5)}, ${loc.longitude.toStringAsFixed(5)}',
                      style: TextStyle(
                        color: Colors.grey[500],
                        fontSize: 12,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ],
                ),
              ),
              // Botão excluir
              IconButton(
                icon: const Icon(Icons.delete_outline, color: AppTheme.dangerColor),
                onPressed: () => _deleteLocation(loc),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }
}
