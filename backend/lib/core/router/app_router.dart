import 'package:blacklabelcs/async_value_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../providers/providers.dart';
import '../../presentation/auth/login_screen.dart';
import '../../presentation/auth/register_screen.dart';
import '../../presentation/auth/splash_screen.dart';
import '../../presentation/booking/home_screen.dart';
import '../../presentation/booking/my_reservations_screen.dart';
import '../../presentation/booking/select_category_screen.dart';
import '../../presentation/booking/select_location_screen.dart';
import '../../presentation/booking/booking_details_screen.dart';
import '../../presentation/booking/booking_confirmation_screen.dart';
import '../../presentation/booking/reservation_detail_screen.dart';
import '../../presentation/tracking/tracking_screen.dart';
import '../../presentation/invoices/invoices_screen.dart';
import '../../presentation/invoices/invoice_detail_screen.dart';
import '../../presentation/notifications/notifications_screen.dart';
import '../../presentation/profile/profile_screen.dart';
import '../../presentation/shared/widgets/main_shell.dart';
import '../../presentation/chauffeur/chauffeur_shell.dart';
import '../../presentation/chauffeur/chauffeur_home_screen.dart';
import '../../presentation/chauffeur/chauffeur_trip_screen.dart';
import '../../presentation/chauffeur/chauffeur_profile_screen.dart';
import '../../presentation/admin/admin_shell.dart';
import '../../presentation/admin/admin_dashboard_screen.dart';
import '../../presentation/admin/admin_reservations_screen.dart';
import '../../presentation/admin/admin_customers_screen.dart';
import '../../presentation/admin/admin_chauffeurs_screen.dart';
import '../../presentation/admin/admin_vehicles_screen.dart';
import '../../presentation/admin/admin_payments_screen.dart';
import '../../presentation/admin/admin_invoices_screen.dart';
import '../../presentation/admin/admin_promo_codes_screen.dart';
import '../../presentation/profile/saved_addresses_screen.dart';
import '../../presentation/recurring/recurring_config_screen.dart';
import '../../presentation/recurring/recurring_bookings_screen.dart';
import '../../presentation/reviews/rate_trip_screen.dart';
import '../../presentation/chat/chat_screen.dart';
import '../../presentation/chauffeur/chauffeur_earnings_screen.dart';

/// Turns auth changes into a [Listenable] so GoRouter can re-run its
/// `redirect` callback without the whole [GoRouter] being rebuilt.
///
/// This provider is never invalidated, so it (and therefore the
/// [GoRouter] built below) is only created ONCE for the app's lifetime.
class _AuthRefreshNotifier extends ChangeNotifier {
  _AuthRefreshNotifier(Ref ref) {
    ref.listen<AsyncValue>(authProvider, (_, __) => notifyListeners());
  }
}

final _authRefreshNotifierProvider = Provider<_AuthRefreshNotifier>((ref) {
  return _AuthRefreshNotifier(ref);
});

