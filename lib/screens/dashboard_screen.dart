import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import '../widgets/brutalist_container.dart';
import '../theme/app_theme.dart';
import '../services/alert_service.dart';
import '../services/auth_service.dart';
import '../services/map_service.dart';
import '../services/zone_service.dart';
import 'package:go_router/go_router.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  LatLng _currentLocation = const LatLng(
    0.8119,
    -77.7171,
  ); // Tulcán, Ecuador por defecto
  bool _isLoadingMap = true;
  String _mapStatus = "SOLICITANDO PERMISOS GPS...";
  Timer? _presenceTimer;
  bool _sosSent = false;
  int _sosCooldown = 0;
  Timer? _sosTimer;
  final MapController _mapController = MapController();

  @override
  void initState() {
    super.initState();
    _determinePosition();
    alertService.addListener(_onAlertsChanged);
    zoneService.addListener(_onZonesChanged);
    mapService.addListener(_onMapRequest);
  }

  void _onZonesChanged() {
    if (mounted) setState(() {});
  }

  void _onMapRequest() {
    if (mapService.shouldCenter && mapService.targetLocation != null) {
      _mapController.move(mapService.targetLocation!, 17.0);
      mapService.consumeCenterRequest();
    }
  }

  @override
  void dispose() {
    alertService.removeListener(_onAlertsChanged);
    zoneService.removeListener(_onZonesChanged);
    mapService.removeListener(_onMapRequest);
    _presenceTimer?.cancel();
    _sosTimer?.cancel();
    super.dispose();
  }

  void _onAlertsChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _determinePosition() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (mounted) {
          setState(() {
            _mapStatus = "GPS DESHABILITADO EN EL DISPOSITIVO";
            _isLoadingMap = false;
          });
        }
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          if (mounted) {
            setState(() {
              _mapStatus = "PERMISOS DE UBICACIÓN DENEGADOS";
              _isLoadingMap = false;
            });
          }
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        if (mounted) {
          setState(() {
            _mapStatus =
                "PERMISOS DENEGADOS PERMANENTEMENTE\nVe a Ajustes del sistema";
            _isLoadingMap = false;
          });
        }
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
      if (!mounted) return;
      setState(() {
        _currentLocation = LatLng(position.latitude, position.longitude);
        _isLoadingMap = false;
      });

      await authService.updatePresence(position.latitude, position.longitude);

      // Actualizar presencia cada 1 minuto
      _presenceTimer = Timer.periodic(const Duration(minutes: 1), (_) async {
        try {
          final pos = await Geolocator.getCurrentPosition(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.high,
            ),
          );
          await authService.updatePresence(pos.latitude, pos.longitude);
          if (mounted) {
            setState(
              () => _currentLocation = LatLng(pos.latitude, pos.longitude),
            );
          }
        } catch (_) {}
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _mapStatus = "ERROR DE UBICACIÓN\nUsando posición por defecto";
          _isLoadingMap = false;
        });
      }
    }
  }

  Future<void> _sendSos() async {
    if (_sosSent) return;

    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.accentRed,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
          side: BorderSide(color: AppTheme.primary, width: 3),
        ),
        title: const Row(
          children: [
            Icon(Icons.warning, color: Colors.white),
            SizedBox(width: 8),
            Text('¿ENVIAR SOS?', style: TextStyle(color: Colors.white)),
          ],
        ),
        content: const Text(
          'Se alertará a TODOS los vecinos activos con tu ubicación.\n\nSolo para emergencias reales.',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text(
              'CANCELAR',
              style: TextStyle(
                color: Colors.white70,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: AppTheme.accentRed,
              shape: const RoundedRectangleBorder(),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              '¡ENVIAR!',
              style: TextStyle(fontWeight: FontWeight.w900),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      // Obtener posición fresca para máxima precisión en SOS
      Position? freshPos;
      try {
        freshPos = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
        );
      } catch (_) {}

      await alertService.createAlert(
        title: '¡EMERGENCIA SOS!',
        description: 'Un vecino ha solicitado ayuda inmediata.',
        type: 'emergency',
        lat: freshPos?.latitude ?? _currentLocation.latitude,
        lng: freshPos?.longitude ?? _currentLocation.longitude,
      );

      if (!mounted) return;
      setState(() {
        _sosSent = true;
        _sosCooldown = 60;
      });

      // Cooldown de 60 segundos
      _sosTimer = Timer.periodic(const Duration(seconds: 1), (t) {
        if (!mounted) {
          t.cancel();
          return;
        }
        setState(() => _sosCooldown--);
        if (_sosCooldown <= 0) {
          t.cancel();
          if (mounted) setState(() => _sosSent = false);
        }
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('🚨 ¡ALERTA SOS ENVIADA A LA COMUNIDAD!'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
          duration: Duration(seconds: 4),
        ),
      );
    } catch (e) {
      debugPrint('Error SOS: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final borderColor = theme.primaryColor;
    final recentAlert = alertService.alerts.isNotEmpty
        ? alertService.alerts.first
        : null;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: _buildBody(context, recentAlert),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/vision'),
        label: const Text(
          'ESCANEAR IA',
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        icon: const Icon(Icons.psychology_outlined, color: Colors.white),
        backgroundColor: AppTheme.accentBlue,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(0),
          side: BorderSide(color: borderColor, width: 2),
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context, dynamic recentAlert) {
    final theme = Theme.of(context);
    final borderColor = theme.primaryColor;
    final isDark = theme.brightness == Brightness.dark;
    final textColor = theme.textTheme.bodyMedium?.color ?? (isDark ? Colors.white : Colors.black);
    final subtleTextColor = isDark ? Colors.white70 : Colors.black54;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Mapa principal
        Container(
          height: 380,
          decoration: BoxDecoration(
            color: isDark ? Colors.grey[900] : Colors.grey[300],
            border: Border.all(
              color: borderColor,
              width: AppTheme.borderWidth,
            ),
            boxShadow: [
              BoxShadow(color: borderColor, offset: const Offset(4, 4)),
            ],
          ),
          child: Stack(
            children: [
              if (_isLoadingMap)
                Center(
                  child: BrutalistContainer(
                    backgroundColor: AppTheme.accentYellow,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircularProgressIndicator(
                          color: borderColor,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          _mapStatus,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.black,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                )
              else
                FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: _currentLocation,
                    initialZoom: 15.0,
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.smartcommunity.app',
                      tileBuilder: isDark
                          ? (context, tileWidget, tile) => ColorFiltered(
                                colorFilter: const ColorFilter.matrix([
                                  -1.0, 0.0, 0.0, 0.0, 255.0,
                                  0.0, -1.0, 0.0, 0.0, 255.0,
                                  0.0, 0.0, -1.0, 0.0, 255.0,
                                  0.0, 0.0, 0.0, 1.0, 0.0,
                                ]),
                                child: tileWidget,
                              )
                          : null,
                    ),
                    StreamBuilder<List<Map<String, dynamic>>>(
                      stream: authService.activeProfilesStream,
                      builder: (context, snapshot) {
                        final activeNeighbors = snapshot.data ?? [];
                        return MarkerLayer(
                          markers: [
                            // MI UBICACIÓN
                            Marker(
                              point: _currentLocation,
                              width: 60,
                              height: 60,
                              child: Container(
                                decoration: BoxDecoration(
                                  color: AppTheme.accentYellow,
                                  border: Border.all(
                                    color: borderColor,
                                    width: 3,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: borderColor,
                                      offset: const Offset(4, 4),
                                    ),
                                  ],
                                ),
                                child: const Icon(
                                  Icons.person,
                                  size: 30,
                                  color: Colors.black,
                                ),
                              ),
                            ),

                            // ALERTAS SOS
                            ...alertService.alerts
                                .where((a) => a['lat'] != null)
                                .map(
                                  (a) => Marker(
                                    point: LatLng(
                                      (a['lat'] as num).toDouble(),
                                      (a['lng'] as num).toDouble(),
                                    ),
                                    width: 50,
                                    height: 50,
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: AppTheme.accentRed,
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: Colors.white,
                                          width: 3,
                                        ),
                                        boxShadow: const [
                                          BoxShadow(
                                            color: Colors.black45,
                                            blurRadius: 10,
                                            spreadRadius: 2,
                                          ),
                                        ],
                                      ),
                                      child: const Icon(
                                        Icons.emergency,
                                        size: 24,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ),

                            // VECINOS ACTIVOS
                            ...activeNeighbors
                                .where((p) => p['lat'] != null)
                                .map(
                                  (p) => Marker(
                                    point: LatLng(
                                      (p['lat'] as num).toDouble(),
                                      (p['lng'] as num).toDouble(),
                                    ),
                                    width: 45,
                                    height: 45,
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: theme.cardColor,
                                        border: Border.all(
                                          color: borderColor,
                                          width: 2,
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: borderColor,
                                            offset: const Offset(2, 2),
                                          ),
                                        ],
                                      ),
                                      child: const Icon(
                                        Icons.person_pin_circle,
                                        size: 24,
                                        color: AppTheme.accentBlue,
                                      ),
                                    ),
                                  ),
                                ),
                          ],
                        );
                      },
                    ),
                    CircleLayer(
                      circles: zoneService.zones
                          .map(
                            (z) => CircleMarker(
                              point: LatLng(z.lat, z.lng),
                              radius: z.radius,
                              color: Colors.red.withValues(alpha: 0.2),
                              borderStrokeWidth: 2,
                              borderColor: Colors.red.withValues(alpha: 0.5),
                              useRadiusInMeter: true,
                            ),
                          )
                          .toList(),
                    ),
                    MarkerLayer(
                      markers: zoneService.zones.map((z) => Marker(
                        point: LatLng(z.lat, z.lng),
                        width: 40,
                        height: 40,
                        child: const Icon(
                          Icons.do_not_disturb_on,
                          color: Colors.red,
                          size: 20,
                        ),
                      )).toList(),
                    ),
                  ],
                ),

              // Botón SOS sobre el mapa
              Positioned(
                bottom: 16,
                left: 0,
                right: 0,
                child: Center(
                  child: GestureDetector(
                    onTap: _sendSos,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        color: _sosSent ? Colors.grey : AppTheme.accentRed,
                        shape: BoxShape.circle,
                        border: Border.all(color: borderColor, width: 4),
                        boxShadow: [
                          BoxShadow(
                            color: borderColor,
                            offset: const Offset(4, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.bolt, color: Colors.white, size: 28),
                          Text(
                            _sosSent ? '${_sosCooldown}s' : 'SOS',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              // Leyenda del mapa
              Positioned(
                top: 8,
                right: 8,
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: theme.cardColor,
                    border: Border.all(color: borderColor, width: 2),
                    boxShadow: [
                      BoxShadow(color: borderColor, offset: const Offset(2, 2)),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _LegendItem(color: AppTheme.accentYellow, label: 'Tú', textColor: textColor),
                      const SizedBox(height: 4),
                      _LegendItem(color: AppTheme.accentRed, label: 'SOS', textColor: textColor),
                      const SizedBox(height: 4),
                      _LegendItem(color: Colors.red.withValues(alpha: 0.5), label: 'Zonas', textColor: textColor),
                      const SizedBox(height: 4),
                      _LegendItem(color: AppTheme.accentBlue, label: 'Vecinos', textColor: textColor),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Vecinos activos
        BrutalistContainer(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.people, size: 20, color: textColor),
                  const SizedBox(width: 8),
                  Text(
                    'VECINOS ACTIVOS (ÚLTIMOS 5 MIN)',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontStyle: FontStyle.italic,
                      fontWeight: FontWeight.bold,
                      color: textColor,
                    ),
                  ),
                ],
              ),
              Divider(color: borderColor, thickness: 2),
              StreamBuilder<List<Map<String, dynamic>>>(
                stream: authService.activeProfilesStream,
                builder: (context, snapshot) {
                  final neighbors = snapshot.data ?? [];
                  if (neighbors.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8.0),
                      child: Text(
                        'NO HAY VECINOS ACTIVOS AHORA',
                        style: TextStyle(
                          color: subtleTextColor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    );
                  }
                  return Column(
                    children: neighbors.map((p) {
                      double distance = 0;
                      if (p['location_lat'] != null) {
                        distance = Geolocator.distanceBetween(
                          _currentLocation.latitude,
                          _currentLocation.longitude,
                          p['location_lat'],
                          p['location_lng'],
                        );
                      }
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: AppTheme.accentBlue,
                            border: Border.all(
                              color: borderColor,
                              width: 2,
                            ),
                          ),
                          child: const Icon(Icons.person, color: Colors.white),
                        ),
                        title: Text(
                          p['full_name'] ?? 'VECINO ANÓNIMO',
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: textColor,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        subtitle: Text(
                          distance > 1000
                              ? '${(distance / 1000).toStringAsFixed(1)} km de ti'
                              : '${distance.round()} m de ti',
                          style: TextStyle(color: subtleTextColor),
                        ),
                        trailing: Container(
                          width: 10,
                          height: 10,
                          decoration: const BoxDecoration(
                            color: Colors.green,
                            shape: BoxShape.circle,
                          ),
                        ),
                      );
                    }).toList(),
                  );
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Alerta reciente
        BrutalistContainer(
          backgroundColor:
              recentAlert != null && recentAlert['type'] == 'emergency'
              ? AppTheme.accentRed
              : AppTheme.accentYellow,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    recentAlert != null ? Icons.campaign : Icons.check_circle,
                    color:
                        recentAlert != null &&
                            recentAlert['type'] == 'emergency'
                        ? Colors.white
                        : Colors.black,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    recentAlert != null ? 'ÚLTIMA ALERTA' : 'SIN ALERTAS',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w900,
                      color:
                          recentAlert != null &&
                              recentAlert['type'] == 'emergency'
                          ? Colors.white
                          : Colors.black,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (alertService.isLoading)
                LinearProgressIndicator(color: borderColor)
              else
                Text(
                  recentAlert != null
                      ? '${recentAlert['title'].toString().toUpperCase()}: ${recentAlert['description']}'
                      : 'Todo está tranquilo en la comunidad.',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color:
                        recentAlert != null &&
                            recentAlert['type'] == 'emergency'
                        ? Colors.white
                        : Colors.black,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 80), // Espacio para FAB
      ],
    );
  }
}

class _LegendItem extends StatelessWidget {
  final Color color;
  final String label;
  final Color textColor;
  const _LegendItem({required this.color, required this.label, required this.textColor});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            border: Border.all(color: Colors.black, width: 1),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            color: textColor,
          ),
        ),
      ],
    );
  }
}
