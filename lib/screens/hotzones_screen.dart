import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import '../widgets/brutalist_container.dart';
import '../widgets/brutalist_button.dart';
import '../theme/app_theme.dart';
import '../services/alert_service.dart';
import '../services/report_service.dart';
import '../services/zone_service.dart';

class HotzonesScreen extends StatelessWidget {
  const HotzonesScreen({super.key});

  void _showAddZoneDialog(BuildContext context) {
    final theme = Theme.of(context);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: theme.scaffoldBackgroundColor,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      builder: (context) => const _InteractiveMapSheet(),
    );
  }
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final borderColor = theme.primaryColor;
    final isDark = theme.brightness == Brightness.dark;
    final subtleTextColor = isDark ? Colors.white70 : Colors.black54;

    return ListenableBuilder(
      listenable: Listenable.merge([alertService, reportService, zoneService]),
      builder: (context, _) {
        // Unificar alertas, reportes y zonas para mostrar en el mapa
            final alertsWithLocation = alertService.alerts
                .where((a) => a['lat'] != null && a['lng'] != null)
                .toList();
            
            final reportsWithLocation = reportService.reports
                .where((r) => r.lat != null && r.lng != null)
                .toList();

            // Estadísticas combinadas
            final emergencyCount = alertService.alerts.where((a) => a['type'] == 'emergency').length;
            final suspiciousCount = alertService.alerts.where((a) => a['type'] == 'suspicious').length;
            final maintenanceCount = alertService.alerts.where((a) => a['type'] == 'maintenance').length;
            final communityReportsCount = reportService.reports.length;

            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  'ZONAS DE RIESGO',
                  style: theme.textTheme.displaySmall,
                ),
                const SizedBox(height: 8),
                Text(
                  'Basado en alertas y reportes de la comunidad',
                  style: theme.textTheme.bodyMedium?.copyWith(color: subtleTextColor),
                ),
                const SizedBox(height: 16),

                // Estadísticas rápidas extendidas
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _StatCard(
                        label: 'EMERGENCIAS',
                        count: emergencyCount,
                        color: AppTheme.accentRed,
                        icon: Icons.bolt,
                        width: 110,
                      ),
                      const SizedBox(width: 8),
                      _StatCard(
                        label: 'SOSPECHOSAS',
                        count: suspiciousCount,
                        color: AppTheme.accentYellow,
                        icon: Icons.visibility,
                        width: 110,
                      ),
                      const SizedBox(width: 8),
                      _StatCard(
                        label: 'COMUNIDAD',
                        count: communityReportsCount,
                        color: AppTheme.accentBlue,
                        icon: Icons.people,
                        width: 110,
                      ),
                      const SizedBox(width: 8),
                      _StatCard(
                        label: 'OBRAS/MANTE.',
                        count: maintenanceCount,
                        color: Colors.orange,
                        icon: Icons.build,
                        width: 110,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                
                // Botón para agregar zona de riesgo
                SizedBox(
                  width: double.infinity,
                  child: BrutalistButton(
                    onPressed: () => _showAddZoneDialog(context),
                    text: 'REPORTAR NUEVA ZONA',
                    icon: Icons.add_alert,
                    backgroundColor: AppTheme.accentYellow,
                  ),
                ),
                const SizedBox(height: 16),

                // Mapa de calor unificado
                if (alertsWithLocation.isNotEmpty || reportsWithLocation.isNotEmpty || zoneService.zones.isNotEmpty) ...[
                  BrutalistContainer(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'MAPA DE INCIDENTES',
                          style: theme.textTheme.titleLarge,
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          height: 300,
                          child: Container(
                            decoration: BoxDecoration(
                              border: Border.all(color: borderColor, width: 2),
                            ),
                            child: FlutterMap(
                              options: MapOptions(
                                initialCenter: alertsWithLocation.isNotEmpty 
                                  ? LatLng((alertsWithLocation.first['lat'] as num).toDouble(), (alertsWithLocation.first['lng'] as num).toDouble())
                                  : (reportsWithLocation.isNotEmpty 
                                      ? LatLng(reportsWithLocation.first.lat!, reportsWithLocation.first.lng!)
                                      : (zoneService.zones.isNotEmpty 
                                          ? LatLng(zoneService.zones.first.lat, zoneService.zones.first.lng)
                                          : const LatLng(0.8116, -77.7176))),
                                initialZoom: 14,
                              ),
                              children: [
                                TileLayer(
                                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                                  userAgentPackageName: 'com.smartcommunity.app',
                                  tileBuilder: isDark ? (context, tileWidget, tile) {
                                    return ColorFiltered(
                                      colorFilter: const ColorFilter.matrix([
                                        -1.0, 0.0, 0.0, 0.0, 255.0,
                                        0.0, -1.0, 0.0, 0.0, 255.0,
                                        0.0, 0.0, -1.0, 0.0, 255.0,
                                        0.0, 0.0, 0.0, 1.0, 0.0,
                                      ]),
                                      child: tileWidget,
                                    );
                                  } : null,
                                ),
                                MarkerLayer(
                                  markers: [
                                    // Marcadores de Alertas
                                    ...alertsWithLocation.map((alert) {
                                      final type = alert['type'] ?? 'suspicious';
                                      Color markerColor = AppTheme.accentYellow;
                                      if (type == 'emergency') markerColor = AppTheme.accentRed;
                                      if (type == 'maintenance') markerColor = Colors.orange;

                                      return Marker(
                                        point: LatLng((alert['lat'] as num).toDouble(), (alert['lng'] as num).toDouble()),
                                        width: 40, height: 40,
                                        child: _MapMarker(color: markerColor, icon: type == 'emergency' ? Icons.bolt : (type == 'maintenance' ? Icons.build : Icons.warning)),
                                      );
                                    }),
                                    // Marcadores de Reportes Comunitarios
                                    ...reportsWithLocation.map((report) {
                                      return Marker(
                                        point: LatLng(report.lat!, report.lng!),
                                        width: 40, height: 40,
                                        child: _MapMarker(color: AppTheme.accentBlue, icon: Icons.people),
                                      );
                                    }),
                                    // Marcadores de Zonas (Riesgo)
                                    ...zoneService.zones.map((z) {
                                      return Marker(
                                        point: LatLng(z.lat, z.lng),
                                        width: 80, height: 80,
                                        child: Center(
                                          child: Stack(
                                            alignment: Alignment.center,
                                            children: [
                                              Container(
                                                width: 60,
                                                height: 60,
                                                decoration: BoxDecoration(
                                                  color: Colors.red.withValues(alpha: 0.2),
                                                  shape: BoxShape.circle,
                                                  border: Border.all(color: Colors.red.withValues(alpha: 0.5)),
                                                ),
                                              ),
                                              const _MapMarker(color: Colors.red, icon: Icons.do_not_disturb_on),
                                            ],
                                          ),
                                        ),
                                      );
                                    }),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // Lista combinada (opcional, por ahora mantendremos solo las alertas en la lista inferior para no saturar)
                Text(
                  'RESUMEN DE ACTIVIDAD',
                  style: TextStyle(fontWeight: FontWeight.w900, color: subtleTextColor),
                ),
                const SizedBox(height: 12),
                if (alertService.alerts.isEmpty && reportService.reports.isEmpty && zoneService.zones.isEmpty)
                  _buildEmptyState(theme, isDark, subtleTextColor)
                else
                  ...[
                    ...alertService.alerts.take(5).map((a) => _IncidentTile(
                      title: a['title']?.toString() ?? 'Alerta',
                      desc: a['description']?.toString() ?? '',
                      type: a['type']?.toString() ?? 'suspicious',
                    )),
                    ...reportService.reports.take(5).map((r) => _IncidentTile(
                      title: r.category,
                      desc: r.description,
                      type: 'community',
                    )),
                  ],
              ],
            );
      },
    );
  }
}

class _InteractiveMapSheet extends StatefulWidget {
  const _InteractiveMapSheet();
  @override
  State<_InteractiveMapSheet> createState() => _InteractiveMapSheetState();
}

class _InteractiveMapSheetState extends State<_InteractiveMapSheet> {
  LatLng? selectedLocation;
  final titleController = TextEditingController();
  final descController = TextEditingController();
  String selectedType = 'suspicious';
  bool isLoading = false;
  LatLng initialCenter = const LatLng(0.8116, -77.7176);

  @override
  void initState() {
    super.initState();
    _fetchInitialLocation();
  }

  Future<void> _fetchInitialLocation() async {
    try {
      final pos = await Geolocator.getCurrentPosition();
      if (mounted) {
        setState(() {
          initialCenter = LatLng(pos.latitude, pos.longitude);
          selectedLocation = initialCenter;
        });
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final borderColor = theme.primaryColor;
    final textColor = theme.textTheme.bodyMedium?.color ?? Colors.black;

    return Container(
      height: MediaQuery.of(context).size.height * 0.9,
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('REPORTAR ZONA', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: textColor)),
                IconButton(icon: Icon(Icons.close, color: textColor), onPressed: () => Navigator.pop(context)),
              ],
            ),
          ),
          Divider(color: borderColor, thickness: 2),
          Expanded(
            child: Stack(
              children: [
                FlutterMap(
                  options: MapOptions(
                    initialCenter: initialCenter,
                    initialZoom: 15,
                    onTap: (tapPosition, point) {
                      setState(() => selectedLocation = point);
                    },
                  ),
                  children: [
                    TileLayer(
                      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.smartcommunity.app',
                      tileBuilder: isDark ? (context, tileWidget, tile) {
                        return ColorFiltered(
                          colorFilter: const ColorFilter.matrix([
                            -1.0, 0.0, 0.0, 0.0, 255.0,
                            0.0, -1.0, 0.0, 0.0, 255.0,
                            0.0, 0.0, -1.0, 0.0, 255.0,
                            0.0, 0.0, 0.0, 1.0, 0.0,
                          ]),
                          child: tileWidget,
                        );
                      } : null,
                    ),
                    if (selectedLocation != null)
                      MarkerLayer(
                        markers: [
                          Marker(
                            point: selectedLocation!,
                            width: 50,
                            height: 50,
                            child: const Icon(Icons.location_pin, color: AppTheme.accentRed, size: 40),
                          ),
                        ],
                      ),
                  ],
                ),
                Positioned(
                  top: 8,
                  left: 8,
                  right: 8,
                  child: Container(
                     padding: const EdgeInsets.all(8),
                     decoration: BoxDecoration(
                       color: theme.cardColor.withValues(alpha: 0.9),
                       border: Border.all(color: borderColor, width: 2),
                     ),
                     child: Text(
                       'Toca en el mapa la ubicación exacta del incidente.',
                       style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: textColor),
                       textAlign: TextAlign.center,
                     ),
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: EdgeInsets.only(
              left: 16, right: 16, top: 16, bottom: MediaQuery.of(context).viewInsets.bottom + 16,
            ),
            decoration: BoxDecoration(
              color: theme.cardColor,
              border: Border(top: BorderSide(color: borderColor, width: 3)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: selectedType,
                  dropdownColor: theme.cardColor,
                  style: TextStyle(color: textColor, fontWeight: FontWeight.bold),
                  decoration: InputDecoration(
                    border: OutlineInputBorder(borderSide: BorderSide(color: borderColor, width: 2)),
                    enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: borderColor, width: 2)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                  onChanged: (val) => setState(() => selectedType = val!),
                  items: [
                    DropdownMenuItem(value: 'emergency', child: Text('Emergencia/Riesgo', style: TextStyle(color: textColor))),
                    DropdownMenuItem(value: 'suspicious', child: Text('Sospechosa', style: TextStyle(color: textColor))),
                    DropdownMenuItem(value: 'maintenance', child: Text('Mantenimiento', style: TextStyle(color: textColor))),
                  ],
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: titleController,
                  style: TextStyle(color: textColor),
                  decoration: InputDecoration(
                    border: OutlineInputBorder(borderSide: BorderSide(color: borderColor, width: 2)),
                    enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: borderColor, width: 2)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    hintText: 'Título o Lugar...',
                    hintStyle: TextStyle(color: isDark ? Colors.white38 : Colors.black38),
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: descController,
                  maxLines: 2,
                  style: TextStyle(color: textColor),
                  decoration: InputDecoration(
                    border: OutlineInputBorder(borderSide: BorderSide(color: borderColor, width: 2)),
                    enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: borderColor, width: 2)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    hintText: 'Descripción del suceso...',
                    hintStyle: TextStyle(color: isDark ? Colors.white38 : Colors.black38),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: isLoading
                    ? Center(child: CircularProgressIndicator(color: borderColor))
                    : BrutalistButton(
                        onPressed: _submit,
                        text: 'PUBLICAR ZONA',
                        backgroundColor: AppTheme.accentYellow,
                      ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _submit() async {
    if (titleController.text.trim().isEmpty) return;
    setState(() => isLoading = true);
    try {
      await alertService.createAlert(
        title: titleController.text.trim(),
        description: descController.text.trim(),
        type: selectedType,
        lat: selectedLocation?.latitude ?? initialCenter.latitude,
        lng: selectedLocation?.longitude ?? initialCenter.longitude,
      );
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Zona reportada exitosamente', style: TextStyle(color: Colors.white)), backgroundColor: Colors.green));
      }
    } catch(e) {
      if (mounted) {
        setState(() => isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e', style: const TextStyle(color: Colors.white)), backgroundColor: Colors.red));
      }
    }
  }
}

  Widget _buildEmptyState(ThemeData theme, bool isDark, Color subtleTextColor) {
    return BrutalistContainer(
      backgroundColor: theme.cardColor,
      child: Column(
        children: [
          Icon(
            Icons.location_off,
            size: 52,
            color: isDark ? Colors.white24 : Colors.black26,
          ),
          const SizedBox(height: 12),
          Text(
            'SIN INCIDENTES REGISTRADOS',
            style: theme.textTheme.titleLarge,
          ),
          Text(
            'La comunidad está segura.',
            style: TextStyle(color: subtleTextColor),
          ),
        ],
      ),
    );
  }

class _MapMarker extends StatelessWidget {
  final Color color;
  final IconData icon;
  const _MapMarker({required this.color, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.black, width: 2),
      ),
      child: Icon(icon, color: color == AppTheme.accentYellow ? Colors.black : Colors.white, size: 20),
    );
  }
}

class _IncidentTile extends StatelessWidget {
  final String title;
  final String desc;
  final String type;

  const _IncidentTile({required this.title, required this.desc, required this.type});

  @override
  Widget build(BuildContext context) {
    Color bgColor = AppTheme.accentYellow;
    IconData icon = Icons.warning;
    if (type == 'emergency') {
      bgColor = AppTheme.accentRed;
      icon = Icons.bolt;
    } else if (type == 'maintenance') {
      bgColor = Colors.orange;
      icon = Icons.build;
    } else if (type == 'community') {
      bgColor = AppTheme.accentBlue;
      icon = Icons.people;
    }

    final bool isYellow = bgColor == AppTheme.accentYellow;
    final textColor = isYellow ? Colors.black : Colors.white;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: BrutalistContainer(
        backgroundColor: bgColor,
        child: Row(
          children: [
            Icon(icon, color: textColor, size: 28),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: TextStyle(fontWeight: FontWeight.w900, color: textColor)),
                  Text(
                    desc,
                    style: TextStyle(color: isYellow ? Colors.black54 : Colors.white70, fontSize: 12),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final int count;
  final Color color;
  final IconData icon;
  final double width;

  const _StatCard({
    required this.label,
    required this.count,
    required this.color,
    required this.icon,
    this.width = 100,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final borderColor = theme.primaryColor;
    final isYellow = color == AppTheme.accentYellow;
    return Container(
      width: width,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color,
        border: Border.all(color: borderColor, width: 2),
        boxShadow: [
          BoxShadow(color: borderColor, offset: const Offset(3, 3)),
        ],
      ),
      child: Column(
        children: [
          Icon(icon, color: isYellow ? Colors.black : Colors.white, size: 24),
          const SizedBox(height: 4),
          Text(
            '$count',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w900,
              color: isYellow ? Colors.black : Colors.white,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w900,
              color: isYellow ? Colors.black54 : Colors.white70,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
