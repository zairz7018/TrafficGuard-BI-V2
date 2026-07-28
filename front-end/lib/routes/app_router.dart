import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../features/auth/domain/providers/auth_provider.dart';
import '../features/auth/presentation/screens/splash_screen.dart';
import '../features/auth/presentation/screens/login_screen.dart';
import '../features/dashboard/presentation/screens/dashboard_screen.dart';
import '../features/infractions/presentation/screens/infractions_list_screen.dart';
import '../features/infractions/presentation/screens/infraction_detail_screen.dart';
import '../features/vehicles/presentation/screens/vehicles_list_screen.dart';
import '../features/vehicles/presentation/screens/vehicle_detail_screen.dart';
import '../features/vehicles/presentation/screens/vehicle_history_screen.dart';
import '../features/alerts/presentation/screens/alerts_list_screen.dart';
import '../features/alerts/presentation/screens/alert_detail_screen.dart';
import '../features/black_spots/presentation/screens/black_spots_list_screen.dart';
import '../features/black_spots/presentation/screens/black_spot_detail_screen.dart';
import '../features/black_spots/presentation/screens/create_edit_black_spot_screen.dart';
import '../features/upload_video/presentation/screens/video_upload_screen.dart';
import '../features/upload_video/presentation/screens/detection_results_screen.dart';
import '../features/profile/presentation/screens/profile_screen.dart';
import '../features/profile/presentation/screens/settings_screen.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authProvider);

  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: RouterNotifier(ref),
    redirect: (context, state) {
      final isLoading = authState.maybeMap(
        initial: (_) => true,
        loading: (_) => true,
        orElse: () => false,
      );
      final isAuthenticated = authState.maybeMap(
        authenticated: (_) => true,
        orElse: () => false,
      );
      final onSplash = state.matchedLocation == '/splash';
      final onLogin = state.matchedLocation == '/login';

      if (isLoading) return onSplash ? null : '/splash';
      if (!isAuthenticated && !onLogin) return '/login';
      if (isAuthenticated && (onLogin || onSplash)) return '/dashboard';
      return null;
    },
    routes: [
      GoRoute(
        path: '/splash',
        builder: (_, __) => const SplashScreen(),
      ),
      GoRoute(
        path: '/login',
        builder: (_, __) => const LoginScreen(),
      ),
      GoRoute(
        path: '/dashboard',
        builder: (_, __) => const DashboardScreen(),
      ),

      // ── Infractions ──────────────────────────────────────────────────────
      GoRoute(
        path: '/infractions',
        builder: (_, __) => const InfractionsListScreen(),
        routes: [
          GoRoute(
            path: ':id',
            builder: (_, state) =>
                InfractionDetailScreen(id: state.pathParameters['id']!),
          ),
        ],
      ),

      // ── Vehicles ─────────────────────────────────────────────────────────
      GoRoute(
        path: '/vehicles',
        builder: (_, __) => const VehiclesListScreen(),
        routes: [
          GoRoute(
            path: ':id',
            builder: (_, state) =>
                VehicleDetailScreen(id: state.pathParameters['id']!),
            routes: [
              GoRoute(
                path: 'history',
                builder: (_, state) =>
                    VehicleHistoryScreen(id: state.pathParameters['id']!),
              ),
            ],
          ),
        ],
      ),

      // ── Alerts ───────────────────────────────────────────────────────────
      GoRoute(
        path: '/alerts',
        builder: (_, __) => const AlertsListScreen(),
        routes: [
          GoRoute(
            path: ':id',
            builder: (_, state) =>
                AlertDetailScreen(id: state.pathParameters['id']!),
          ),
        ],
      ),

      // ── Black Spots ───────────────────────────────────────────────────────
      GoRoute(
        path: '/black-spots',
        builder: (_, __) => const BlackSpotsListScreen(),
        routes: [
          GoRoute(
            path: 'create',
            builder: (_, __) => const CreateEditBlackSpotScreen(),
          ),
          GoRoute(
            path: ':id',
            builder: (_, state) =>
                BlackSpotDetailScreen(id: state.pathParameters['id']!),
            routes: [
              GoRoute(
                path: 'edit',
                builder: (_, state) => CreateEditBlackSpotScreen(
                  id: state.pathParameters['id'],
                ),
              ),
            ],
          ),
        ],
      ),

      // ── Video Upload ──────────────────────────────────────────────────────
      GoRoute(
        path: '/upload-video',
        builder: (_, __) => const VideoUploadScreen(),
      ),
      GoRoute(
        path: '/detection-results/:id',
        builder: (_, state) =>
            DetectionResultsScreen(videoId: state.pathParameters['id']!),
      ),

      // ── Profile ───────────────────────────────────────────────────────────
      GoRoute(
        path: '/profile',
        builder: (_, __) => const ProfileScreen(),
      ),
      GoRoute(
        path: '/settings',
        builder: (_, __) => const SettingsScreen(),
      ),
    ],
    errorBuilder: (_, state) => Scaffold(
      body: Center(child: Text('Page introuvable: ${state.error}')),
    ),
  );
});

class RouterNotifier extends ChangeNotifier {
  final Ref _ref;
  RouterNotifier(this._ref) {
    _ref.listen(authProvider, (_, __) => notifyListeners());
  }
}
