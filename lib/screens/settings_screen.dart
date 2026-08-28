import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import '../services/permission_service.dart';
import '../theme/app_theme.dart';
import '../theme/theme_controller.dart';
import '../utils/error_handler.dart';

/// Tela de cadastro/configuração e de configurações/permissões:
/// ajusta parâmetros operacionais do app (tema) e gerencia as
/// preferências gerais do usuário, liberando acessos do dispositivo
/// (câmera, localização, fotos, Bluetooth, notificações).
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final PermissionService _permissionService = PermissionService();
  PermissionSnapshot? _snapshot;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    setState(() => _loading = true);
    try {
      final snapshot = await _permissionService.snapshot();
      if (mounted) {
        setState(() {
          _snapshot = snapshot;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        ErrorHandler.show(context, e);
      }
    }
  }

  Future<void> _request(Permission permission, String label) async {
    try {
      final granted = await _permissionService.request(permission);
      if (!mounted) return;
      if (granted) {
        ErrorHandler.showSuccess(context, '$label liberado.');
      } else {
        ErrorHandler.showMessage(
          context,
          '$label ainda não foi liberado. Você pode conceder nas configurações do aparelho.',
        );
      }
      await _refresh();
    } catch (e) {
      if (mounted) ErrorHandler.show(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeController = ThemeControllerScope.of(context);
    final snapshot = _snapshot;

    return Scaffold(
      appBar: AppBar(
        title: const Column(
          children: [
            Text('Configurações'),
            Text(
              'Preferências e permissões',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w400),
            ),
          ],
        ),
      ),
      body: _loading && snapshot == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Aparência',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          SegmentedButton<ThemeMode>(
            segments: const [
              ButtonSegment(
                value: ThemeMode.system,
                label: Text('Sistema'),
                icon: Icon(Icons.phone_android),
              ),
              ButtonSegment(
                value: ThemeMode.light,
                label: Text('Claro'),
                icon: Icon(Icons.light_mode),
              ),
              ButtonSegment(
                value: ThemeMode.dark,
                label: Text('Escuro'),
                icon: Icon(Icons.dark_mode),
              ),
            ],
            selected: {themeController.mode},
            onSelectionChanged: (value) {
              themeController.setMode(value.first);
              setState(() {});
            },
          ),
          const SizedBox(height: 24),
          Text(
            'Acessos do aparelho',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Libere localização, câmera, fotos, Bluetooth e notificações para o SafeTrip funcionar offline e no dia a dia.',
            style: TextStyle(color: Colors.grey[700]),
          ),
          const SizedBox(height: 12),
          _permissionTile(
            'Localização',
            'GPS para mapa e check-in',
            Icons.my_location,
            snapshot?.location ?? false,
                () => _request(Permission.location, 'Localização'),
          ),
          _permissionTile(
            'Câmera',
            'Fotos no cadastro e no check-in',
            Icons.photo_camera,
            snapshot?.camera ?? false,
                () => _request(Permission.camera, 'Câmera'),
          ),
          _permissionTile(
            'Fotos e arquivos',
            'Escolher imagem da galeria',
            Icons.photo_library,
            snapshot?.photos ?? false,
                () => _request(Permission.photos, 'Galeria'),
          ),
          _permissionTile(
            'Bluetooth',
            'Encontrar dispositivos próximos',
            Icons.bluetooth,
            snapshot?.bluetooth ?? false,
                () => _request(Permission.bluetoothScan, 'Bluetooth'),
          ),
          _permissionTile(
            'Notificações',
            'Avisos do aplicativo neste aparelho',
            Icons.notifications_outlined,
            snapshot?.notifications ?? false,
                () => _request(Permission.notification, 'Notificações'),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: openAppSettings,
            icon: const Icon(Icons.open_in_new),
            label: const Text('Abrir configurações do sistema'),
          ),
        ],
      ),
    );
  }

  Widget _permissionTile(
      String title,
      String subtitle,
      IconData icon,
      bool granted,
      VoidCallback onRequest,
      ) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Icon(
          icon,
          color: granted ? AppTheme.safeColor : Colors.orange,
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(subtitle),
        trailing: granted
            ? const Text('Liberado', style: TextStyle(color: AppTheme.safeColor))
            : TextButton(
          onPressed: onRequest,
          child: const Text('Liberar'),
        ),
      ),
    );
  }
}

class ThemeControllerScope extends InheritedNotifier<ThemeController> {
  const ThemeControllerScope({
    super.key,
    required ThemeController controller,
    required super.child,
  }) : super(notifier: controller);

  static ThemeController of(BuildContext context) {
    final scope =
    context.dependOnInheritedWidgetOfExactType<ThemeControllerScope>();
    assert(scope != null, 'ThemeControllerScope não encontrado');
    return scope!.notifier!;
  }
}
