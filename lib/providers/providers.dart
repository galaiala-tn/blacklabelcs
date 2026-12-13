import 'package:blacklabelcs/async_value_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/models/models.dart';
import '../data/repositories/repositories.dart';
import '../core/constants/app_constants.dart';

// ─────────────────────────────────────────────
// Repository providers (singleton per app lifecycle)
// ─────────────────────────────────────────────
final authRepoProvider = Provider((_) => AuthRepository());
final vehiclesRepoProvider = Provider((_) => VehiclesRepository());
final pricingRepoProvider = Provider((_) => PricingRepository());
final reservationsRepoProvider = Provider((_) => ReservationsRepository());
final paymentsRepoProvider = Provider((_) => PaymentsRepository());
final invoicesRepoProvider = Provider((_) => InvoicesRepository());
final notificationsRepoProvider = Provider((_) => NotificationsRepository());
final adminRepoProvider = Provider((_) => AdminRepository());
final chauffeurRepoProvider = Provider((_) => ChauffeurRepository());
final locationsRepoProvider = Provider((_) => LocationsRepository());
final reviewsRepoProvider = Provider((_) => ReviewsRepository());
final promoRepoProvider = Provider((_) => PromoRepository());
final recurringBookingsRepoProvider = Provider(
  (_) => RecurringBookingsRepository(),
);
final chatRepoProvider = Provider((_) => ChatRepository());
final earningsRepoProvider = Provider((_) => EarningsRepository());
final tipsRepoProvider = Provider((_) => TipsRepository());

// ─────────────────────────────────────────────
// Auth State
// ─────────────────────────────────────────────
class AuthNotifier extends AsyncNotifier<UserProfile?> {
  @override
  Future<UserProfile?> build() async {
    print('🔐 AuthNotifier: Building...');

    try {
      final user = await ref.read(authRepoProvider).getMe();
      if (user != null) {
        print('✅ AuthNotifier: User authenticated: ${user.email}');
        return user;
      }
    } catch (e) {
      print('⚠️ AuthNotifier: Could not get user from API: $e');
    }

    print('⚠️ AuthNotifier: No authenticated user');
    return null;
  }

  Future<bool> login(String email, String password) async {
    print('🔐 AuthNotifier: Login attempt for $email');

    try {
      final authRepo = ref.read(authRepoProvider);
      final result = await authRepo.login(email: email, password: password);

      print('✅ AuthNotifier: Login successful: ${result.user.email}');
      state = AsyncData(result.user);
      return true;
    } catch (e, st) {
      print('❌ AuthNotifier: Login error: $e');
      state = AsyncError(e, st);
      return false;
    }
  }

  Future<bool> register({
    required String email,
    required String password,
    required String fullName,
    String? phone,
    String? role,
    String? licenseNumber,
  }) async {
    print('🔐 AuthNotifier: Register attempt for $email');

    try {
      final authRepo = ref.read(authRepoProvider);
      final result = await authRepo.register(
        email: email,
        password: password,
        fullName: fullName,
        phone: phone,
        role: role,
        licenseNumber: licenseNumber,
      );

      print('✅ AuthNotifier: Registration successful: ${result.user.email}');
      state = AsyncData(result.user);
      return true;
    } catch (e, st) {
      print('❌ AuthNotifier: Register error: $e');
      state = AsyncError(e, st);
      return false;
    }
  }

  Future<void> logout() async {
    print('🔐 AuthNotifier: Logout attempt');

    try {
      await ref.read(authRepoProvider).logout();
    } catch (e) {
      print('⚠️ AuthNotifier: Logout error: $e');
    }

    state = const AsyncData(null);
    print('✅ AuthNotifier: Logout complete');
  }

  Future<bool> updateProfile({String? fullName, String? phone}) async {
    final current = state.valueOrNull;
    if (current == null) return false;
    try {
      final updated = await ref
          .read(authRepoProvider)
          .updateProfile(fullName: fullName, phone: phone);
      state = AsyncData(updated);
      return true;
    } catch (e) {
      print('❌ AuthNotifier: updateProfile error: $e');
      return false;
    }
  }

