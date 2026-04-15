import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/zone_model.dart';

class ZoneService extends ChangeNotifier {
  final SupabaseClient _supabase = Supabase.instance.client;
  List<ZoneModel> zones = [];

  ZoneService() {
    fetchZones();
  }

  Future<void> createZone(ZoneModel zone) async {
    await _supabase.from('zones').insert(zone.toJson());
    await fetchZones();
  }

  Future<List<ZoneModel>> fetchZones() async {
    try {
      final List<dynamic> data = await _supabase.from('zones').select().order('created_at', ascending: false);
      zones = data.map((e) => ZoneModel.fromJson(e as Map<String, dynamic>)).toList();
      notifyListeners();
      return zones;
    } catch (e) {
      debugPrint("Error fetching zones: $e");
      return [];
    }
  }

  Future<void> updateZoneDuration(String zoneId, int value, DurationUnit unit) async {
    await _supabase
        .from('zones')
        .update({
          'duration_value': value,
          'duration_unit': unit.name,
        })
        .eq('id', zoneId);
    await fetchZones();
  }

  Future<void> deleteZone(String zoneId) async {
    await _supabase.from('zones').delete().eq('id', zoneId);
    await fetchZones();
  }
}

// Global instance
final zoneService = ZoneService();
