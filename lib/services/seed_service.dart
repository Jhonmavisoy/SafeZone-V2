import 'package:supabase_flutter/supabase_flutter.dart';

class SeedService {
  final _supabase = Supabase.instance.client;

  Future<void> seedMockData() async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return;

    // 1. Seed Reports (Comunidad)
    await _supabase.from('reports').insert([
      {
        'user_id': userId,
        'category': 'Infraestructura',
        'description':
            'Luz de mercurio fundida en la Calle 5 con Carrera 10. Muy oscuro de noche.',
        'status': 'Pendiente',
      },
      {
        'user_id': userId,
        'category': 'Seguridad',
        'description':
            'Avistamiento de personas sospechosas cerca del parque principal.',
        'status': 'En Proceso',
      },
      {
        'user_id': userId,
        'category': 'Aseo',
        'description':
            'Acumulación de basuras en la esquina del centro comunitario.',
        'status': 'Resuelto',
      },
    ]);

    // 2. Seed Alerts (SOS/Seguridad)
    await _supabase.from('alerts').insert([
      {
        'title': 'INCENDIO CONTROLADO',
        'type': 'fire',
        'description': 'Bomberos ya están en la zona de la variante. Ubicación: Variante Norte',
      },
      {
        'title': 'REUNIÓN VECINAL',
        'type': 'warning',
        'description':
            'Hoy a las 6:00 PM en el salón comunal para tratar temas de seguridad. (Importante)',
      },
    ]);

    // 3. Seed Zones (Zonas de Riesgo)
    await _supabase.from('zones').insert([
      {
        'lat': 0.8122, // Ejemplo cerca a Tulcán (centro)
        'lng': -77.7145,
        'radius': 200.0,
        'duration_value': 2,
        'duration_unit': 'hours',
      },
      {
        'lat': 0.8160,
        'lng': -77.7180,
        'radius': 150.0,
        'duration_value': 7,
        'duration_unit': 'days',
      },
      {
        'lat': 0.8080,
        'lng': -77.7200,
        'radius': 300.0,
        'duration_value': 5,
        'duration_unit': 'hours',
      },
    ]);
  }
}

final seedService = SeedService();