  Future<bool> updateAvatar(String filePath) async {
    final current = state.valueOrNull;
    if (current == null) return false;
    try {
      final url = await ref.read(authRepoProvider).uploadAvatar(filePath);
      state = AsyncData(current.copyWith(avatarUrl: url));
      return true;
    } catch (e) {
      print('❌ AuthNotifier: updateAvatar error: $e');
      return false;
    }
  }

  bool get isAuthenticated => state.valueOrNull != null;
  String? get userRole => state.valueOrNull?.role;
  String? get userId => state.valueOrNull?.id;
  String? get userEmail => state.valueOrNull?.email;
}

final authProvider = AsyncNotifierProvider<AuthNotifier, UserProfile?>(
  AuthNotifier.new,
);

// ─────────────────────────────────────────────
// Vehicle categories
// ─────────────────────────────────────────────
final categoriesProvider = FutureProvider<List<VehicleCategory>>(
  (ref) => ref.read(vehiclesRepoProvider).getCategories(),
);

// ─────────────────────────────────────────────
// Reservation list (history)
// ─────────────────────────────────────────────
final reservationsProvider = FutureProvider<List<Reservation>>((ref) async {
  final authState = ref.watch(authProvider);
  final user = authState.valueOrNull;

  if (user == null) {
    print('⚠️ reservationsProvider: No user authenticated');
    return [];
  }

  print('✅ reservationsProvider: User authenticated (${user.email})');

  try {
    final reservations = await ref.read(reservationsRepoProvider).list();
    print('✅ reservationsProvider: Found ${reservations.length} reservations');
    return reservations;
  } catch (e) {
    print('❌ reservationsProvider error: $e');
    rethrow;
  }
});

// ─────────────────────────────────────────────
// Single reservation (detail page)
// ─────────────────────────────────────────────
final reservationDetailProvider = FutureProvider.family<Reservation, String>(
  (ref, id) => ref.read(reservationsRepoProvider).getById(id),
);

// ─────────────────────────────────────────────
// Tip for a reservation (null if not tipped yet)
// ─────────────────────────────────────────────
final tipForReservationProvider = FutureProvider.family<Tip?, String>(
  (ref, reservationId) => ref.read(tipsRepoProvider).getExisting(reservationId),
);

// ─────────────────────────────────────────────
// Review for a reservation (null if not rated yet)
// ─────────────────────────────────────────────
final reviewForReservationProvider = FutureProvider.family<Review?, String>(
  (ref, reservationId) =>
      ref.read(reviewsRepoProvider).getExisting(reservationId),
);

class TipNotifier extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<String> startTip(String reservationId, double amount) async {
    state = const AsyncLoading();
    try {
      final result = await ref
          .read(tipsRepoProvider)
          .createIntent(reservationId, amount);
      state = const AsyncData(null);
      return result['clientSecret'] as String;
    } catch (e, st) {
      state = AsyncError(e, st);
      rethrow;
    }
  }

  Future<void> confirmed(String reservationId) async {
    const maxAttempts = 6;
    const delay = Duration(seconds: 1);

    for (var i = 0; i < maxAttempts; i++) {
      ref.invalidate(tipForReservationProvider(reservationId));
      final tip = await ref.read(
        tipForReservationProvider(reservationId).future,
      );
      if (tip != null && tip.paidAt != null) {
        return;
      }
      await Future.delayed(delay);
    }
  }
}

final tipProvider = AsyncNotifierProvider<TipNotifier, void>(TipNotifier.new);

// ─────────────────────────────────────────────
// Invoices
// ─────────────────────────────────────────────
final invoicesProvider = FutureProvider<List<Invoice>>(
  (ref) => ref.read(invoicesRepoProvider).list(),
);

// ─────────────────────────────────────────────
// Notifications
// ─────────────────────────────────────────────
final notificationsProvider = FutureProvider<List<AppNotification>>(
  (ref) => ref.read(notificationsRepoProvider).list(),
);

