import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/foundation.dart';
import 'dart:async';
import 'package:intl/intl.dart';

class AuthService extends ChangeNotifier {
  final SupabaseClient _supabase = Supabase.instance.client;
  User? _currentUser;

  AuthService() {
    _currentUser = _supabase.auth.currentUser;
    _supabase.auth.onAuthStateChange.listen((data) {
      _currentUser = data.session?.user;
      if (_currentUser != null) {
        _startPresenceTimer();
      } else {
        _stopPresenceTimer();
      }
      notifyListeners();
    });

    if (_currentUser != null) {
      _startPresenceTimer();
    }
  }

  Timer? _presenceTimer;

  void _startPresenceTimer() {
    _presenceTimer?.cancel();
    // Actualizar presencia cada 60 segundos si el usuario está en la app
    _presenceTimer = Timer.periodic(const Duration(seconds: 60), (timer) {
      if (_currentUser != null) {
        // Intentar actualizar con la última ubicación conocida o solo el timestamp
        updatePresence(0, 0); // En producción se usaría la geo-ubicación real
      }
    });
  }

  void _stopPresenceTimer() {
    _presenceTimer?.cancel();
    _presenceTimer = null;
  }

  User? get currentUser => _currentUser;
  bool get isAuthenticated => _currentUser != null;
  String? get currentUserId => _currentUser?.id;
  Map<String, dynamic>? get currentUserMetadata => _currentUser?.userMetadata;

  Future<void> signUp(String email, String password, String fullName, String phoneNumber) async {
    final AuthResponse res = await _supabase.auth.signUp(
      email: email,
      password: password,
      data: {
        'full_name': fullName.toUpperCase(),
        'phone_number': phoneNumber,
      },
    );
    final User? user = res.user;

    if (user != null) {
      try {
        await _supabase.from('profiles').upsert({
          'id': user.id,
          'full_name': fullName.toUpperCase(),
          'phone_number': phoneNumber,
        });
      } catch (e) {
        debugPrint('Error creando perfil: $e');
      }
    }
  }

  Future<void> login(String email, String password) async {
    await _supabase.auth.signInWithPassword(email: email, password: password);
  }

  Future<void> updateProfile({required String fullName, String? phoneNumber}) async {
    if (_currentUser == null) return;

    final updates = {
      'full_name': fullName,
      'phone_number': ?phoneNumber,
    };

    // Actualizar en la tabla de perfiles
    await _supabase
        .from('profiles')
        .update(updates)
        .eq('id', _currentUser!.id);

    // Actualizar en el auth metadata para acceso rápido
    await _supabase.auth.updateUser(
      UserAttributes(data: updates),
    );
  }

  Future<void> signOut() async {
    await _supabase.auth.signOut();
  }

  // Obtener perfil de cualquier usuario por ID
  Future<Map<String, dynamic>?> getProfile(String userId) async {
    try {
      final data = await _supabase
          .from('profiles')
          .select()
          .eq('id', userId)
          .single();
      return data;
    } catch (e) {
      debugPrint('Error obteniendo perfil de $userId: $e');
      return null;
    }
  }

  // Actualizar presencia (ubicación y tiempo)
  Future<void> updatePresence(double lat, double lng) async {
    if (_currentUser == null) return;
    try {
      await _supabase
          .from('profiles')
          .update({
            'lat': lat,
            'lng': lng,
            'last_seen': DateTime.now().toIso8601String(),
          })
          .eq('id', _currentUser!.id);
    } catch (e) {
      debugPrint('Error actualizando presencia: $e');
    }
  }

  // Stream de perfiles activos (vistos hace menos de 5 min)
  Stream<List<Map<String, dynamic>>> get activeProfilesStream {
    return _supabase.from('profiles').stream(primaryKey: ['id']).map((data) {
      final now = DateTime.now();
      return data.where((profile) {
        if (profile['id'] == _currentUser?.id) {
          return false; // No incluirse a sí mismo
        }
        if (profile['last_seen'] == null) return false;

        final lastSeen = DateTime.tryParse(profile['last_seen'] ?? '');
        if (lastSeen == null) return false;

        return now.difference(lastSeen).inMinutes < 5;
      }).toList();
    });
  }
  // Helper para formatear la última vez visto
  static String formatLastSeen(String? lastSeenStr) {
    if (lastSeenStr == null) return 'Desconocido';
    final lastSeen = DateTime.tryParse(lastSeenStr);
    if (lastSeen == null) return 'Desconocido';

    final now = DateTime.now();
    final diff = now.difference(lastSeen);

    if (diff.inMinutes < 2) return 'En línea';
    if (diff.inMinutes < 60) return 'Hace ${diff.inMinutes} min';
    if (diff.inHours < 24) return 'Hace ${diff.inHours} horas';

    return DateFormat('dd/MM HH:mm').format(lastSeen);
  }

  // Comprobar si está en línea (visto hace menos de 2 min)
  static bool isUserOnline(String? lastSeenStr) {
    if (lastSeenStr == null) return false;
    final lastSeen = DateTime.tryParse(lastSeenStr);
    if (lastSeen == null) return false;
    return DateTime.now().difference(lastSeen).inMinutes < 2;
  }

  // Actualizar avatar_url
  Future<void> updateAvatar(String url) async {
    if (_currentUser == null) return;
    try {
      await _supabase.from('profiles').update({'avatar_url': url}).eq(
        'id',
        _currentUser!.id,
      );
      await _supabase.auth.updateUser(UserAttributes(data: {'avatar_url': url}));
      notifyListeners();
    } catch (e) {
      debugPrint('Error actualizando avatar: $e');
    }
  }
}

// Instancia global
final authService = AuthService();
