import 'package:flutter/material.dart';
import '../services/storage_service.dart';

/// Controla o tema do app (claro / escuro / sistema) e persiste
/// a escolha do usuário localmente via [StorageService].
class ThemeController extends ChangeNotifier {
  ThemeController(this._storage);

  final StorageService _storage;

  ThemeMode _mode = ThemeMode.system;
  ThemeMode get mode => _mode;

  /// Carrega o tema salvo (chamar uma vez, antes do runApp).
  Future<void> load() async {
    _mode = await _storage.loadThemeMode();
    notifyListeners();
  }

  /// Atualiza o tema em memória e persiste a escolha.
  Future<void> setMode(ThemeMode mode) async {
    if (_mode == mode) return;
    _mode = mode;
    notifyListeners();
    await _storage.saveThemeMode(mode);
  }
}

/// Disponibiliza o [ThemeController] para toda a árvore de widgets,
/// permitindo que qualquer tela leia ou altere o tema atual via
/// `ThemeControllerScope.of(context)`.
class ThemeControllerScope extends InheritedNotifier<ThemeController> {
  const ThemeControllerScope({
    super.key,
    required ThemeController controller,
    required super.child,
  }) : super(notifier: controller);

  static ThemeController of(BuildContext context) {
    final scope =
    context.dependOnInheritedWidgetOfExactType<ThemeControllerScope>();
    assert(scope != null, 'ThemeControllerScope não encontrado na árvore de widgets');
    return scope!.notifier!;
  }
}
