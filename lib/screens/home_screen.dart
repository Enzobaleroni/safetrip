import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/safe_location.dart';
import '../services/permission_service.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../utils/error_handler.dart';
import 'add_location_screen.dart';
import 'bluetooth_screen.dart';
import 'locations_list_screen.dart';
import 'map_screen.dart';
import 'settings_screen.dart';

/// Tela inicial: apresenta o acesso rápido, resumo de status ou menu
/// principal do sistema.
///
/// Objetivos de design desta tela:
/// - Economizar tempo: evita cliques desnecessários no dia a dia.
/// - Dar visibilidade: mostra o que é mais urgente logo na entrada.
/// - Orientar o usuário: deixa claro onde ele está e para onde pode ir.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final StorageService _storage = StorageService();
  final PermissionService _permissions = PermissionService();

  List<SafeLocation> _locations = [];
  PermissionSnapshot? _permissionSnapshot;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final locations = await _storage.loadLocations();
      final snapshot = await _permissions.snapshot();
      if (!mounted) return;
      setState(() {
        _locations = locations;
        _permissionSnapshot = snapshot;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ErrorHandler.show(context, e, fallback: 'Não foi possível atualizar o resumo.');
    }
  }

  SafeLocation? get _lastCheckIn {
    for (final loc in _locations) {
      if (loc.isSafeCheckIn) return loc;
    }
    return null;
  }

  int get _safeCount => _locations.where((l) => l.isSafeCheckIn).length;

  void _open(Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen)).then((_) {
      _load();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Column(
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.shield, size: 22),
                SizedBox(width: 8),
                Text('SafeTrip'),
              ],
            ),
            Text(
              'Início',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w400),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'Configurações e permissões',
            onPressed: () => _open(const SettingsScreen()),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            Text(
              'Você está no início. Use os atalhos para agir rápido ou o menu para ir a qualquer tela.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Colors.grey[700],
              ),
            ),
            const SizedBox(height: 16),
            _buildStatusSummary(),
            const SizedBox(height: 20),
            Text(
              'Acesso rápido',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            _buildQuickAccess(),
            const SizedBox(height: 20),
            Text(
              'Menu principal',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            _menuTile(
              Icons.map,
              'Mapa e check-in',
              'Localização, mapa e botão de local seguro',
                  () => _open(const MapScreen()),
            ),
            _menuTile(
              Icons.list_alt,
              'Meus locais',
              'Lista, busca e detalhes dos registros',
                  () => _open(const LocationsListScreen()),
            ),
            _menuTile(
              Icons.add_location_alt,
              'Cadastrar local',
              'Formulário para criar um novo registro',
                  () => _open(const AddLocationScreen()),
            ),
            _menuTile(
              Icons.bluetooth,
              'Bluetooth',
              'Dispositivos próximos',
                  () => _open(const BluetoothScreen()),
            ),
            _menuTile(
              Icons.settings,
              'Configurações e permissões',
              'Aparência e acessos do aparelho',
                  () => _open(const SettingsScreen()),
            ),
          ],
        ),
      ),
    );
  }

  /// Resumo de status: contadores e avisos que mostram a situação atual
  /// do sistema ou de tarefas pendentes.
  Widget _buildStatusSummary() {
    final last = _lastCheckIn;
    final perms = _permissionSnapshot;
    final pending = perms == null ? 0 : perms.total - perms.grantedCount;

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _statCard(
                'Locais salvos',
                '${_locations.length}',
                Icons.place,
                AppTheme.primaryColor,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _statCard(
                'Check-ins',
                '$_safeCount',
                Icons.verified_user,
                AppTheme.safeColor,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Card(
          child: ListTile(
            leading: Icon(
              pending == 0 ? Icons.check_circle : Icons.warning_amber_rounded,
              color: pending == 0 ? AppTheme.safeColor : Colors.orange,
            ),
            title: Text(
              pending == 0
                  ? 'Permissões em dia'
                  : '$pending permissão(ões) pendente(s)',
            ),
            subtitle: Text(
              last == null
                  ? 'Nenhum check-in seguro ainda'
                  : 'Último check-in: ${DateFormat('dd/MM HH:mm').format(last.dateTime)}',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _open(const SettingsScreen()),
          ),
        ),
      ],
    );
  }

  Widget _statCard(String label, String value, IconData icon, Color color) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
        child: Column(
          children: [
            Icon(icon, color: color),
            const SizedBox(height: 8),
            Text(
              value,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(label, style: TextStyle(color: Colors.grey[600], fontSize: 12)),
          ],
        ),
      ),
    );
  }

  /// Acesso rápido: atalhos para criar novos registros, buscar itens
  /// ou abrir ferramentas muito usadas.
  Widget _buildQuickAccess() {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 1.55,
      children: [
        _quickButton(
          Icons.verified_user,
          'Local seguro',
          AppTheme.safeColor,
              () => _open(const MapScreen()),
        ),
        _quickButton(
          Icons.add_location_alt,
          'Novo local',
          AppTheme.primaryColor,
              () => _open(const AddLocationScreen()),
        ),
        _quickButton(
          Icons.search,
          'Buscar',
          Colors.deepPurple,
              () => _open(const LocationsListScreen(startWithSearch: true)),
        ),
        _quickButton(
          Icons.bluetooth_searching,
          'Bluetooth',
          Colors.blueGrey,
              () => _open(const BluetoothScreen()),
        ),
      ],
    );
  }

  Widget _quickButton(IconData icon, String label, Color color, VoidCallback onTap) {
    return Material(
      color: color.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: color, size: 28),
              const SizedBox(height: 8),
              Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(fontWeight: FontWeight.w600, color: color),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Menu principal: links organizados para navegar por todas as telas
  /// disponíveis no app.
  Widget _menuTile(IconData icon, String title, String subtitle, VoidCallback onTap) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Icon(icon, color: AppTheme.primaryColor),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
