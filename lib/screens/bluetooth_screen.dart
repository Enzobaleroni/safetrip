import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';

import '../services/bluetooth_service.dart' as app_bluetooth;

class BluetoothScreen extends StatefulWidget {
  const BluetoothScreen({super.key});

  @override
  State<BluetoothScreen> createState() => _BluetoothScreenState();
}

class _BluetoothScreenState extends State<BluetoothScreen> {
  final app_bluetooth.BluetoothService _bluetoothService =
  app_bluetooth.BluetoothService();

  StreamSubscription<List<ScanResult>>? _scanSubscription;

  List<ScanResult> devices = [];

  bool scanning = false;
  bool bluetoothSupported = true;
  bool bluetoothOn = false;

  @override
  void initState() {
    super.initState();
    _checkBluetooth();
  }

  /// Verifica o estado inicial do Bluetooth.
  Future<void> _checkBluetooth() async {
    final supported =
    await _bluetoothService.requestPermissions();

    if (!mounted) return;

    setState(() {
      bluetoothSupported = supported;
    });

    if (!supported) {
      return;
    }

    final isOn = await _bluetoothService.isBluetoothOn();

    if (!mounted) return;

    setState(() {
      bluetoothOn = isOn;
    });
  }

  /// Liga o Bluetooth e inicia o escaneamento.
  Future<void> _startScan() async {
    final supported =
    await _bluetoothService.requestPermissions();

    if (!supported) {
      _showMessage(
        'Este dispositivo não suporta Bluetooth.',
      );
      return;
    }

    bool isOn = await _bluetoothService.isBluetoothOn();

    if (!isOn) {
      await _bluetoothService.turnOn();

      await Future.delayed(
        const Duration(milliseconds: 500),
      );

      isOn = await _bluetoothService.isBluetoothOn();
    }

    if (!isOn) {
      _showMessage(
        'Ative o Bluetooth para procurar dispositivos.',
      );
      return;
    }

    if (!mounted) return;

    setState(() {
      bluetoothOn = true;
      scanning = true;
      devices.clear();
    });

    await _bluetoothService.stopScan();

    await _scanSubscription?.cancel();

    _scanSubscription =
        _bluetoothService.startScan().listen(
              (results) {
            if (!mounted) return;

            setState(() {
              devices = results;
            });
          },
          onError: (error) {
            if (!mounted) return;

            setState(() {
              scanning = false;
            });

            _showMessage(
              'Erro ao procurar dispositivos.',
            );
          },
        );

    await Future.delayed(
      const Duration(seconds: 12),
    );

    if (!mounted) return;

    await _bluetoothService.stopScan();

    setState(() {
      scanning = false;
    });
  }

  /// Para o escaneamento.
  Future<void> _stopScan() async {
    await _bluetoothService.stopScan();

    if (!mounted) return;

    setState(() {
      scanning = false;
    });
  }