// ─────────────────────────────────────────────
// Booking flow state
// ─────────────────────────────────────────────
class BookingState {
  final String? categoryId;
  final String? type;
  final String? pickupAddress;
  final double? pickupLat;
  final double? pickupLng;
  final String? destinationAddress;
  final double? destinationLat;
  final double? destinationLng;
  final DateTime? scheduledAt;
  final int bookedHours;
  final bool meetAndGreet;
  final bool childSeat;
  final String? flightNumber;
  final String? trainNumber;
  final String? notesForChauffeur;
  final List<Map<String, dynamic>> stops;
  final PriceBreakdown? priceBreakdown;
  final String? promoCode;
  final double appliedDiscount;

  const BookingState({
    this.categoryId,
    this.type,
    this.pickupAddress,
    this.pickupLat,
    this.pickupLng,
    this.destinationAddress,
    this.destinationLat,
    this.destinationLng,
    this.scheduledAt,
    this.bookedHours = 3,
    this.meetAndGreet = false,
    this.childSeat = false,
    this.flightNumber,
    this.trainNumber,
    this.notesForChauffeur,
    this.stops = const [],
    this.priceBreakdown,
    this.promoCode,
    this.appliedDiscount = 0,
  });

  BookingState copyWith({
    String? categoryId,
    String? type,
    String? pickupAddress,
    double? pickupLat,
    double? pickupLng,
    String? destinationAddress,
    double? destinationLat,
    double? destinationLng,
    DateTime? scheduledAt,
    int? bookedHours,
    bool? meetAndGreet,
    bool? childSeat,
    String? flightNumber,
    String? trainNumber,
    String? notesForChauffeur,
    List<Map<String, dynamic>>? stops,
    PriceBreakdown? priceBreakdown,
    String? promoCode,
    bool clearPromoCode = false,
    double? appliedDiscount,
  }) => BookingState(
    categoryId: categoryId ?? this.categoryId,
    type: type ?? this.type,
    pickupAddress: pickupAddress ?? this.pickupAddress,
    pickupLat: pickupLat ?? this.pickupLat,
    pickupLng: pickupLng ?? this.pickupLng,
    destinationAddress: destinationAddress ?? this.destinationAddress,
    destinationLat: destinationLat ?? this.destinationLat,
    destinationLng: destinationLng ?? this.destinationLng,
    scheduledAt: scheduledAt ?? this.scheduledAt,
    bookedHours: bookedHours ?? this.bookedHours,
    meetAndGreet: meetAndGreet ?? this.meetAndGreet,
    childSeat: childSeat ?? this.childSeat,
    flightNumber: flightNumber ?? this.flightNumber,
    trainNumber: trainNumber ?? this.trainNumber,
    notesForChauffeur: notesForChauffeur ?? this.notesForChauffeur,
    stops: stops ?? this.stops,
    priceBreakdown: priceBreakdown ?? this.priceBreakdown,
    promoCode: clearPromoCode ? null : (promoCode ?? this.promoCode),
    appliedDiscount: clearPromoCode
        ? 0
        : (appliedDiscount ?? this.appliedDiscount),
  );

  Map<String, dynamic> toCreateDto() => {
    'categoryId': categoryId,
    'type': type,
    'scheduledAt': scheduledAt!.toIso8601String(),
    'pickupAddress': pickupAddress,
    'pickupLat': pickupLat,
    'pickupLng': pickupLng,
    if (destinationAddress != null) 'destinationAddress': destinationAddress,
    if (destinationLat != null) 'destinationLat': destinationLat,
    if (destinationLng != null) 'destinationLng': destinationLng,
    if (type == 'hourly_chauffeur') 'bookedHours': bookedHours,
    if (stops.isNotEmpty) 'stops': stops,
    // 'meetAndGreet': meetAndGreet,
    // 'childSeat': childSeat,
    if (flightNumber != null) 'flightNumber': flightNumber,
    if (trainNumber != null) 'trainNumber': trainNumber,
    if (notesForChauffeur != null) 'notesForChauffeur': notesForChauffeur,
    if (promoCode != null) 'promoCode': promoCode,
  };
}

class BookingNotifier extends Notifier<BookingState> {
  @override
  BookingState build() => const BookingState();

