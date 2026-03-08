class Track {
  const Track({
    required this.id,
    required this.name,
    required this.artistName,
    required this.audioUrl,
    required this.imageUrl,
    required this.durationSec,
  });

  final String id;
  final String name;
  final String artistName;
  final String audioUrl;
  final String imageUrl;
  final int durationSec;

  Duration get duration => Duration(seconds: durationSec);

  factory Track.fromJson(Map<String, dynamic> json) {
    final dynamic durationRaw = json['duration'];

    return Track(
      id: _asString(json['id'], fallback: DateTime.now().microsecondsSinceEpoch.toString()),
      name: _asString(json['name'], fallback: 'Unknown title'),
      artistName: _asString(json['artist_name'], fallback: 'Unknown artist'),
      audioUrl: _asString(json['audio']),
      imageUrl: _asString(json['image']),
      durationSec: _asInt(durationRaw),
    );
  }

  bool get hasArtwork => imageUrl.trim().isNotEmpty;

  static String _asString(dynamic value, {String fallback = ''}) {
    if (value == null) {
      return fallback;
    }
    final String text = value.toString().trim();
    return text.isEmpty ? fallback : text;
  }

  static int _asInt(dynamic value, {int fallback = 0}) {
    if (value == null) {
      return fallback;
    }
    if (value is int) {
      return value;
    }
    return int.tryParse(value.toString()) ?? fallback;
  }

  Track copyWith({
    String? id,
    String? name,
    String? artistName,
    String? audioUrl,
    String? imageUrl,
    int? durationSec,
  }) {
    return Track(
      id: id ?? this.id,
      name: name ?? this.name,
      artistName: artistName ?? this.artistName,
      audioUrl: audioUrl ?? this.audioUrl,
      imageUrl: imageUrl ?? this.imageUrl,
      durationSec: durationSec ?? this.durationSec,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }

    return other is Track &&
        other.id == id &&
        other.name == name &&
        other.artistName == artistName &&
        other.audioUrl == audioUrl &&
        other.imageUrl == imageUrl &&
        other.durationSec == durationSec;
  }

  @override
  int get hashCode => Object.hash(id, name, artistName, audioUrl, imageUrl, durationSec);
}

