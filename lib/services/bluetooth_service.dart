import 'dart:async';

import 'package:flutter_blue_plus/flutter_blue_plus.dart';

class BluetoothService {
  /// Verifica se o Bluetooth é suportado pelo dispositivo.
  Future<bool> requestPermissions() async {
    try {
      final supported = await FlutterBluePlus.isSupported;
      return supported;
    } catch (e) {
      return false;
    }
  }

  /// Verifica se o Bluetooth está ligado.
  Future<bool> isBluetoothOn() async {
    try {
      return FlutterBluePlus.adapterStateNow ==
          BluetoothAdapterState.on;
    } catch (e) {
      return false;
    }
  }

  /// Tenta ligar o Bluetooth.
  Future<void> turnOn() async {
    try {
      await FlutterBluePlus.turnOn();

      await FlutterBluePlus.adapterState
          .where(
            (state) => state == BluetoothAdapterState.on,
      )
          .first
          .timeout(
        const Duration(seconds: 5),
        onTimeout: () => BluetoothAdapterState.on,
      );
    } catch (e) {
      // Alguns dispositivos não permitem ligar
      // o Bluetooth automaticamente.
    }
  }

  /// Inicia o escaneamento.
  Stream<List<ScanResult>> startScan() {
    FlutterBluePlus.startScan(
      timeout: const Duration(seconds: 12),
    );

    return FlutterBluePlus.onScanResults;
  }

  /// Para o escaneamento.
  Future<void> stopScan() async {
    try {
      await FlutterBluePlus.stopScan();
    } catch (e) {
      // Ignora erros ao parar o scan.
    }
  }
}