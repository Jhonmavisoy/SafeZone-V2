import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../services/zone_service.dart';
import '../models/zone_model.dart';
import '../widgets/zone_duration_dialog.dart';

class ZonesScreen extends StatefulWidget {
  const ZonesScreen({super.key});

  @override
  State<ZonesScreen> createState() => _ZonesScreenState();
}

class _ZonesScreenState extends State<ZonesScreen> {
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadZones();
  }

  Future<void> _loadZones() async {
    setState(() => _loading = true);
    try {
      await zoneService.fetchZones();
    } catch (e) {
      debugPrint('Error fetching zones: $e');
    }
    setState(() => _loading = false);
  }

  void _editDuration(ZoneModel zone) async {
    final result = await showDialog<DurationResult>(
      context: context,
      builder: (_) => ZoneDurationDialog(
        initialValue: zone.durationValue,
        initialUnit: zone.durationUnit,
      ),
    );
    if (result != null) {
      await zoneService.updateZoneDuration(zone.id, result.value, result.unit);
      await _loadZones();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: zoneService,
      builder: (context, _) {
        final zones = zoneService.zones;
        return Scaffold(
          appBar: AppBar(title: const Text('Zonas de Riesgo')),
          body: _loading && zones.isEmpty
              ? const Center(child: CircularProgressIndicator())
              : FlutterMap(
                  options: MapOptions(
                    initialCenter: zones.isNotEmpty
                        ? LatLng(zones.first.lat, zones.first.lng)
                        : const LatLng(0.8116, -77.7176),
                    initialZoom: 13,
                  ),
                  children: [
                    TileLayer(
                      urlTemplate: "https://tile.openstreetmap.org/{z}/{x}/{y}.png",
                      userAgentPackageName: 'com.smartcommunity.app',
                    ),
                    CircleLayer(
                      circles: zones
                          .map(
                            (z) => CircleMarker(
                              point: LatLng(z.lat, z.lng),
                              radius: z.radius,
                              color: Colors.red.withValues(alpha: 0.3),
                              borderStrokeWidth: 2,
                              borderColor: Colors.red,
                              useRadiusInMeter: true,
                            ),
                          )
                          .toList(),
                    ),
                    // Overlay tap handling
                    MarkerLayer(
                      markers: zones
                          .map(
                            (z) => Marker(
                              point: LatLng(z.lat, z.lng),
                              width: 40,
                              height: 40,
                              child: GestureDetector(
                                onTap: () => _editDuration(z),
                                child: const Icon(Icons.location_on, color: Colors.transparent),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ],
                ),
        );
      },
    );
  }
}

