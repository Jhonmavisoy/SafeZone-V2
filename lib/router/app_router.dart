import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../services/auth_service.dart';
import '../screens/main_shell.dart';
import '../screens/dashboard_screen.dart';
import '../screens/reports_screen.dart';
import '../screens/sos_screen.dart';
import '../screens/alerts_screen.dart';
import '../screens/chats_list_screen.dart';
import '../screens/chat_detailed_screen.dart';
import '../screens/login_screen.dart';
import '../screens/profile_screen.dart';
import '../screens/vision_scanner_screen.dart';
import '../screens/hotzones_screen.dart';

final GlobalKey<NavigatorState> _rootNavigatorKey = GlobalKey<NavigatorState>(
  debugLabel: 'root',
);

final GoRouter appRouter = GoRouter(
  navigatorKey: _rootNavigatorKey,
  initialLocation: '/map',
  refreshListenable: authService,
  redirect: (context, state) {
    final loggedIn = authService.isAuthenticated;
    final isGoingToLogin = state.uri.toString() == '/login';
    if (!loggedIn && !isGoingToLogin) return '/login';
    if (loggedIn && isGoingToLogin) return '/map';
    return null;
  },
  routes: [
    GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
    GoRoute(
      path: '/chat/:id',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) =>
          ChatDetailedScreen(targetUserId: state.pathParameters['id']!),
    ),
    GoRoute(
      path: '/vision',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) => const VisionScannerScreen(),
    ),
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) =>
          MainShell(navigationShell: navigationShell),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(path: '/map', builder: (_, _) => const DashboardScreen()),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(path: '/reports', builder: (_, _) => const ReportsScreen()),
          ],
        ),
        StatefulShellBranch(
          routes: [GoRoute(path: '/sos', builder: (_, _) => const SosScreen())],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/scanner',
              builder: (_, _) => const VisionScannerScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(path: '/alerts', builder: (_, _) => const AlertsScreen()),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(path: '/chats', builder: (_, _) => const ChatsListScreen()),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/hotzones',
              builder: (_, _) => const HotzonesScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(path: '/profile', builder: (_, _) => const ProfileScreen()),
          ],
        ),
      ],
    ),
  ],
);
