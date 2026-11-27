import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/login_screen.dart';
import '../../features/budgets/budgets_screen.dart';
import '../../features/cards/cards_screen.dart';
import '../../features/connections/connections_screen.dart';
import '../../features/home/home_screen.dart';
import '../../features/notifications/notifications_screen.dart';
import '../../features/transactions/transactions_screen.dart';
import '../auth/auth_controller.dart';
import 'app_shell.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>();

final appRouterProvider = Provider<GoRouter>((ref) {
  // Rebuilding on every auth change is fine at this scale and keeps the
  // redirect logic trivial; revisit with refreshListenable if routing
  // becomes a perf concern once there are more than five screens.
  final isSignedIn = ref.watch(authControllerProvider) != null;

  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/home',
    redirect: (context, state) {
      final loggingIn = state.matchedLocation == '/login';
      if (!isSignedIn) return loggingIn ? null : '/login';
      if (loggingIn) return '/home';
      return null;
    },
    routes: [
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      // Conexões has no bottom nav (SPEC.md: "botão voltar → Início"), so it
      // sits outside the StatefulShellRoute instead of being a 5th branch.
      GoRoute(
          path: '/connections',
          builder: (context, state) => const ConnectionsScreen()),
      GoRoute(
          path: '/notifications',
          builder: (context, state) => const NotificationsScreen()),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            AppShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(
                path: '/home', builder: (context, state) => const HomeScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
                path: '/transactions',
                builder: (context, state) => const TransactionsScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
                path: '/cards',
                builder: (context, state) => const CardsScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
                path: '/budgets',
                builder: (context, state) => const BudgetsScreen()),
          ]),
        ],
      ),
    ],
  );
});
