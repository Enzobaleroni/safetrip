import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Tratamento de erros: exibe avisos simples de entender quando algo
/// falha e impede que o aplicativo feche sozinho.
class ErrorHandler {
  static void install() {
    FlutterError.onError = (details) {
      FlutterError.presentError(details);
      debugPrint('FlutterError: ${details.exceptionAsString()}');
    };

    PlatformDispatcher.instance.onError = (error, stack) {
      debugPrint('Erro não tratado: $error\n$stack');
      return true;
    };
  }

  static String friendlyMessage(Object error, {String? fallback}) {
    final raw = error.toString().toLowerCase();
    if (raw.contains('permission')) {
      return 'Permissão necessária. Abra Configurações e libere o acesso.';
    }
    if (raw.contains('location') || raw.contains('gps')) {
      return 'Não foi possível usar o GPS. Verifique se a localização está ligada.';
    }
    if (raw.contains('bluetooth')) {
      return 'Falha no Bluetooth. Confira se o recurso está ligado e autorizado.';
    }
    if (raw.contains('socket') || raw.contains('network') || raw.contains('internet')) {
      return 'Sem conexão no momento. Os dados salvos no aparelho continuam disponíveis.';
    }
    return fallback ?? 'Algo deu errado. Tente novamente. O aplicativo continua aberto.';
  }

  static void show(
      BuildContext context,
      Object error, {
        String? fallback,
      }) {
    showMessage(context, friendlyMessage(error, fallback: fallback));
  }

  static void showMessage(BuildContext context, String message) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppTheme.dangerColor,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 4),
      ),
    );
  }

  static void showSuccess(BuildContext context, String message) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppTheme.safeColor,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
      ),
    );
  }
}

