import 'package:flutter/material.dart';
import '../services/api_log_service.dart';
import '../services/theme_service.dart';
import '../theme/app_theme.dart';
import '../widgets/brutalist_container.dart';
import '../widgets/brutalist_button.dart';
import '../services/report_service.dart';
import '../services/alert_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool pushNotifications = true;
  bool backgroundLocation = true;
  bool isPrivateProfile = false;
  bool autoShareSos = true;
  double alarmVolume = 0.8;
  double mapQuality = 1.0;
  String selectedLanguage = 'Español';

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: themeService,
      builder: (context, _) {
        final theme = Theme.of(context);
        final isDark = theme.brightness == Brightness.dark;
        final textColor = isDark ? Colors.white : Colors.black;
        final subtleColor = isDark ? Colors.white70 : Colors.black54;
        final cardColor = theme.cardColor;
        
        return Scaffold(
          backgroundColor: theme.scaffoldBackgroundColor,
          appBar: AppBar(
            title: Text('AJUSTES Y MONITOR', style: TextStyle(fontWeight: FontWeight.w900, color: textColor)),
            backgroundColor: theme.scaffoldBackgroundColor,
            elevation: 0,
            iconTheme: IconThemeData(color: textColor),
          ),
          body: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Text('GENERAL', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: textColor)),
              const SizedBox(height: 16),
              _buildToggle(Icons.notifications, 'Notificaciones Push', pushNotifications, (v) => setState(() => pushNotifications = v), textColor, cardColor),
              _buildToggle(Icons.dark_mode, 'Modo Oscuro', isDark, (v) => themeService.toggleTheme(v), textColor, cardColor),
              _buildToggle(Icons.language, 'Idioma: $selectedLanguage', true, (v) {
                setState(() => selectedLanguage = selectedLanguage == 'Español' ? 'English' : 'Español');
              }, textColor, cardColor),
              
              const SizedBox(height: 32),
              Text('PRIVACIDAD Y SEGURIDAD', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: textColor)),
              const SizedBox(height: 16),
              _buildToggle(Icons.lock_outline, 'Perfil Privado', isPrivateProfile, (v) => setState(() => isPrivateProfile = v), textColor, cardColor),
              _buildToggle(Icons.share_location, 'Compartir SOS auto.', autoShareSos, (v) => setState(() => autoShareSos = v), textColor, cardColor),
              _buildToggle(Icons.location_on, 'Seguimiento en Vivo', backgroundLocation, (v) => setState(() => backgroundLocation = v), textColor, cardColor),

              const SizedBox(height: 32),
              Text('PREFERENCIAS DEL SISTEMA', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: textColor)),
              const SizedBox(height: 16),
              
              BrutalistContainer(
                backgroundColor: cardColor,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.volume_up, color: textColor),
                        const SizedBox(width: 8),
                        Text('Volumen de Alarmas', style: TextStyle(fontWeight: FontWeight.bold, color: textColor)),
                        const Spacer(),
                        Text('${(alarmVolume * 100).toInt()}%', style: TextStyle(fontWeight: FontWeight.w900, color: AppTheme.accentYellow)),
                      ],
                    ),
                    Slider(
                      value: alarmVolume,
                      onChanged: (v) => setState(() => alarmVolume = v),
                      activeColor: AppTheme.accentYellow,
                      inactiveColor: subtleColor,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              BrutalistContainer(
                backgroundColor: cardColor,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.map, color: textColor),
                        const SizedBox(width: 8),
                        Text('Calidad del Mapa', style: TextStyle(fontWeight: FontWeight.bold, color: textColor)),
                        const Spacer(),
                        Text(mapQuality > 0.6 ? 'Alta' : (mapQuality > 0.3 ? 'Media' : 'Baja'), style: TextStyle(fontWeight: FontWeight.w900, color: AppTheme.accentBlue)),
                      ],
                    ),
                    Slider(
                      value: mapQuality,
                      onChanged: (v) => setState(() => mapQuality = v),
                      activeColor: AppTheme.accentBlue,
                      inactiveColor: subtleColor,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 48),
              Text('MONITOR TÉCNICO', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: textColor)),
              const SizedBox(height: 16),
              
              Row(
                children: [
                  Expanded(
                    child: _buildStatCard('REPORTES', reportService.reports.length.toString(), AppTheme.accentYellow),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildStatCard('ALERTAS', alertService.alerts.length.toString(), AppTheme.accentRed),
                  ),
                ],
              ),
              
              const SizedBox(height: 32),
              Text('CONEXIÓN A API / SUPABASE', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14, color: subtleColor)),
              const SizedBox(height: 12),
              
              ListenableBuilder(
                listenable: apiLogService,
                builder: (context, _) {
                  if (apiLogService.logs.isEmpty) {
                    return BrutalistContainer(
                      backgroundColor: cardColor,
                      child: Center(child: Text('Sin actividad en red', style: TextStyle(color: subtleColor, fontWeight: FontWeight.bold))),
                    );
                  }
                  return Column(
                    children: apiLogService.logs.take(10).map((log) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: BrutalistContainer(
                          backgroundColor: log.isError 
                            ? AppTheme.accentRed.withValues(alpha: 0.1) 
                            : cardColor,
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: log.isError ? AppTheme.accentRed : theme.primaryColor,
                                  border: Border.all(color: Colors.black, width: 1),
                                ),
                                child: Text(
                                  log.method,
                                  style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w900),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      log.endpoint,
                                      style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, fontFamily: 'monospace', color: textColor),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    Text(
                                      'LATENCIA: 45ms • ${log.timestamp.hour}:${log.timestamp.minute}:${log.timestamp.second}',
                                      style: TextStyle(fontSize: 8, color: subtleColor, fontWeight: FontWeight.bold),
                                    ),
                                  ],
                                ),
                              ),
                              if (log.isError) const Icon(Icons.error_outline, color: AppTheme.accentRed, size: 18),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  );
                },
              ),
              
              const SizedBox(height: 32),
              BrutalistButton(
                onPressed: () => apiLogService.clear(),
                text: 'REINICIAR MONITOR',
                backgroundColor: isDark ? const Color(0xFF333333) : Colors.white,
                icon: Icons.refresh,
              ),
              const SizedBox(height: 48),
            ],
          ),
        );
      }
    );
  }

  Widget _buildToggle(IconData icon, String title, bool value, ValueChanged<bool> onChanged, Color textColor, Color bgColor) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: BrutalistContainer(
        backgroundColor: bgColor,
        child: Row(
          children: [
            Icon(icon, color: textColor),
            const SizedBox(width: 16),
            Expanded(child: Text(title, style: TextStyle(fontWeight: FontWeight.w900, color: textColor))),
            Switch(
              value: value, 
              onChanged: onChanged, 
              activeThumbColor: AppTheme.accentYellow,
              activeTrackColor: AppTheme.accentYellow.withValues(alpha: 0.5),
              inactiveThumbColor: Colors.grey,
              inactiveTrackColor: Colors.grey.withValues(alpha: 0.3),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard(String label, String value, Color color) {
    return BrutalistContainer(
      backgroundColor: color,
      child: Column(
        children: [
          Text(label, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.black)),
          Text(value, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: Colors.black)),
        ],
      ),
    );
  }
}
