import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../datasources/api_client.dart';
import '../models/models.dart';
import '../../core/constants/app_constants.dart';

// ─────────────────────────────────────────────
// Auth Repository
// ─────────────────────────────────────────────
class AuthRepository {
  final Dio _dio = ApiClient.instance.dio;
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  Future<AuthResult> register({
    required String email,
    required String password,
    required String fullName,
    String? phone,
    String? role,
    String? licenseNumber,
  }) async {
    final res = await _dio.post(
      '/auth/register',
      data: {
        'email': email,
        'password': password,
        'fullName': fullName,
        if (phone != null) 'phone': phone,
        if (role != null) 'role': role,
        if (licenseNumber != null) 'licenseNumber': licenseNumber,
      },
    );
    final result = AuthResult.fromJson(res.data as Map<String, dynamic>);
    await _persist(result);
    return result;
  }

  Future<AuthResult> login({
    required String email,
    required String password,
  }) async {
    final res = await _dio.post(
      '/auth/login',
      data: {'email': email, 'password': password},
    );
    final result = AuthResult.fromJson(res.data as Map<String, dynamic>);
    await _persist(result);
    return result;
  }

  Future<void> logout() async => _storage.deleteAll();

  Future<UserProfile> updateProfile({String? fullName, String? phone}) async {
    final res = await _dio.patch(
      '/auth/me',
      data: {
        if (fullName != null) 'fullName': fullName,
        if (phone != null) 'phone': phone,
      },
    );
    return UserProfile.fromJson(res.data as Map<String, dynamic>);
  }

  Future<String> uploadAvatar(String filePath) async {
    final formData = FormData.fromMap({
      'photo': await MultipartFile.fromFile(filePath),
    });
    final res = await _dio.post('/auth/me/avatar', data: formData);
    return res.data['avatar_url'] as String;
  }

  Future<UserProfile?> getMe() async {
    try {
      final res = await _dio.get('/auth/me');
      return UserProfile.fromJson(res.data as Map<String, dynamic>);
    } catch (e) {
      print('getMe error: $e');
      return null;
    }
  }

  Future<void> _persist(AuthResult r) async {
    await _storage.write(key: AppConstants.kAccessToken, value: r.accessToken);
    await _storage.write(
      key: AppConstants.kRefreshToken,
      value: r.refreshToken,
    );
    await _storage.write(key: AppConstants.kUserId, value: r.user.id);
    await _storage.write(key: AppConstants.kUserRole, value: r.user.role);
    print('Token saved: ${r.accessToken.substring(0, 10)}...');
  }
}

// ─────────────────────────────────────────────
// Vehicles Repository
// ─────────────────────────────────────────────
class VehiclesRepository {
  final Dio _dio = ApiClient.instance.dio;

