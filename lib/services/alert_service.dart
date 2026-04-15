import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/foundation.dart';
import 'package:vibration/vibration.dart';
import 'package:audioplayers/audioplayers.dart';
import '../services/api_log_service.dart';

class AlertService extends ChangeNotifier {
  final SupabaseClient _supabase = Supabase.instance.client;
  List<Map<String, dynamic>> _alerts = [];
  bool _isLoading = false;

  AlertService() {
    _subscribeToAlerts();
    fetchAlerts();
  }

  final AudioPlayer _audioPlayer = AudioPlayer();

  int _unreadCount = 0;

  List<Map<String, dynamic>> get alerts {
    return List.from(_alerts);
  }
  bool get isLoading => _isLoading;
  int get unreadCount => _unreadCount;

  void resetUnreadCount() {
    _unreadCount = 0;
    notifyListeners();
  }

  // Cargar alertas iniciales
  Future<void> fetchAlerts() async {
    _isLoading = true;
    notifyListeners();

    try {
      apiLogService.addLog(method: 'SELECT', endpoint: 'alerts', data: 'JOIN profiles (*) ORDER BY created_at DESC');
      final response = await _supabase
          .from('alerts')
          .select('*, profiles(*)')
          .order('created_at', ascending: false);

      _alerts = List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint('Error cargando alertas: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Suscribirse a cambios en tiempo real
  void _subscribeToAlerts() {
    _supabase
        .from('alerts')
        .stream(primaryKey: ['id'])
        .order('created_at')
        .listen((List<Map<String, dynamic>> data) async {
          // Para el stream real-time simple, Supabase no soporta JOINs directos en el stream de la misma forma que select()
          // pero podemos refrescar la lista completa cuando hay cambios si queremos los perfiles actualizados
          if (_alerts.isNotEmpty && data.length > _alerts.length) {
            _unreadCount += (data.length - _alerts.length);
            _triggerPhysicalAlert(); 
          }
          
          // Refrescar con perfiles
          fetchAlerts();
        });
  }

  // Activa vibración y sonido
  Future<void> _triggerPhysicalAlert() async {
    try {
      if (await Vibration.hasVibrator() ?? false) {
        Vibration.vibrate(duration: 1000, amplitude: 255);
      }
      // Sonar una alerta básica (puedes cambiar el source a un asset propio)
      await _audioPlayer.play(AssetSource('assets/sos_alarm.mp3'));
    } catch (e) {
      debugPrint('Error en alerta física: $e');
    }
  }

  // Crear una nueva alerta
  Future<void> createAlert({
    required String title,
    required String description,
    required String type,
    double? lat,
    double? lng,
  }) async {
    final payload = <String, dynamic>{
      'title': title,
      'description': description,
      'type': type,
      'lat': ?lat,
      'lng': ?lng,
      if (_supabase.auth.currentUser?.id != null) 
        'user_id': _supabase.auth.currentUser!.id,
    };

    try {
      await _supabase.from('alerts').insert(payload);
      _triggerPhysicalAlert();
    } catch (e) {
      debugPrint('Error creando alerta (Permisos o Auth): $e');
      rethrow;
    }
    // Al crear nosotros mismos, también vibramos para confirmar
    _triggerPhysicalAlert();
  }

  // Eliminar una alerta
  Future<void> deleteAlert(dynamic alertId) async {
    try {
      await _supabase.from('alerts').delete().eq('id', alertId);
      _alerts.removeWhere((a) => a['id'] == alertId);
      notifyListeners();
    } catch (e) {
      debugPrint('Error eliminando alerta: $e');
    }
  }

  @override
  void dispose() {
    _audioPlayer.dispose();
    super.dispose();
  }
}

// Instancia global
final alertService = AlertService();
