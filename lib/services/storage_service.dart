import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/safe_location.dart';

/// Persistência local: salva informações diretamente no aparelho
/// (via SharedPreferences) para permitir o uso offline e carregamento
/// rápido do app.
class StorageService {
  static const String _locationsKey = 'safe_locations';
  static const String _themeKey = 'theme_mode';
  static const String _lastLatKey = 'last_lat';
  static const String _lastLngKey = 'last_lng';
  static const String _lastAccKey = 'last_acc';
  static const String _lastTimeKey = 'last_time';

  Future<void> saveLocations(List<SafeLocation> locations) async {
    final prefs = await SharedPreferences.getInstance();
    final List<String> jsonList =
    locations.map((loc) => loc.toJson()).toList();
    await prefs.setStringList(_locationsKey, jsonList);
  }

  Future<List<SafeLocation>> loadLocations() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final List<String>? jsonList = prefs.getStringList(_locationsKey);

      if (jsonList == null || jsonList.isEmpty) {
        return [];
      }

      return jsonList
          .map((json) => SafeLocation.fromJson(json))
          .toList()
        ..sort((a, b) => b.dateTime.compareTo(a.dateTime));
    } catch (e) {
      debugPrint('Falha ao carregar locais: $e');
      return [];
    }
  }

  Future<void> addLocation(SafeLocation location) async {
    final locations = await loadLocations();
    locations.add(location);
    await saveLocations(locations);
  }

  Future<void> removeLocation(String id) async {
    final locations = await loadLocations();
    locations.removeWhere((loc) => loc.id == id);
    await saveLocations(locations);
  }

  Future<void> updateLocation(SafeLocation updated) async {
    final locations = await loadLocations();
    final index = locations.indexWhere((loc) => loc.id == updated.id);
    if (index != -1) {
      locations[index] = updated;
      await saveLocations(locations);
    }
  }

  Future<void> clearAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_locationsKey);
  }

  Future<void> saveThemeMode(ThemeMode mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_themeKey, mode.name);
  }

  Future<ThemeMode> loadThemeMode() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final value = prefs.getString(_themeKey);
      return ThemeMode.values.firstWhere(
            (m) => m.name == value,
        orElse: () => ThemeMode.system,
      );
    } catch (_) {
      return ThemeMode.system;
    }
  }

  Future<void> saveLastPosition(Position position) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_lastLatKey, position.latitude);
    await prefs.setDouble(_lastLngKey, position.longitude);
    await prefs.setDouble(_lastAccKey, position.accuracy);
    await prefs.setInt(_lastTimeKey, position.timestamp.millisecondsSinceEpoch);
  }

  Future<Position?> loadLastPosition() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final lat = prefs.getDouble(_lastLatKey);
      final lng = prefs.getDouble(_lastLngKey);
      if (lat == null || lng == null) return null;

      final acc = prefs.getDouble(_lastAccKey) ?? 0;
      final timeMs = prefs.getInt(_lastTimeKey) ??
          DateTime.now().millisecondsSinceEpoch;

      return Position(
        latitude: lat,
        longitude: lng,
        timestamp: DateTime.fromMillisecondsSinceEpoch(timeMs),
        accuracy: acc,
        altitude: 0,
        altitudeAccuracy: 0,
        heading: 0,
        headingAccuracy: 0,
        speed: 0,
        speedAccuracy: 0,
      );
    } catch (e) {
      debugPrint('Falha ao carregar última posição: $e');
      return null;
    }
  }
}
