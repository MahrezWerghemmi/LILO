import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../auth_state.dart';
import '../../screens/challenges/challenges_screen.dart';
import '../../screens/dashboard/dashboard_screen.dart';
import '../../screens/auth_screen.dart';
import '../../screens/challenges/challenge_details_screen.dart';
import '../../screens/challenges/create_challenge_screen.dart';
import '../../screens/planner/planner_screen.dart';
import '../../screens/profile/profile_screen.dart';
import '../../screens/rooms/rooms_screen.dart';
import '../../screens/rooms/create_room_screen.dart';
import '../../screens/rooms/room_experience_screen.dart';
import '../../screens/rankings/rankings_screen.dart';
import '../../screens/statistics/statistics_screen.dart';
import '../../screens/timer_screen.dart';
import '../../widgets/app_bottom_navigation.dart';

class DeferredAuthRefresh extends ChangeNotifier {
  DeferredAuthRefresh(this._auth) {
    _auth.addListener(_handleAuthChange);
  }

  final AuthState _auth;
  bool _scheduled = false;
  bool _disposed = false;

  void _handleAuthChange() {
    if (_scheduled || _disposed) return;
    _scheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scheduled = false;
      if (!_disposed) notifyListeners();
    });
  }

  @override
  void dispose() {
    _disposed = true;
    _auth.removeListener(_handleAuthChange);
    super.dispose();
  }
}

GoRouter createAppRouter(AuthState auth, Listenable authRefresh) => GoRouter(
      refreshListenable: authRefresh,
      initialLocation: '/loading',
      redirect: (context, state) {
        final location = state.uri.path;
        if (auth.loading) return location == '/loading' ? null : '/loading';
        if (!auth.isLoggedIn) return location == '/auth' ? null : '/auth';
        if (location == '/auth' || location == '/loading' || location == '/') {
          return '/dashboard';
        }
        return null;
      },
      routes: [
        GoRoute(
          path: '/loading',
          builder: (context, state) => const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          ),
        ),
        GoRoute(path: '/auth', builder: (context, state) => const AuthScreen()),
        GoRoute(path: '/', redirect: (context, state) => '/dashboard'),
        ShellRoute(
          builder: (context, state, child) => AppBottomNavigation(child: child),
          routes: [
            GoRoute(
                path: '/dashboard',
                builder: (context, state) => const DashboardScreen()),
            GoRoute(
                path: '/timer',
                builder: (context, state) => const TimerScreen()),
            GoRoute(
                path: '/planner',
                builder: (context, state) => const PlannerScreen()),
            GoRoute(
                path: '/statistics',
                builder: (context, state) => const StatisticsScreen()),
            GoRoute(
                path: '/rooms',
                builder: (context, state) => const RoomsScreen()),
            GoRoute(
              path: '/rooms/create',
              builder: (context, state) => const CreateRoomScreen(),
            ),
            GoRoute(
              path: '/rooms/:id',
              builder: (context, state) => RoomExperienceScreen(
                roomId: state.pathParameters['id']!,
              ),
            ),
            GoRoute(
                path: '/challenges',
                builder: (context, state) => const ChallengesScreen()),
            GoRoute(
              path: '/challenges/create',
              builder: (context, state) => const CreateChallengeScreen(),
            ),
            GoRoute(
              path: '/challenges/:id',
              builder: (context, state) => ChallengeDetailsScreen(
                challengeId: state.pathParameters['id']!,
              ),
            ),
            GoRoute(
              path: '/rankings',
              builder: (context, state) => const RankingsScreen(),
            ),
            GoRoute(
                path: '/profile',
                builder: (context, state) => const ProfileScreen()),
          ],
        ),
      ],
    );
