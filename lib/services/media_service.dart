import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;

class MediaService {
  final ImagePicker _picker = ImagePicker();

  /// Solicita permissão de câmera
  Future<bool> requestCameraPermission() async {
    final status = await Permission.camera.request();
    return status.isGranted;
  }

  /// Solicita permissão de galeria / armazenamento
  Future<bool> requestGalleryPermission() async {
    if (Platform.isAndroid) {
      // Android 13+ usa READ_MEDIA_IMAGES
      final status = await Permission.photos.request();
      if (status.isGranted) return true;

      // Fallback para versões mais antigas
      final storageStatus = await Permission.storage.request();
      return storageStatus.isGranted;
    }
    return true;
  }

  /// Tira uma foto com a câmera
  Future<File?> takePhoto() async {
    final hasPermission = await requestCameraPermission();
    if (!hasPermission) {
      return null;
    }

    try {
      final XFile? photo = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
        maxWidth: 1920,
        maxHeight: 1080,
      );

      if (photo == null) return null;

      // Salva em diretório permanente do app
      return await _saveToAppDirectory(File(photo.path));
    } catch (e) {
      return null;
    }
  }

  /// Seleciona uma imagem da galeria
  Future<File?> pickFromGallery() async {
    final hasPermission = await requestGalleryPermission();
    if (!hasPermission) {
      return null;
    }

    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1920,
        maxHeight: 1080,
      );

      if (image == null) return null;

      return await _saveToAppDirectory(File(image.path));
    } catch (e) {
      return null;
    }
  }

  /// Copia a imagem para o diretório de documentos do aplicativo
  /// (garante que a foto não seja deletada pelo sistema)
  Future<File> _saveToAppDirectory(File source) async {
    final Directory appDir = await getApplicationDocumentsDirectory();
    final String fileName =
        'safetrip_${DateTime.now().millisecondsSinceEpoch}${path.extension(source.path)}';
    final String newPath = path.join(appDir.path, fileName);
    return await source.copy(newPath);
  }
}
