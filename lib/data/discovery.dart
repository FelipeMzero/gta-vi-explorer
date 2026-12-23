const List<String> discoveryCategories = [
  'Regiões',
  'Veículos',
  'Mistérios',
  'Colecionáveis',
  'Missões',
  'Atividades',
  'Locais',
  'Personagens',
  'Aeronaves',
  'Embarcações',
];

class Discovery {
  final int? id;
  final String title;
  final String description;
  final String category;
  final String status; // confirmado | investigacao | teoria
  final String region;
  final double? latitude;
  final double? longitude;
  final String? imageUrl;
  final String? instructions;
  final String? source;
  final String? updatedAt;
  final bool favorite;
  final bool visited;
  final String progressState; // pendente | encontrado | concluido

  const Discovery({
    this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.status,
    this.region = '',
    this.latitude,
    this.longitude,
    this.imageUrl,
    this.instructions,
    this.source,
    this.updatedAt,
    this.favorite = false,
    this.visited = false,
    this.progressState = 'pendente',
  });

  Discovery copyWith({
    int? id,
    String? title,
    String? description,
    String? category,
    String? status,
    String? region,
    double? latitude,
    double? longitude,
    String? imageUrl,
    String? instructions,
    String? source,
    String? updatedAt,
    bool? favorite,
    bool? visited,
    String? progressState,
  }) {
    return Discovery(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      category: category ?? this.category,
      status: status ?? this.status,
      region: region ?? this.region,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      imageUrl: imageUrl ?? this.imageUrl,
      instructions: instructions ?? this.instructions,
      source: source ?? this.source,
      updatedAt: updatedAt ?? this.updatedAt,
      favorite: favorite ?? this.favorite,
      visited: visited ?? this.visited,
      progressState: progressState ?? this.progressState,
    );
  }

  Map<String, Object?> toMap() => {
    'id': id,
    'title': title,
    'description': description,
    'category': category,
    'status': status,
    'region': region,
    'latitude': latitude,
    'longitude': longitude,
    'image_url': imageUrl,
    'instructions': instructions,
    'source': source,
    'updated_at': updatedAt,
    'favorite': favorite ? 1 : 0,
    'visited': (progressState == 'concluido' || visited) ? 1 : 0,
    'progress_state': progressState == 'pendente' && visited ? 'concluido' : progressState,
  };

  factory Discovery.fromMap(Map<String, Object?> map) => Discovery(
    id: map['id'] as int?,
    title: map['title'] as String,
    description: map['description'] as String,
    category: map['category'] as String,
    status: map['status'] as String,
    region: (map['region'] as String?) ?? '',
    latitude: (map['latitude'] as num?)?.toDouble(),
    longitude: (map['longitude'] as num?)?.toDouble(),
    imageUrl: map['image_url'] as String?,
    instructions: map['instructions'] as String?,
    source: map['source'] as String?,
    updatedAt: map['updated_at'] as String?,
    favorite: (map['favorite'] as int? ?? 0) == 1,
    visited: (map['visited'] as int? ?? 0) == 1,
    progressState: (map['progress_state'] as String?) ?? ((map['visited'] as int? ?? 0) == 1 ? 'concluido' : 'pendente'),
  );
}
