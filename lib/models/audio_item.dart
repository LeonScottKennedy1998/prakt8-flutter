class AudioItem {
  final int? id;
  final String title;
  final String url;
  final DateTime createdAt;

  AudioItem({
    this.id,
    required this.title,
    required this.url,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'url': url,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory AudioItem.fromMap(Map<String, dynamic> map) {
    return AudioItem(
      id: map['id'],
      title: map['title'],
      url: map['url'],
      createdAt: DateTime.parse(map['created_at']),
    );
  }
}