  /// Mostra uma mensagem na tela.
  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
      ),
    );
  }

  /// Retorna o nome do dispositivo.
  String _getDeviceName(ScanResult result) {
    final device = result.device;

    if (device.platformName.isNotEmpty) {
      return device.platformName;
    }

    if (device.advName.isNotEmpty) {
      return device.advName;
    }

    return 'Dispositivo desconhecido';
  }

  /// Retorna a intensidade do sinal.
  String _getSignalText(ScanResult result) {
    final rssi = result.rssi;

    if (rssi >= -60) {
      return 'Sinal forte';
    }

    if (rssi >= -80) {
      return 'Sinal médio';
    }

    return 'Sinal fraco';
  }

  @override
  void dispose() {
    _scanSubscription?.cancel();
    _bluetoothService.stopScan();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Bluetooth'),
        centerTitle: true,
        actions: [
          IconButton(
            onPressed: _checkBluetooth,
            icon: const Icon(Icons.refresh),
            tooltip: 'Atualizar',
          ),
        ],
      ),
      body: !bluetoothSupported
          ? _buildNotSupported()
          : _buildBluetoothContent(),
    );
  }

  Widget _buildNotSupported() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.bluetooth_disabled,
              size: 80,
              color: Colors.grey.shade500,
            ),
            const SizedBox(height: 20),
            const Text(
              'Bluetooth não disponível',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 10),
            Text(
              'Este dispositivo não suporta Bluetooth Low Energy.',
              style: TextStyle(
                fontSize: 15,
                color: Colors.grey.shade600,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBluetoothContent() {
    return Column(
      children: [
        const SizedBox(height: 20),

        /// Indicador do Bluetooth.
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: 20,
          ),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              color: bluetoothOn
                  ? Colors.blue.withOpacity(0.1)
                  : Colors.grey.withOpacity(0.1),
            ),
            child: Row(
              children: [
                Icon(
                  bluetoothOn
                      ? Icons.bluetooth
                      : Icons.bluetooth_disabled,
                  size: 35,
                  color: bluetoothOn
                      ? Colors.blue
                      : Colors.grey,
                ),
                const SizedBox(width: 15),
                Expanded(
                  child: Column(
                    crossAxisAlignment:
                    CrossAxisAlignment.start,
                    children: [
                      Text(
                        bluetoothOn
                            ? 'Bluetooth ligado'
                            : 'Bluetooth desligado',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        bluetoothOn
                            ? 'Pronto para procurar dispositivos'
                            : 'Ative o Bluetooth para continuar',
                        style: TextStyle(
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 20),

        /// Botão de escaneamento.
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: 20,
          ),
          child: SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton.icon(
              onPressed:
              scanning ? _stopScan : _startScan,
              icon: Icon(
                scanning
                    ? Icons.stop
                    : Icons.bluetooth_searching,
              ),
              label: Text(
                scanning
                    ? 'Parar procura'
                    : 'Procurar dispositivos',
              ),
            ),
          ),
        ),

        const SizedBox(height: 20),

        /// Título da lista.
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: 20,
          ),
          child: Row(
            children: [
              const Text(
                'Dispositivos encontrados',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              if (scanning)
                const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                  ),
                ),
            ],
          ),
        ),

        const SizedBox(height: 10),

        /// Lista de dispositivos.
        Expanded(
          child: devices.isEmpty
              ? _buildEmptyState()
              : ListView.builder(
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
            ),
            itemCount: devices.length,
            itemBuilder: (context, index) {
              final result = devices[index];

              return _buildDeviceCard(result);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              scanning
                  ? Icons.bluetooth_searching
                  : Icons.bluetooth_disabled,
              size: 70,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 15),
            Text(
              scanning
                  ? 'Procurando dispositivos...'
                  : 'Nenhum dispositivo encontrado',
              style: TextStyle(
                fontSize: 17,
                color: Colors.grey.shade600,
              ),
              textAlign: TextAlign.center,
            ),
            if (!scanning) ...[
              const SizedBox(height: 8),
              Text(
                'Toque em "Procurar dispositivos" para iniciar.',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey.shade500,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildDeviceCard(ScanResult result) {
    final device = result.device;
    final name = _getDeviceName(result);
    final signal = _getSignalText(result);

    return Card(
      margin: const EdgeInsets.symmetric(
        vertical: 6,
      ),
      child: ListTile(
        leading: CircleAvatar(
          child: const Icon(
            Icons.bluetooth,
          ),
        ),
        title: Text(
          name,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment:
          CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(
              device.remoteId.toString(),
            ),
            const SizedBox(height: 3),
            Text(
              '$signal • RSSI: ${result.rssi}',
            ),
          ],
        ),
        isThreeLine: true,
        trailing: const Icon(
          Icons.chevron_right,
        ),
        onTap: () {
          _showMessage(
            'Dispositivo selecionado: $name',
          );
        },
      ),
    );
  }
}