  void setCategory(String categoryId) =>
      state = state.copyWith(categoryId: categoryId);
  void setType(String type) => state = state.copyWith(type: type);
  void setMeetAndGreet(bool v) => state = state.copyWith(meetAndGreet: v);
  void setChildSeat(bool v) => state = state.copyWith(childSeat: v);
  void setBookedHours(int h) => state = state.copyWith(bookedHours: h);
  void setScheduledAt(DateTime dt) => state = state.copyWith(scheduledAt: dt);

  void setPickup(String address, double lat, double lng) => state = state
      .copyWith(pickupAddress: address, pickupLat: lat, pickupLng: lng);

  void setDestination(String address, double lat, double lng) =>
      state = state.copyWith(
        destinationAddress: address,
        destinationLat: lat,
        destinationLng: lng,
      );

  void setExtraInfo({String? flight, String? train, String? notes}) =>
      state = state.copyWith(
        flightNumber: flight,
        trainNumber: train,
        notesForChauffeur: notes,
      );

  void addStop(Map<String, dynamic> stop) =>
      state = state.copyWith(stops: [...state.stops, stop]);

  void removeStop(int idx) {
    final updated = [...state.stops]..removeAt(idx);
    state = state.copyWith(stops: updated);
  }

  void setPrice(PriceBreakdown p) => state = state.copyWith(priceBreakdown: p);
  void reset() => state = const BookingState();

  Future<String?> applyPromo(String code) async {
    if (state.categoryId == null) return 'Select a vehicle first';
    try {
      final subtotal = state.priceBreakdown?.subtotal ?? 0;
      final discount = await ref
          .read(promoRepoProvider)
          .preview(
            code: code,
            categoryId: state.categoryId!,
            subtotal: subtotal,
          );
      state = state.copyWith(promoCode: code, appliedDiscount: discount);
      return null;
    } catch (e) {
      return e.toString().replaceFirst('Exception: ', '');
    }
  }

  void clearPromo() => state = state.copyWith(clearPromoCode: true);

  Future<PriceBreakdown?> refreshQuote() async {
    if (state.categoryId == null || state.type == null) return null;
    try {
      final breakdown = await ref
          .read(pricingRepoProvider)
          .quote(
            categoryId: state.categoryId!,
            type: state.type!,
            meetAndGreet: state.meetAndGreet,
            childSeat: state.childSeat,
            hours: state.type == 'hourly_chauffeur' ? state.bookedHours : null,
          );
      state = state.copyWith(priceBreakdown: breakdown);
      return breakdown;
    } catch (_) {
      return null;
    }
  }
}

final bookingProvider = NotifierProvider<BookingNotifier, BookingState>(
  BookingNotifier.new,
);

// ─────────────────────────────────────────────
// Admin providers
// ─────────────────────────────────────────────
final adminStatsProvider = FutureProvider<Map<String, dynamic>>(
  (ref) => ref.read(adminRepoProvider).getStats(),
);

final adminCustomersProvider = FutureProvider<List<Map<String, dynamic>>>(
  (ref) => ref.read(adminRepoProvider).listCustomers(),
);

final adminChauffeursProvider = FutureProvider<List<Map<String, dynamic>>>(
  (ref) => ref.read(adminRepoProvider).listChauffeurs(),
);

final adminPendingVerificationsProvider =
    FutureProvider<List<Map<String, dynamic>>>(
      (ref) => ref.read(adminRepoProvider).listPendingVerifications(),
    );

final adminVehiclesProvider = FutureProvider<List<Vehicle>>(
  (ref) => ref.read(adminRepoProvider).listVehicles(),
);

final adminReservationsProvider = FutureProvider<List<Reservation>>(
  (ref) => ref.read(adminRepoProvider).listAllReservations(),
);

final adminPaymentsProvider = FutureProvider<List<Map<String, dynamic>>>(
  (ref) => ref.read(adminRepoProvider).listAllPayments(),
);

final adminInvoicesProvider = FutureProvider<List<Map<String, dynamic>>>(
  (ref) => ref.read(adminRepoProvider).listAllInvoices(),
);

// ─────────────────────────────────────────────
// Chauffeur providers
// ─────────────────────────────────────────────
final chauffeurTripsProvider = FutureProvider<List<Reservation>>(
  (ref) => ref.read(chauffeurRepoProvider).myTrips(),
);