  Future<List<VehicleCategory>> getCategories() async {
    final res = await _dio.get('/vehicle-categories');
    final list = res.data as List<dynamic>;
    return list
        .map((e) => VehicleCategory.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}

// ─────────────────────────────────────────────
// Pricing Repository
// ─────────────────────────────────────────────
class PricingRepository {
  final Dio _dio = ApiClient.instance.dio;

  Future<PriceBreakdown> quote({
    required String categoryId,
    required String type,
    double? distanceKm,
    int? hours,
    double? extraStopsKm,
    double? stopRatePerKm,
    bool meetAndGreet = false,
    bool childSeat = false, // <-- Paramètre nommé ajouté
  }) async {
    final res = await _dio.post(
      '/pricing/quote',
      data: {
        'categoryId': categoryId,
        'type': type,
        if (distanceKm != null) 'distanceKm': distanceKm,
        if (hours != null) 'hours': hours,
        if (extraStopsKm != null) 'extraStopsKm': extraStopsKm,
        if (stopRatePerKm != null) 'stopRatePerKm': stopRatePerKm,
        'meetAndGreet': meetAndGreet,
        'childSeat': childSeat, // <-- Transmis au backend
      },
    );
    return PriceBreakdown.fromJson(res.data as Map<String, dynamic>);
  }
}

// ─────────────────────────────────────────────
// Reservations Repository
// ─────────────────────────────────────────────
class ReservationsRepository {
  final Dio _dio = ApiClient.instance.dio;

  Future<Reservation> create(Map<String, dynamic> data) async {
    try {
      final res = await _dio.post('/reservations', data: data);
      return Reservation.fromJson(res.data as Map<String, dynamic>);
    } catch (e) {
      print('Error creating reservation: $e');
      rethrow;
    }
  }

  Future<List<Reservation>> list() async {
    try {
      final res = await _dio.get('/reservations');

      if (res.data == null) {
        print('Reservations response is null');
        return [];
      }

      if (res.data is List) {
        return (res.data as List<dynamic>)
            .map((e) => Reservation.fromJson(e as Map<String, dynamic>))
            .toList();
      } else {
        print('Unexpected response format: ${res.data.runtimeType}');
        return [];
      }
    } on DioException catch (e) {
      print('Dio error fetching reservations:');
      print('  Status: ${e.response?.statusCode}');
      print('  Data: ${e.response?.data}');
      print('  Message: ${e.message}');
      rethrow;
    } catch (e) {
      print('Error fetching reservations: $e');
      rethrow;
    }
  }

  Future<Reservation> getById(String id) async {
    try {
      final res = await _dio.get('/reservations/$id');
      return Reservation.fromJson(res.data as Map<String, dynamic>);
    } catch (e) {
      print('Error fetching reservation $id: $e');
      rethrow;
    }
  }

  Future<Reservation> updateStatus(
    String id,
    String status, {
    String? reason,
  }) async {
    try {
      final res = await _dio.patch(
        '/reservations/$id/status',
        data: {'status': status, if (reason != null) 'cancelledReason': reason},
      );
      return Reservation.fromJson(res.data as Map<String, dynamic>);
    } catch (e) {
      print('Error updating reservation status: $e');
      rethrow;
    }
  }
}

// ─────────────────────────────────────────────
// Tips Repository
// ─────────────────────────────────────────────
class TipsRepository {
  final Dio _dio = ApiClient.instance.dio;

  /// Returns the paid tip for a reservation, or null if none exists yet.
  Future<Tip?> getExisting(String reservationId) async {
  try {
    final res = await _dio.get('/reservations/$reservationId/tip');
    final data = res.data;
    // Le backend renvoie 200 avec un body vide quand il n'y a pas encore de tip
    if (data == null || (data is String && data.isEmpty)) {
      return null;
    }
    return Tip.fromJson(data as Map<String, dynamic>);
  } catch (e) {
    print('Error fetching tip for $reservationId: $e');
    rethrow;
  }
}

  /// Starts a tip: creates a Stripe PaymentIntent server-side and returns
  /// the clientSecret needed to present the Payment Sheet.
  Future<Map<String, dynamic>> createIntent(
    String reservationId,
    double amount,
  ) async {
    try {
      final res = await _dio.post(
        '/reservations/$reservationId/tip',
        data: {'amount': amount},
      );
      return res.data as Map<String, dynamic>;
    } catch (e) {
      print('Error creating tip intent for $reservationId: $e');
      rethrow;
    }
  }
}

// ─────────────────────────────────────────────
// Payments Repository
// ─────────────────────────────────────────────
class PaymentsRepository {
  final Dio _dio = ApiClient.instance.dio;

  Future<Map<String, dynamic>> createIntent(
    String reservationId, {
    String method = 'card',
  }) async {
    final res = await _dio.post(
      '/payments/intent',
      data: {'reservationId': reservationId, 'method': method},
    );
    return res.data as Map<String, dynamic>;
  }
}

// ─────────────────────────────────────────────
// Invoices Repository
// ─────────────────────────────────────────────
class InvoicesRepository {
  final Dio _dio = ApiClient.instance.dio;

  Future<List<Invoice>> list() async {
    final res = await _dio.get('/invoices');
    return (res.data as List<dynamic>)
        .map((e) => Invoice.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<String> getDownloadUrl(String id) async {
    final res = await _dio.get('/invoices/$id/download');
    return (res.data as Map<String, dynamic>)['url'] as String;
  }
}

// ─────────────────────────────────────────────
// Notifications Repository
// ─────────────────────────────────────────────
class NotificationsRepository {
  final Dio _dio = ApiClient.instance.dio;

  Future<List<AppNotification>> list() async {
    final res = await _dio.get('/notifications');
    return (res.data as List<dynamic>)
        .map((e) => AppNotification.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> markRead(String id) async =>
      _dio.patch('/notifications/$id/read');

  Future<void> delete(String id) async =>
      _dio.delete('/notifications/$id');

  Future<void> deleteAll() async =>
      _dio.delete('/notifications');
}

// ─────────────────────────────────────────────
// Admin Repository
// ─────────────────────────────────────────────
class AdminRepository {
  final Dio _dio = ApiClient.instance.dio;

  Future<Map<String, dynamic>> createUser({
    required String email,
    required String password,
    required String fullName,
    String? phone,
    required String role,
    String? licenseNumber,
  }) async {
    final res = await _dio.post(
      '/admin/users',
      data: {
        'email': email,
        'password': password,
        'fullName': fullName,
        if (phone != null) 'phone': phone,
        'role': role,
        if (licenseNumber != null) 'licenseNumber': licenseNumber,
      },
    );
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> getStats() async {
    final res = await _dio.get('/admin/stats');
    return res.data as Map<String, dynamic>;
  }

  Future<List<Map<String, dynamic>>> listCustomers() async {
    final res = await _dio.get('/admin/customers');
    return (res.data as List<dynamic>).cast<Map<String, dynamic>>();
  }

  Future<void> setCustomerActive(String id, bool isActive) async {
    await _dio.patch(
      '/admin/customers/$id/active',
      data: {'isActive': isActive},
    );
  }

  Future<List<Map<String, dynamic>>> listChauffeurs() async {
    final res = await _dio.get('/admin/chauffeurs');
    return (res.data as List<dynamic>).cast<Map<String, dynamic>>();
  }

  Future<void> updateChauffeur(
    String id, {
    String? status,
    String? licenseNumber,
    String? vehicleId,
  }) async {
    await _dio.patch(
      '/admin/chauffeurs/$id',
      data: {
        if (status != null) 'status': status,
        if (licenseNumber != null) 'licenseNumber': licenseNumber,
        if (vehicleId != null) 'vehicleId': vehicleId,
      },
    );
  }

  Future<List<Vehicle>> listVehicles() async {
    final res = await _dio.get('/vehicles');
    return (res.data as List<dynamic>)
        .map((e) => Vehicle.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> createVehicle(Map<String, dynamic> data) async =>
      _dio.post('/vehicles', data: data);

  Future<void> deleteVehicle(String id) async => _dio.delete('/vehicles/$id');

  Future<void> updateCategory(String id, Map<String, dynamic> data) async =>
      _dio.put('/vehicle-categories/$id', data: data);

  Future<List<Reservation>> listAllReservations() async {
    final res = await _dio.get('/reservations');
    return (res.data as List<dynamic>)
        .map((e) => Reservation.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> assignChauffeur(
    String reservationId,
    String chauffeurId, {
    String? vehicleId,
  }) async {
    await _dio.patch(
      '/reservations/$reservationId/assign-chauffeur',
      data: {
        'chauffeurId': chauffeurId,
        if (vehicleId != null) 'vehicleId': vehicleId,
      },
    );
  }

  Future<List<Map<String, dynamic>>> listAllPayments() async {
    final res = await _dio.get('/payments');
    return (res.data as List<dynamic>).cast<Map<String, dynamic>>();
  }

  Future<List<Map<String, dynamic>>> listAllInvoices() async {
    final res = await _dio.get('/invoices');
    return (res.data as List<dynamic>).cast<Map<String, dynamic>>();
  }

  Future<Map<String, dynamic>> getChauffeurEarnings(String chauffeurId) async {
    final res = await _dio.get('/admin/chauffeurs/$chauffeurId/earnings');
    return res.data as Map<String, dynamic>;
  }

  Future<List<Map<String, dynamic>>> listPendingVerifications() async {
    final res = await _dio.get('/admin/chauffeurs/pending-verification');
    return (res.data as List<dynamic>).cast<Map<String, dynamic>>();
  }

  Future<void> verifyChauffeur(
    String id, {
    required String status,
    String? notes,
  }) async {
    await _dio.patch(
      '/admin/chauffeurs/$id/verify',
      data: {
        'status': status, // 'approved' | 'rejected'
        if (notes != null) 'notes': notes,
      },
    );
  }
}

// ─────────────────────────────────────────────
// Chauffeur Repository
// ─────────────────────────────────────────────
class ChauffeurRepository {
  final Dio _dio = ApiClient.instance.dio;

  Future<List<Reservation>> myTrips() async {
    final res = await _dio.get('/reservations');
    return (res.data as List<dynamic>)
        .map((e) => Reservation.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<Reservation> updateStatus(String reservationId, String status) async {
    final res = await _dio.patch(
      '/reservations/$reservationId/status',
      data: {'status': status},
    );
    return Reservation.fromJson(res.data as Map<String, dynamic>);
  }
}

// ─────────────────────────────────────────────
// Locations Repository
// ─────────────────────────────────────────────
class LocationsRepository {
  final Dio _dio = ApiClient.instance.dio;

  Future<List<SavedLocation>> list() async {
    final res = await _dio.get('/locations');
    return (res.data as List<dynamic>)
        .map((e) => SavedLocation.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<SavedLocation> create({
    String? label,
    required String formattedAddress,
    String? placeId,
    required double lat,
    required double lng,
  }) async {
    final res = await _dio.post(
      '/locations',
      data: {
        if (label != null) 'label': label,
        'formattedAddress': formattedAddress,
        if (placeId != null) 'placeId': placeId,
        'lat': lat,
        'lng': lng,
      },
    );
    return SavedLocation.fromJson(res.data as Map<String, dynamic>);
  }

  Future<void> delete(String id) async => _dio.delete('/locations/$id');
}

// ─────────────────────────────────────────────
// Reviews Repository
// ─────────────────────────────────────────────
class ReviewsRepository {
  final Dio _dio = ApiClient.instance.dio;

  Future<Review> create({
    required String reservationId,
    required int rating,
    String? comment,
  }) async {
    final res = await _dio.post(
      '/reviews',
      data: {
        'reservationId': reservationId,
        'rating': rating,
        if (comment != null && comment.isNotEmpty) 'comment': comment,
      },
    );
    return Review.fromJson(res.data as Map<String, dynamic>);
  }

  /// Returns the review already left for this reservation, or null if the
  /// customer hasn't rated the trip yet.
  Future<Review?> getExisting(String reservationId) async {
    try {
      final res = await _dio.get('/reservations/$reservationId/review');
      final data = res.data;
      if (data == null || (data is String && data.isEmpty)) {
        return null;
      }
      return Review.fromJson(data as Map<String, dynamic>);
    } catch (e) {
      print('Error fetching review for $reservationId: $e');
      rethrow;
    }
  }

  Future<List<Review>> listForChauffeur(String chauffeurId) async {
    final res = await _dio.get('/chauffeurs/$chauffeurId/reviews');
    return (res.data as List<dynamic>)
        .map((e) => Review.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<ChauffeurRatingSummary> getSummary(String chauffeurId) async {
    final res = await _dio.get('/chauffeurs/$chauffeurId/reviews/summary');
    return ChauffeurRatingSummary.fromJson(res.data as Map<String, dynamic>);
  }
}

// ─────────────────────────────────────────────
// Promo Repository
// ─────────────────────────────────────────────
class PromoRepository {
  final Dio _dio = ApiClient.instance.dio;

  Future<double> preview({
    required String code,
    required String categoryId,
    required double subtotal,
  }) async {
    final res = await _dio.post(
      '/promo-codes/preview',
      data: {'code': code, 'categoryId': categoryId, 'subtotal': subtotal},
    );
    return ((res.data as Map<String, dynamic>)['discount'] as num).toDouble();
  }

  Future<List<PromoCode>> listAll() async {
    final res = await _dio.get('/promo-codes');
    return (res.data as List<dynamic>)
        .map((e) => PromoCode.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> create(Map<String, dynamic> data) async =>
      _dio.post('/promo-codes', data: data);

  Future<void> setActive(String id, bool isActive) async =>
      _dio.patch('/promo-codes/$id', data: {'isActive': isActive});

  Future<void> delete(String id) async => _dio.delete('/promo-codes/$id');
}

// ─────────────────────────────────────────────
// Recurring Bookings Repository
// ─────────────────────────────────────────────
class RecurringBookingsRepository {
  final Dio _dio = ApiClient.instance.dio;

  Future<List<RecurringBooking>> list() async {
    final res = await _dio.get('/recurring-bookings');
    return (res.data as List<dynamic>)
        .map((e) => RecurringBooking.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<RecurringBooking> create(Map<String, dynamic> data) async {
    final res = await _dio.post('/recurring-bookings', data: data);
    return RecurringBooking.fromJson(res.data as Map<String, dynamic>);
  }

  Future<void> setActive(String id, bool isActive) async =>
      _dio.put('/recurring-bookings/$id', data: {'isActive': isActive});

  Future<void> delete(String id) async =>
      _dio.delete('/recurring-bookings/$id');
}

// ─────────────────────────────────────────────
// Chat Repository
// ─────────────────────────────────────────────
class ChatRepository {
  final Dio _dio = ApiClient.instance.dio;

  Future<List<ChatMessage>> history(String reservationId) async {
    final res = await _dio.get('/chat/reservations/$reservationId/messages');
    return (res.data as List<dynamic>)
        .map((e) => ChatMessage.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<ChatMessage> send(String reservationId, String message) async {
    final res = await _dio.post(
      '/chat/messages',
      data: {'reservationId': reservationId, 'message': message},
    );
    return ChatMessage.fromJson(res.data as Map<String, dynamic>);
  }

  Future<void> markRead(String reservationId) async =>
      _dio.patch('/chat/reservations/$reservationId/read');
}

// ─────────────────────────────────────────────
// Earnings Repository
// ─────────────────────────────────────────────
class EarningsRepository {
  final Dio _dio = ApiClient.instance.dio;

  Future<EarningsSummary> getMine() async {
    final res = await _dio.get('/earnings/me');
    return EarningsSummary.fromJson(res.data as Map<String, dynamic>);
  }
}