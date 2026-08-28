import 'dart:convert';

class SafeLocation {
  final String id;
  final String name;
  final double latitude;
  final double longitude;
  final DateTime dateTime;
  final String? photoPath;
  final bool isSafeCheckIn;
  final String? notes;

  SafeLocation({
    required this.id,
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.dateTime,
    this.photoPath,
    this.isSafeCheckIn = false,
    this.notes,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'latitude': latitude,
      'longitude': longitude,
      'dateTime': dateTime.toIso8601String(),
      'photoPath': photoPath,
      'isSafeCheckIn': isSafeCheckIn,
      'notes': notes,
    };
  }

  factory SafeLocation.fromMap(Map<String, dynamic> map) {
    return SafeLocation(
      id: map['id'] as String,
      name: map['name'] as String,
      latitude: map['latitude'] as double,
      longitude: map['longitude'] as double,
      dateTime: DateTime.parse(map['dateTime'] as String),
      photoPath: map['photoPath'] as String?,
      isSafeCheckIn: map['isSafeCheckIn'] as bool? ?? false,
      notes: map['notes'] as String?,
    );
  }

  String toJson() => json.encode(toMap());

  factory SafeLocation.fromJson(String source) =>
      SafeLocation.fromMap(json.decode(source) as Map<String, dynamic>);

  SafeLocation copyWith({
    String? id,
    String? name,
    double? latitude,
    double? longitude,
    DateTime? dateTime,
    String? photoPath,
    bool? isSafeCheckIn,
    String? notes,
  }) {
    return SafeLocation(
      id: id ?? this.id,
      name: name ?? this.name,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      dateTime: dateTime ?? this.dateTime,
      photoPath: photoPath ?? this.photoPath,
      isSafeCheckIn: isSafeCheckIn ?? this.isSafeCheckIn,
      notes: notes ?? this.notes,
    );
  }
}