final chauffeurNewReservationsProvider = FutureProvider<List<Reservation>>((
  ref,
) async {
  final trips = await ref.watch(chauffeurTripsProvider.future);
  final upcoming = trips.where((r) => r.isUpcoming).toList()
    ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
  return upcoming;
});

// ─────────────────────────────────────────────
// Locations (favorite addresses)
// ─────────────────────────────────────────────
final savedLocationsProvider = FutureProvider<List<SavedLocation>>(
  (ref) => ref.read(locationsRepoProvider).list(),
);

// ─────────────────────────────────────────────
// Reviews
// ─────────────────────────────────────────────
final chauffeurReviewsProvider = FutureProvider.family<List<Review>, String>(
  (ref, chauffeurId) =>
      ref.read(reviewsRepoProvider).listForChauffeur(chauffeurId),
);

final chauffeurRatingSummaryProvider =
    FutureProvider.family<ChauffeurRatingSummary, String>(
      (ref, chauffeurId) =>
          ref.read(reviewsRepoProvider).getSummary(chauffeurId),
    );

// ─────────────────────────────────────────────
// Recurring bookings
// ─────────────────────────────────────────────
final recurringBookingsProvider = FutureProvider<List<RecurringBooking>>(
  (ref) => ref.read(recurringBookingsRepoProvider).list(),
);

// ─────────────────────────────────────────────
// Admin: promo codes
// ─────────────────────────────────────────────
final adminPromoCodesProvider = FutureProvider<List<PromoCode>>(
  (ref) => ref.read(promoRepoProvider).listAll(),
);

// ─────────────────────────────────────────────
// Chauffeur earnings
// ─────────────────────────────────────────────
final chauffeurEarningsProvider = FutureProvider<EarningsSummary>(
  (ref) => ref.read(earningsRepoProvider).getMine(),
);

final adminChauffeurEarningsProvider =
    FutureProvider.family<EarningsSummary, String>((ref, chauffeurId) async {
      final dio = ref.read(adminRepoProvider);
      final data = await dio.getChauffeurEarnings(chauffeurId);
      return EarningsSummary.fromJson(data);
    });

// ─────────────────────────────────────────────
// Chat
// ─────────────────────────────────────────────
final chatHistoryProvider = FutureProvider.family<List<ChatMessage>, String>(
  (ref, reservationId) => ref.read(chatRepoProvider).history(reservationId),
);

// ─────────────────────────────────────────────
// Theme mode & locale
// ─────────────────────────────────────────────
class ThemeModeNotifier extends Notifier<ThemeMode> {
  static const _prefsKey = 'bl_theme_mode';

  @override
  ThemeMode build() {
    _load();
    return ThemeMode.dark;
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_prefsKey);
    if (saved == 'light') state = ThemeMode.light;
  }

  Future<void> toggle() async {
    state = state == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _prefsKey,
      state == ThemeMode.light ? 'light' : 'dark',
    );
  }
}

final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);

class LocaleNotifier extends Notifier<Locale> {
  static const _prefsKey = 'bl_locale';

  @override
  Locale build() {
    _load();
    return const Locale('en');
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_prefsKey);
    if (saved != null) state = Locale(saved);
  }

  Future<void> setLocale(String code) async {
    state = Locale(code);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsKey, code);
  }
}

final localeProvider = NotifierProvider<LocaleNotifier, Locale>(
  LocaleNotifier.new,
);

// ─────────────────────────────────────────────
// Auth helper providers
// ─────────────────────────────────────────────
final isAuthenticatedProvider = Provider<bool>((ref) {
  return ref.watch(authProvider).valueOrNull != null;
});

final currentUserRoleProvider = Provider<String?>((ref) {
  return ref.watch(authProvider).valueOrNull?.role;
});

final currentUserIdProvider = Provider<String?>((ref) {
  return ref.watch(authProvider).valueOrNull?.id;
});

final currentUserEmailProvider = Provider<String?>((ref) {
  return ref.watch(authProvider).valueOrNull?.email;
});
