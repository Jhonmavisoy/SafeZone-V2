import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/foundation.dart';
import 'package:camera/camera.dart';
import 'dart:io' as io;
import 'package:path/path.dart' as p;
import '../models/report_model.dart';

class ReportService extends ChangeNotifier {
  final _supabase = Supabase.instance.client;
  List<ReportModel> _reports = [];
  int _unreadCount = 0;
  bool _isLoading = false;

  ReportService() {
    _subscribeToReports();
    fetchReports();
  }

  List<ReportModel> get reports => _reports;
  int get unreadCount => _unreadCount;
  bool get isLoading => _isLoading;

  void resetUnreadCount() {
    _unreadCount = 0;
    notifyListeners();
  }

  // Obtener todos los reportes de la comunidad
  Future<List<ReportModel>> fetchReports() async {
    _isLoading = true;
    notifyListeners();
    try {
      final response = await _supabase
          .from('reports')
          .select()
          .order('created_at', ascending: false);

      _reports = (response as List)
          .map((data) => ReportModel.fromMap(data))
          .toList();

      if (_reports.isEmpty) {
        await _seedDummyReports();
        final seedResponse = await _supabase
            .from('reports')
            .select()
            .order('created_at', ascending: false);
        _reports = (seedResponse as List)
            .map((data) => ReportModel.fromMap(data))
            .toList();
      }

      return _reports;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _seedDummyReports() async {
    try {
      final seedData = [
        {
          'description': 'Luminaria rota en el parque central, zona muy oscura.',
          'category': 'ILUMINACIÓN',
          'image_url': 'https://images.unsplash.com/photo-1542361345-89e58247f2d5?q=80&w=600&auto=format&fit=crop',
          'lat': 0.8116,
          'lng': -77.7176,
        },
        {
          'description': 'Bache peligroso en la avenida principal cerca del mercado.',
          'category': 'INFRAESTRUCTURA',
          'image_url': 'https://images.unsplash.com/photo-1515162816999-a0c47dc192f7?q=80&w=600&auto=format&fit=crop',
          'lat': 0.8120,
          'lng': -77.7180,
        },
        {
          'description': 'Individuos sospechosos rondando los autos estacionados en la calle Sucre.',
          'category': 'SEGURIDAD',
          'image_url': 'https://images.unsplash.com/photo-1579508560081-30eb7b029cd0?q=80&w=600&auto=format&fit=crop',
          'lat': 0.8080,
          'lng': -77.7150,
        }
      ];

      for (var data in seedData) {
        await _supabase.from('reports').insert(data);
      }
    } catch (e) {
      debugPrint('Error integrando datos dummy: $e');
    }
  }

  void _subscribeToReports() {
    _supabase
        .from('reports')
        .stream(primaryKey: ['id'])
        .order('created_at')
        .listen((List<Map<String, dynamic>> data) {
          if (_reports.isNotEmpty && data.length > _reports.length) {
            _unreadCount += (data.length - _reports.length);
          }
          _reports = data.reversed.map((d) => ReportModel.fromMap(d)).toList();
          notifyListeners();
        });
  }

  // Subir imagen a Supabase Storage y retornar URL pública
  Future<String?> uploadImage(XFile file) async {
    try {
      final fileName = '${DateTime.now().millisecondsSinceEpoch}_${p.basename(file.path)}';
      final path = 'public/$fileName';

      if (kIsWeb) {
        final bytes = await file.readAsBytes();
        await _supabase.storage.from('reports').uploadBinary(path, bytes);
      } else {
        await _supabase.storage.from('reports').upload(path, io.File(file.path));
      }

      return _supabase.storage.from('reports').getPublicUrl(path);
    } catch (e) {
      debugPrint('Error subiendo imagen: $e');
      return null;
    }
  }

  // Crear un nuevo reporte
  Future<void> createReport({
    required String description,
    required String category,
    String? imageUrl,
    XFile? imageFile,
    Map<String, dynamic>? visionData,
    double? lat,
    double? lng,
  }) async {
    String? finalImageUrl = imageUrl;

    if (imageFile != null) {
      finalImageUrl = await uploadImage(imageFile);
    }

    final payload = <String, dynamic>{
      'description': description,
      'category': category.toUpperCase(),
      'image_url': ?finalImageUrl,
      'vision_data': ?visionData,
      'lat': ?lat,
      'lng': ?lng,
      if (_supabase.auth.currentUser?.id != null) 
        'user_id': _supabase.auth.currentUser!.id,
    };

    try {
      await _supabase.from('reports').insert(payload);
    } catch (e) {
      debugPrint('Error publicando reporte (Posible fallo de Permisos o Auth): $e');
      rethrow;
    }
  }
}

final reportService = ReportService();
