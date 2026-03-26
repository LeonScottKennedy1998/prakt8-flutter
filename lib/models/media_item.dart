class MediaItem {
  final int? id;
  final String path;
  final String type;
  final double latitude;
  final double longitude;
  final DateTime createdAt;

  MediaItem({
    this.id,
    required this.path,
    required this.type,
    required this.latitude,
    required this.longitude,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'path': path,
      'type': type,
      'latitude': latitude,
      'longitude': longitude,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory MediaItem.fromMap(Map<String, dynamic> map) {
    return MediaItem(
      id: map['id'],
      path: map['path'],
      type: map['type'],
      latitude: map['latitude'],
      longitude: map['longitude'],
      createdAt: DateTime.parse(map['created_at']),
    );
  }
}