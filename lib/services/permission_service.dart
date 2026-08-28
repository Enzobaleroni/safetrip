import 'package:permission_handler/permission_handler.dart';

class PermissionSnapshot {
  final bool location;
  final bool camera;
  final bool photos;
  final bool bluetooth;
  final bool notifications;

  const PermissionSnapshot({
    required this.location,
    required this.camera,
    required this.photos,
    required this.bluetooth,
    required this.notifications,
  });

  int get grantedCount =>
      [location, camera, photos, bluetooth, notifications].where((v) => v).length;

  int get total => 5;

  bool get allGranted => grantedCount == total;
}

class PermissionService {
  Future<PermissionSnapshot> snapshot() async {
    final location = await Permission.location.isGranted ||
        await Permission.locationWhenInUse.isGranted;
    final camera = await Permission.camera.isGranted;
    final photos =
        await Permission.photos.isGranted || await Permission.storage.isGranted;
    final bluetooth = await Permission.bluetoothScan.isGranted ||
        await Permission.bluetooth.isGranted;
    final notifications = await Permission.notification.isGranted;

    return PermissionSnapshot(
      location: location,
      camera: camera,
      photos: photos,
      bluetooth: bluetooth,
      notifications: notifications,
    );
  }

  Future<bool> request(Permission permission) async {
    final status = await permission.request();
    if (status.isPermanentlyDenied) {
      await openAppSettings();
    }
    return status.isGranted;
  }
}
