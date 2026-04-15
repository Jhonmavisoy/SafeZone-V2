import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../theme/app_theme.dart';
import '../services/auth_service.dart';
import '../services/alert_service.dart';
import '../services/report_service.dart';
import '../widgets/debug_console.dart';

class MainShell extends StatelessWidget {
  final StatefulNavigationShell navigationShell;

  const MainShell({super.key, required this.navigationShell});

  void _onTap(int index) {
    // Limpiar notificaciones al entrar en las pestañas correspondientes
    if (index == 1) reportService.resetUnreadCount();
    if (index == 4) alertService.resetUnreadCount();

    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  void _logout(BuildContext context) async {
    await authService.signOut();
    if (context.mounted) {
      context.go('/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final borderColor = theme.primaryColor;
    final bgColor = theme.scaffoldBackgroundColor;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: bgColor,
        elevation: 0,
        toolbarHeight: 80,
        shape: Border(
          bottom: BorderSide(
            color: borderColor,
            width: AppTheme.borderWidth,
          ),
        ),
        title: Row(
          children: [
            Icon(Icons.security, color: borderColor, size: 32),
            const SizedBox(width: 12),
            Text(
              'COMUNIDAD SMART',
              style: theme.textTheme.displaySmall?.copyWith(
                fontSize: 22,
                letterSpacing: -1,
                color: theme.textTheme.displaySmall?.color,
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16.0),
            child: Center(
              child: Container(
                decoration: BoxDecoration(
                  color: theme.cardColor,
                  border: Border.all(color: borderColor, width: 2),
                  boxShadow: [
                    BoxShadow(color: borderColor, offset: const Offset(2, 2)),
                  ],
                ),
                child: ListenableBuilder(
                  listenable: Listenable.merge([alertService, reportService]),
                  builder: (context, _) {
                    final totalUnread =
                        alertService.unreadCount + reportService.unreadCount;
                    return Badge(
                      isLabelVisible: totalUnread > 0,
                      label: Text(totalUnread.toString()),
                      backgroundColor: AppTheme.accentRed,
                      child: IconButton(
                        icon: Icon(
                          Icons.notifications,
                          color: borderColor,
                        ),
                        onPressed: () => _onTap(4), // Ir a alertas
                        hoverColor: AppTheme.accentYellow,
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 24.0),
            child: Center(
              child: Container(
                decoration: BoxDecoration(
                  border: Border.all(color: borderColor, width: 2),
                  color: AppTheme.accentBlue,
                  boxShadow: [
                    BoxShadow(color: borderColor, offset: const Offset(2, 2)),
                  ],
                ),
                child: IconButton(
                  tooltip: 'Cerrar Sesión (${authService.currentUserId ?? ''})',
                  icon: const Icon(Icons.logout, color: Colors.white),
                  onPressed: () => _logout(context),
                  hoverColor: AppTheme.accentRed,
                ),
              ),
            ),
          ),
        ],
      ),
      body: Stack(
        children: [
          navigationShell,
          const DebugConsole(),
        ],
      ),
      bottomNavigationBar: Container(
        height: 80,
        decoration: BoxDecoration(
          color: bgColor,
          border: Border(
            top: BorderSide(
              color: borderColor,
              width: AppTheme.borderWidth,
            ),
          ),
        ),
        child: Row(
          children: [
            _buildNavItem(context, 0, Icons.map, 'MAPA'),
            _buildNavItem(context, 1, Icons.edit_document, 'REPORTES'),
            _buildNavItem(
              context,
              2,
              Icons.emergency,
              'SOS',
              iconColor: AppTheme.accentRed,
            ),
            _buildNavItem(context, 3, Icons.camera_enhance, 'SCANNER'),
            _buildNavItem(context, 4, Icons.notifications_active, 'ALERTAS'),
            _buildNavItem(
              context,
              5,
              Icons.chat,
              'CHATS',
              iconColor: AppTheme.accentBlue,
            ),
            _buildNavItem(context, 6, Icons.local_fire_department, 'ZONAS'),
            _buildNavItem(context, 7, Icons.person, 'PERFIL'),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem(
    BuildContext context,
    int index,
    IconData icon,
    String label, {
    Color? iconColor,
  }) {
    final theme = Theme.of(context);
    final borderColor = theme.primaryColor;
    final isSelected = navigationShell.currentIndex == index;
    final labelColor = theme.textTheme.bodyMedium?.color ?? (theme.brightness == Brightness.dark ? Colors.white70 : Colors.black54);

    return Expanded(
      child: GestureDetector(
        onTap: () => _onTap(index),
        child: Container(
          decoration: BoxDecoration(
            color: isSelected ? AppTheme.accentYellow : Colors.transparent,
            border: isSelected
                ? Border.all(color: borderColor, width: 2)
                : null,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                color: isSelected
                    ? AppTheme.primary
                    : (iconColor ?? labelColor),
                size: 28,
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  fontFamily: 'Space Grotesk',
                  fontWeight: FontWeight.bold,
                  fontSize: 10,
                  color: isSelected ? AppTheme.primary : labelColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