final routerProvider = Provider<GoRouter>((ref) {
  // Watching this stable notifier (instead of `authProvider` directly)
  // means this provider builder runs only once, so GoRouter itself is
  // created a single time and never resets to `initialLocation` again.
  final refreshNotifier = ref.watch(_authRefreshNotifierProvider);

  // True once the very first auth check (token restore, etc.) has
  // finished. After that, later `isLoading` blips (silent token
  // refresh, re-fetching the user, ...) must NOT send an already
  // signed-in user back to the splash screen.
  var initialCheckDone = false;

  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      // Read fresh (not watch) since we no longer watch authProvider above.
      final auth = ref.read(authProvider);
      final user = auth.valueOrNull;
      final isAuth = user != null;
      final isLoading = auth.isLoading;
      final loc = state.matchedLocation;

      if (isLoading) {
        return initialCheckDone ? null : '/splash';
      }
      initialCheckDone = true;

      final publicRoutes = ['/login', '/register', '/splash'];
      if (!isAuth && !publicRoutes.contains(loc)) return '/login';

      // Routes shared by every role, regardless of their own area —
      // must be exempt from the "stay inside your area" rules below.
      final sharedRoutes = ['/chat'];
      final isSharedRoute = sharedRoutes.any((p) => loc.startsWith(p));

      if (isAuth) {
        // Route each role to its own area on first entry after login.
        if (publicRoutes.contains(loc)) {
          if (user.isAdmin) return '/admin/dashboard';
          if (user.isChauffeur) return '/chauffeur/home';
          return '/home';
        }
        if (!isSharedRoute) {
          // Keep each role inside its own area.
          if (user.isAdmin && !loc.startsWith('/admin'))
            return '/admin/dashboard';
          if (user.isChauffeur && !loc.startsWith('/chauffeur'))
            return '/chauffeur/home';
          if (user.isCustomer &&
              (loc.startsWith('/admin') || loc.startsWith('/chauffeur'))) {
            return '/home';
          }
        }
      }

      return null;
    },
    routes: [
      GoRoute(path: '/splash', builder: (_, __) => const SplashScreen()),
      GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
      GoRoute(path: '/register', builder: (_, __) => const RegisterScreen()),
      GoRoute(
        path: '/chat/:id',
        builder: (_, state) =>
            ChatScreen(reservationId: state.pathParameters['id']!),
      ),

      // ─── Customer ───────────────────────────────────────────────
      ShellRoute(
        builder: (ctx, state, child) => MainShell(child: child),
        routes: [
          GoRoute(path: '/home', builder: (_, __) => const HomeScreen()),
          GoRoute(
            path: '/reservations',
            builder: (_, __) => const MyReservationsScreen(),
          ),
          GoRoute(
            path: '/book/category',
            builder: (_, __) => const SelectCategoryScreen(),
          ),
          GoRoute(
            path: '/book/location',
            builder: (_, state) => SelectLocationScreen(
              mode: state.uri.queryParameters['mode'] ?? 'pickup',
            ),
          ),
          GoRoute(
            path: '/book/details',
            builder: (_, __) => const BookingDetailsScreen(),
          ),
          GoRoute(
            path: '/book/confirm',
            builder: (_, __) => const BookingConfirmationScreen(),
          ),
          GoRoute(
            path: '/reservation/:id',
            builder: (_, state) =>
                ReservationDetailScreen(id: state.pathParameters['id']!),
          ),
          GoRoute(
            path: '/tracking/:id',
            builder: (_, state) =>
                TrackingScreen(reservationId: state.pathParameters['id']!),
          ),
          GoRoute(
            path: '/invoices',
            builder: (_, __) => const InvoicesScreen(),
          ),
          GoRoute(
            path: '/invoices/:id',
            builder: (_, state) =>
                InvoiceDetailScreen(id: state.pathParameters['id']!),
          ),
          GoRoute(
            path: '/notifications',
            builder: (_, __) => const NotificationsScreen(),
          ),
          GoRoute(path: '/profile', builder: (_, __) => const ProfileScreen()),
          GoRoute(
            path: '/saved-addresses',
            builder: (_, __) => const SavedAddressesScreen(),
          ),
          GoRoute(
            path: '/recurring-bookings',
            builder: (_, __) => const RecurringBookingsScreen(),
          ),
          GoRoute(
            path: '/book/recurring-config',
            builder: (_, __) => const RecurringConfigScreen(),
          ),
          GoRoute(
            path: '/reservation/:id/rate',
            builder: (_, state) =>
                RateTripScreen(reservationId: state.pathParameters['id']!),
          ),
        ],
      ),

      // ─── Chauffeur ──────────────────────────────────────────────
      ShellRoute(
        builder: (ctx, state, child) => ChauffeurShell(child: child),
        routes: [
          GoRoute(
            path: '/chauffeur/home',
            builder: (_, __) => const ChauffeurHomeScreen(),
          ),
          GoRoute(
            path: '/chauffeur/trip/:id',
            builder: (_, state) =>
                ChauffeurTripScreen(reservationId: state.pathParameters['id']!),
          ),
          GoRoute(
            path: '/chauffeur/profile',
            builder: (_, __) => const ChauffeurProfileScreen(),
          ),
          GoRoute(
            path: '/chauffeur/earnings',
            builder: (_, __) => const ChauffeurEarningsScreen(),
          ),
        ],
      ),

      // ─── Admin (Flutter Web friendly, responsive shell) ────────
      ShellRoute(
        builder: (ctx, state, child) => AdminShell(child: child),
        routes: [
          GoRoute(
            path: '/admin/dashboard',
            builder: (_, __) => const AdminDashboardScreen(),
          ),
          GoRoute(
            path: '/admin/reservations',
            builder: (_, __) => const AdminReservationsScreen(),
          ),
          GoRoute(
            path: '/admin/customers',
            builder: (_, __) => const AdminCustomersScreen(),
          ),
          GoRoute(
            path: '/admin/chauffeurs',
            builder: (_, __) => const AdminChauffeursScreen(),
          ),
          GoRoute(
            path: '/admin/vehicles',
            builder: (_, __) => const AdminVehiclesScreen(),
          ),
          GoRoute(
            path: '/admin/payments',
            builder: (_, __) => const AdminPaymentsScreen(),
          ),
          GoRoute(
            path: '/admin/invoices',
            builder: (_, __) => const AdminInvoicesScreen(),
          ),
          GoRoute(
            path: '/admin/promo-codes',
            builder: (_, __) => const AdminPromoCodesScreen(),
          ),
        ],
      ),
    ],
  );
});
