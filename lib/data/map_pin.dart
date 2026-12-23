class MapPin {
  final int? id;
  final String label;
  final String note;
  final double relX; // 0.0 .. 1.0 relative to map poster width
  final double relY; // 0.0 .. 1.0 relative to map poster height
  final int? discoveryId;
  final String createdAt;

  const MapPin({
    this.id,
    required this.label,
    this.note = '',
    required this.relX,
    required this.relY,
    this.discoveryId,
    required this.createdAt,
  });

  Map<String, Object?> toMap() => {
    'id': id,
    'label': label,
    'note': note,
    'rel_x': relX,
    'rel_y': relY,
    'discovery_id': discoveryId,
    'created_at': createdAt,
  };

  factory MapPin.fromMap(Map<String, Object?> map) => MapPin(
    id: map['id'] as int?,
    label: map['label'] as String,
    note: (map['note'] as String?) ?? '',
    relX: (map['rel_x'] as num).toDouble(),
    relY: (map['rel_y'] as num).toDouble(),
    discoveryId: map['discovery_id'] as int?,
    createdAt: (map['created_at'] as String?) ?? '',
  );
}
