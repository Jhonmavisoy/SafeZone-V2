import 'package:flutter/material.dart';
import '../widgets/brutalist_container.dart';
import '../theme/app_theme.dart';
import '../services/alert_service.dart';
import '../services/auth_service.dart';
import '../services/map_service.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:go_router/go_router.dart';

class AlertsScreen extends StatelessWidget {
  const AlertsScreen({super.key});

  /// Devuelve tiempo relativo (hace X min, etc.)
  String _timeAgo(dynamic createdAt) {
    if (createdAt == null) return '';
    final date = DateTime.tryParse(createdAt.toString());
    if (date == null) return '';
    final diff = DateTime.now().difference(date);
    if (diff.inSeconds < 60) return 'Ahora mismo';
    if (diff.inMinutes < 60) return 'Hace ${diff.inMinutes} min';
    if (diff.inHours < 24) return 'Hace ${diff.inHours}h';
    return 'Hace ${diff.inDays} días';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final borderColor = theme.primaryColor;
    final isDark = theme.brightness == Brightness.dark;
    final textColorDefault = theme.textTheme.bodyMedium?.color ?? (isDark ? Colors.white : Colors.black);
    final subtleTextColorDefault = isDark ? Colors.white70 : Colors.black54;

    return ListenableBuilder(
      listenable: alertService,
      builder: (context, _) {
        if (alertService.isLoading) {
          return Center(
            child: CircularProgressIndicator(color: borderColor),
          );
        }

        final alerts = alertService.alerts;

        if (alerts.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.green.withValues(alpha: 0.1),
                      border: Border.all(color: Colors.green, width: 3),
                      boxShadow: [
                        BoxShadow(color: borderColor.withValues(alpha: 0.2), offset: const Offset(4, 4)),
                      ],
                    ),
                    child: const Icon(
                      Icons.check_circle_outline,
                      size: 64,
                      color: Colors.green,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'TODO ESTÁ TRANQUILO',
                    style: theme.textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'No hay alertas activas en tu zona.',
                    style: TextStyle(color: subtleTextColorDefault),
                  ),
                ],
              ),
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: alerts.length + 1,
          itemBuilder: (context, index) {
            if (index == 0) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  children: [
                    Text(
                      '${alerts.length} ALERTA(S) ACTIVA(S)',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        color: subtleTextColorDefault,
                      ),
                    ),
                    const Spacer(),
                    if (alertService.unreadCount > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.accentRed,
                          border: Border.all(color: borderColor, width: 2),
                        ),
                        child: const Text(
                          'NUEVA(S)',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            fontSize: 12,
                          ),
                        ),
                      ),
                  ],
                ),
              );
            }

            final alert = alerts[index - 1];
            final type = alert['type']?.toString() ?? 'suspicious';

            Color bgColor = isDark ? theme.cardColor : Colors.white;
            if (type == 'emergency') bgColor = AppTheme.accentRed;
            if (type == 'suspicious') bgColor = AppTheme.accentYellow;
            if (type == 'maintenance') bgColor = AppTheme.accentBlue;
            if (type == 'fire') bgColor = Colors.deepOrange;

            // Determinar color de texto basado en la luminancia del fondo
            final isDarkCard = bgColor.computeLuminance() < 0.5;
            final textColor = isDarkCard ? Colors.white : Colors.black;
            final subTextColor = isDarkCard ? Colors.white70 : Colors.black54;

            return Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: BrutalistContainer(
                backgroundColor: bgColor,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header: título + ícono
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            alert['title']?.toString().toUpperCase() ?? 'ALERTA',
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              color: textColor,
                              fontSize: 16,
                            ),
                          ),
                        ),
                        Icon(_getIconForType(type), color: textColor),
                        const SizedBox(width: 8),
                        if (alert['user_id'] == authService.currentUserId)
                          IconButton(
                            icon: const Icon(Icons.delete_outline),
                            color: textColor,
                            onPressed: () {
                              alertService.deleteAlert(alert['id']);
                            },
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    // Descripción
                    Text(
                      alert['description']?.toString() ?? '',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: textColor,
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Información del reportero y acciones
                    Row(
                      children: [
                        Icon(Icons.person_pin, size: 14, color: subTextColor),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            (alert['profiles']?['full_name'] ?? 'VECINO').toString(),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                              color: textColor.withValues(alpha: 0.8),
                            ),
                          ),
                        ),
                        if (alert['profiles']?['phone_number'] != null)
                          GestureDetector(
                            onTap: () async {
                              final tel = alert['profiles']?['phone_number'];
                              final uri = Uri.parse('tel:$tel');
                              if (await canLaunchUrl(uri)) {
                                await launchUrl(uri);
                              }
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: textColor,
                                border: Border.all(color: Colors.black, width: 2),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.phone, size: 12, color: bgColor),
                                  const SizedBox(width: 4),
                                  Text(
                                    'LLAMAR',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w900,
                                      color: bgColor,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Acciones principales
                    Row(
                      children: [
                        if (alert['location_lat'] != null)
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(right: 8.0),
                              child: GestureDetector(
                                onTap: () {
                                  mapService.centerOn(
                                    alert['location_lat'],
                                    alert['location_lng'],
                                  );
                                  context.go('/map'); // Regresar al mapa
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(vertical: 8),
                                  decoration: BoxDecoration(
                                    color: theme.cardColor,
                                    border: Border.all(color: borderColor, width: 2),
                                    boxShadow: [BoxShadow(color: borderColor, offset: const Offset(2, 2))],
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.location_on, size: 16, color: textColorDefault),
                                      const SizedBox(width: 8),
                                      Text(
                                        'VER EN MAPA',
                                        style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13, color: textColorDefault),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        const Expanded(child: SizedBox()), // Placeholder
                      ],
                    ),
                    const SizedBox(height: 8),

                    // Footer: tipo + tiempo relativo
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: textColor.withValues(alpha: 0.1),
                          ),
                          child: Text(
                            type.toUpperCase(),
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                              color: subTextColor,
                            ),
                          ),
                        ),
                        const Spacer(),
                        Icon(Icons.access_time, size: 12, color: subTextColor),
                        const SizedBox(width: 4),
                        Text(
                          _timeAgo(alert['created_at']),
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: subTextColor,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  IconData _getIconForType(String type) {
    switch (type) {
      case 'emergency':
        return Icons.bolt;
      case 'suspicious':
        return Icons.visibility;
      case 'maintenance':
        return Icons.build;
      case 'fire':
        return Icons.local_fire_department;
      case 'warning':
        return Icons.campaign;
      default:
        return Icons.warning;
    }
  }
}
