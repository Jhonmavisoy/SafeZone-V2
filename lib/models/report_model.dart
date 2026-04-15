class ReportModel {
  final dynamic id;
  final String userId;
  final String category;
  final String description;
  final String status;
  final String? imageUrl;
  final Map<String, dynamic>? visionData;
  final double? lat;
  final double? lng;
  final DateTime createdAt;

  ReportModel({
    this.id,
    required this.userId,
    required this.category,
    required this.description,
    this.status = 'pending',
    this.imageUrl,
    this.visionData,
    this.lat,
    this.lng,
    required this.createdAt,
  });

  factory ReportModel.fromMap(Map<String, dynamic> map) {
    return ReportModel(
      id: map['id'],
      userId: map['user_id'] ?? '',
      category: map['category'] ?? 'GENERAL',
      description: map['description'] ?? '',
      status: map['status'] ?? 'pending',
      imageUrl: map['image_url'],
      visionData: map['vision_data'] != null
          ? Map<String, dynamic>.from(map['vision_data'])
          : null,
      lat: map['lat'] != null
          ? double.tryParse(map['lat'].toString())
          : null,
      lng: map['lng'] != null
          ? double.tryParse(map['lng'].toString())
          : null,
      // Parseo seguro: nunca crashea si el campo es null o tiene formato inválido
      createdAt: map['created_at'] != null
          ? DateTime.tryParse(map['created_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'user_id': userId,
      'category': category,
      'description': description,
      'status': status,
      'image_url': imageUrl,
      'vision_data': visionData,
      'lat': lat,
      'lng': lng,
    };
  }

  /// Formatea la fecha de creación para mostrar en UI
  String get formattedDate {
    final now = DateTime.now();
    final diff = now.difference(createdAt);
    if (diff.inMinutes < 1) return 'Ahora';
    if (diff.inMinutes < 60) return 'Hace ${diff.inMinutes} min';
    if (diff.inHours < 24) return 'Hace ${diff.inHours}h';
    return 'Hace ${diff.inDays} días';
  }
}
