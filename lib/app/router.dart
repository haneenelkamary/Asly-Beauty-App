import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/admin/admin_categories_screen.dart';
import '../features/admin/admin_home_screen.dart';
import '../features/admin/admin_ingredient_form_screen.dart';
import '../features/admin/admin_ingredients_screen.dart';
import '../features/admin/admin_login_screen.dart';
import '../features/admin/admin_product_form_screen.dart';
import '../features/admin/admin_products_screen.dart';
import '../features/discover/discover_screen.dart';
import '../features/explore/explore_screen.dart';
import '../features/home/home_screen.dart';
import '../features/ingredients/ingredient_detail_screen.dart';
import '../features/journal/journal_edit_screen.dart';
import '../features/journal/journal_screen.dart';
import '../features/onboarding/onboarding_screen.dart';
import '../features/products/product_detail_screen.dart';
import '../features/profile/profile_screen.dart';
import '../features/routine/questionnaire_screen.dart';
import '../features/routine/routine_edit_screen.dart';
import '../features/routine/routine_screen.dart';
import '../models/routine.dart';
import '../providers/settings_providers.dart';
import 'app_shell.dart';
import 'localization/app_localizations.dart';
import 'routes.dart';

/// Fade + slight slide for pages opened on top of the tabs.
CustomTransitionPage<void> _page(GoRouterState state, Widget child) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionDuration: const Duration(milliseconds: 250),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(begin: const Offset(0, 0.03), end: Offset.zero).animate(curved),
          child: child,
        ),
      );
    },
  );
}

/// Navigation map
///   tabs (StatefulShellRoute, keeps each tab's state): /home /explore /routine /discover /profile
///   pages on top: product, ingredient, questionnaire, routine editor, journal, admin screens
///
/// Route guards (the `redirect` below, re-evaluated whenever onboarding or the admin session changes):
///   onboarding not finished -> /onboarding
///   onboarding finished     -> /onboarding is not reachable any more
///   /admin/* while locked   -> /admin/login
final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref.listen<bool>(onboardingProvider, (_, __) => refresh.value++);
  ref.listen<bool>(adminSessionProvider, (_, __) => refresh.value++);
  ref.onDispose(refresh.dispose);

  String? redirect(BuildContext context, GoRouterState state) {
    final location = state.matchedLocation;
    if (!ref.read(onboardingProvider)) return location == Routes.onboarding ? null : Routes.onboarding;
    if (location == Routes.onboarding) return Routes.home;

    final unlocked = ref.read(adminSessionProvider);
    final inAdmin = location.startsWith(Routes.admin);
    if (inAdmin && location != Routes.adminLogin && !unlocked) return Routes.adminLogin;
    if (location == Routes.adminLogin && unlocked) return Routes.admin;
    return null;
  }

  return GoRouter(
    initialLocation: Routes.home,
    refreshListenable: refresh,
    redirect: redirect,
    errorBuilder: (context, state) => Scaffold(
      appBar: AppBar(title: Text(context.t('page_not_found'))),
      body: Center(
        child: FilledButton(onPressed: () => context.go(Routes.home), child: Text(context.t('go_home'))),
      ),
    ),
    routes: [
      GoRoute(path: Routes.onboarding, pageBuilder: (_, s) => _page(s, const OnboardingScreen())),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(navigationShell: shell),
        branches: [
          StatefulShellBranch(
            routes: [GoRoute(path: Routes.home, builder: (_, __) => const HomeScreen())],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: Routes.explore, builder: (_, __) => const ExploreScreen())],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: Routes.routine, builder: (_, __) => const RoutineScreen())],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.discover,
                builder: (_, s) => DiscoverScreen(initialTab: s.uri.queryParameters['tab']),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: Routes.profile, builder: (_, __) => const ProfileScreen())],
          ),
        ],
      ),
      // `extra` carries the Hero tag of the card that was tapped (data passed between screens).
      GoRoute(
        path: '/product/:id',
        pageBuilder: (_, s) => _page(
          s,
          ProductDetailScreen(productKey: Routes.keyFromRouteId(s.pathParameters['id']!), heroTag: s.extra as String?),
        ),
      ),
      GoRoute(
        path: '/ingredient/:slug',
        pageBuilder: (_, s) => _page(s, IngredientDetailScreen(slug: s.pathParameters['slug']!)),
      ),
      GoRoute(path: Routes.questionnaire, pageBuilder: (_, s) => _page(s, const QuestionnaireScreen())),
      // `extra` carries the generated routine draft; without it the saved routine with this id is edited.
      GoRoute(
        path: '/routine/edit/:id',
        pageBuilder: (_, s) =>
            _page(s, RoutineEditScreen(routineId: s.pathParameters['id']!, draft: s.extra as Routine?)),
      ),
      GoRoute(path: Routes.journal, pageBuilder: (_, s) => _page(s, const JournalScreen())),
      GoRoute(
        path: '/profile/journal/edit/:id',
        pageBuilder: (_, s) => _page(s, JournalEditScreen(entryId: s.pathParameters['id']!)),
      ),
      GoRoute(path: Routes.adminLogin, pageBuilder: (_, s) => _page(s, const AdminLoginScreen())),
      GoRoute(path: Routes.admin, pageBuilder: (_, s) => _page(s, const AdminHomeScreen())),
      GoRoute(path: '/admin/products', pageBuilder: (_, s) => _page(s, const AdminProductsScreen())),
      GoRoute(
        path: '/admin/product/:id',
        pageBuilder: (_, s) => _page(s, AdminProductFormScreen(productId: s.pathParameters['id']!)),
      ),
      GoRoute(path: '/admin/categories', pageBuilder: (_, s) => _page(s, const AdminCategoriesScreen())),
      GoRoute(path: '/admin/ingredients', pageBuilder: (_, s) => _page(s, const AdminIngredientsScreen())),
      GoRoute(
        path: '/admin/ingredient/:slug',
        pageBuilder: (_, s) => _page(s, AdminIngredientFormScreen(slug: s.pathParameters['slug']!)),
      ),
    ],
  );
});
