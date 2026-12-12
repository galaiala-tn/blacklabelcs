// ─────────────────────────────────────────────────────────────────────────────
// BlackLabel Data Models
// Each model maps to a Supabase table or API response.
// Using manual fromJson/toJson to avoid build_runner overhead for the
// initial scaffold — swap to json_serializable annotation + codegen if preferred.
// ─────────────────────────────────────────────────────────────────────────────

// ─── Saved Location (favorite address) ────────────────────────────────────────
class SavedLocation {
  final String id;
  final String? label;
  final String formattedAddress;
  final double lat;
  final double lng;

  const SavedLocation({
    required this.id, this.label, required this.formattedAddress,
    required this.lat, required this.lng,
  });

  factory SavedLocation.fromJson(Map<String, dynamic> j) => SavedLocation(
    id: j['id'] as String,
    label: j['label'] as String?,
    formattedAddress: j['formatted_address'] as String,
    lat: (j['lat'] as num).toDouble(),
    lng: (j['lng'] as num).toDouble(),
  );
}

// ─── Vehicle (physical car, not category) ─────────────────────────────────────
class Vehicle {
  final String id;
  final String categoryId;
  final String? chauffeurId;
  final String make;
  final String model;
  final int? year;
  final String? color;
  final String plateNumber;
  final String? photoUrl;
  final String? categoryDisplayName;

  const Vehicle({
    required this.id, required this.categoryId, this.chauffeurId,
    required this.make, required this.model, this.year, this.color,
    required this.plateNumber, this.photoUrl, this.categoryDisplayName,
  });

  factory Vehicle.fromJson(Map<String, dynamic> j) => Vehicle(
    id: j['id'] as String,
    categoryId: j['category_id'] as String,
    chauffeurId: j['chauffeur_id'] as String?,
    make: j['make'] as String,
    model: j['model'] as String,
    year: j['year'] as int?,
    color: j['color'] as String?,
    plateNumber: j['plate_number'] as String,
    photoUrl: j['photo_url'] as String?,
    categoryDisplayName: (j['vehicle_categories'] as Map<String, dynamic>?)?['display_name'] as String?,
  );
}

// ─── Review ───────────────────────────────────────────────────────────────────
class Review {
  final String id;
  final String reservationId;
  final String customerId;
  final String chauffeurId;
  final int rating;
  final String? comment;
  final DateTime createdAt;
  final String? customerName;

  const Review({
    required this.id, required this.reservationId, required this.customerId,
    required this.chauffeurId, required this.rating, this.comment,
    required this.createdAt, this.customerName,
  });

  factory Review.fromJson(Map<String, dynamic> j) => Review(
    id: j['id'] as String,
    reservationId: j['reservation_id'] as String,
    customerId: j['customer_id'] as String,
    chauffeurId: j['chauffeur_id'] as String,
    rating: j['rating'] as int,
    comment: j['comment'] as String?,
    createdAt: DateTime.parse(j['created_at'] as String),
    customerName: (j['customers'] as Map<String, dynamic>?)?['profiles']?['full_name'] as String?,
  );
}

class ChauffeurRatingSummary {
  final double ratingAvg;
  final int totalReviews;
  const ChauffeurRatingSummary({required this.ratingAvg, required this.totalReviews});

  factory ChauffeurRatingSummary.fromJson(Map<String, dynamic> j) => ChauffeurRatingSummary(
    ratingAvg: (j['ratingAvg'] as num).toDouble(),
    totalReviews: j['totalReviews'] as int,
  );
}

// ─── Promo Code ───────────────────────────────────────────────────────────────
class PromoCode {
  final String id;
  final String code;
  final String? description;
  final String discountType; // 'percent' | 'flat'
  final double discountValue;
  final bool isActive;
  final DateTime? validUntil;

  const PromoCode({
    required this.id, required this.code, this.description,
    required this.discountType, required this.discountValue,
    required this.isActive, this.validUntil,
  });

  factory PromoCode.fromJson(Map<String, dynamic> j) => PromoCode(
    id: j['id'] as String,
    code: j['code'] as String,
    description: j['description'] as String?,
    discountType: j['discount_type'] as String,
    discountValue: (j['discount_value'] as num).toDouble(),
    isActive: j['is_active'] as bool? ?? true,
    validUntil: j['valid_until'] != null ? DateTime.parse(j['valid_until'] as String) : null,
  );
}

// ─── Recurring Booking ──────────────────────────────────────────────────────────
class RecurringBooking {
  final String id;
  final String categoryId;
  final String type;
  final String pickupAddress;
  final double pickupLat;
  final double pickupLng;
  final String? destinationAddress;
  final double? destinationLat;
  final double? destinationLng;
  final int? bookedHours;
  final List<String> daysOfWeek;
  final String timeOfDay; // "HH:mm"
  final bool meetAndGreet;
  final String? notesForChauffeur;
  final DateTime startsOn;
  final DateTime? endsOn;
  final bool isActive;
  final String? categoryDisplayName;

  const RecurringBooking({
    required this.id, required this.categoryId, required this.type,
    required this.pickupAddress, required this.pickupLat, required this.pickupLng,
    this.destinationAddress, this.destinationLat, this.destinationLng,
    this.bookedHours, required this.daysOfWeek, required this.timeOfDay,
    this.meetAndGreet = false, this.notesForChauffeur,
    required this.startsOn, this.endsOn, this.isActive = true,
    this.categoryDisplayName,
  });

  factory RecurringBooking.fromJson(Map<String, dynamic> j) => RecurringBooking(
    id: j['id'] as String,
    categoryId: j['category_id'] as String,
    type: j['type'] as String,
    pickupAddress: j['pickup_address'] as String,
    pickupLat: (j['pickup_lat'] as num).toDouble(),
    pickupLng: (j['pickup_lng'] as num).toDouble(),
    destinationAddress: j['destination_address'] as String?,
    destinationLat: (j['destination_lat'] as num?)?.toDouble(),
    destinationLng: (j['destination_lng'] as num?)?.toDouble(),
    bookedHours: j['booked_hours'] as int?,
    daysOfWeek: (j['days_of_week'] as List<dynamic>).cast<String>(),
    timeOfDay: (j['time_of_day'] as String).substring(0, 5),
    meetAndGreet: j['meet_and_greet'] as bool? ?? false,
    notesForChauffeur: j['notes_for_chauffeur'] as String?,
    startsOn: DateTime.parse(j['starts_on'] as String),
    endsOn: j['ends_on'] != null ? DateTime.parse(j['ends_on'] as String) : null,
    isActive: j['is_active'] as bool? ?? true,
    categoryDisplayName: (j['vehicle_categories'] as Map<String, dynamic>?)?['display_name'] as String?,
  );
}

// ─── Chat Message ─────────────────────────────────────────────────────────────
class ChatMessage {
  final String id;
  final String reservationId;
  final String senderId;
  final String message;
  final DateTime? readAt;
  final DateTime createdAt;

  const ChatMessage({
    required this.id, required this.reservationId, required this.senderId,
    required this.message, this.readAt, required this.createdAt,
  });

  factory ChatMessage.fromJson(Map<String, dynamic> j) => ChatMessage(
    id: j['id'] as String,
    reservationId: j['reservation_id'] as String,
    senderId: j['sender_id'] as String,
    message: j['message'] as String,
    readAt: j['read_at'] != null ? DateTime.parse(j['read_at'] as String) : null,
    createdAt: DateTime.parse(j['created_at'] as String),
  );
}

// ─── Chauffeur Earnings ────────────────────────────────────────────────────────
class EarningsSummary {
  final double totalEarnings;
  final double totalTips;
  final int totalTrips;
  final List<EarningsTrip> trips;

  const EarningsSummary({
    required this.totalEarnings, required this.totalTips,
    required this.totalTrips, required this.trips,
  });

  factory EarningsSummary.fromJson(Map<String, dynamic> j) => EarningsSummary(
    totalEarnings: (j['totalEarnings'] as num).toDouble(),
    totalTips: (j['totalTips'] as num?)?.toDouble() ?? 0,
    totalTrips: j['totalTrips'] as int,
    trips: (j['trips'] as List<dynamic>)
        .map((e) => EarningsTrip.fromJson(e as Map<String, dynamic>))
        .toList(),
  );
}

class EarningsTrip {
  final String reservationId;
  final double totalPrice;
  final double chauffeurEarning;
  final double tipAmount;
  final DateTime? completedAt;
  final String? customerName;

  const EarningsTrip({
    required this.reservationId, required this.totalPrice,
    required this.chauffeurEarning, this.tipAmount = 0, this.completedAt,
    this.customerName,
  });

  factory EarningsTrip.fromJson(Map<String, dynamic> j) => EarningsTrip(
    reservationId: j['reservation_id'] as String,
    totalPrice: (j['total_price'] as num).toDouble(),
    chauffeurEarning: (j['chauffeur_earning'] as num).toDouble(),
    tipAmount: (j['tip_amount'] as num?)?.toDouble() ?? 0,
    completedAt: j['completed_at'] != null ? DateTime.parse(j['completed_at'] as String) : null,
    // Backend can send either a flat 'customer_name' or a joined
    // reservations -> customers -> profiles -> full_name shape (same
    // pattern already used by Review.customerName below).
    customerName: (j['customer_name'] as String?) ??
        (j['reservations'] as Map<String, dynamic>?)?['customers']
            ?['profiles']?['full_name'] as String?,
  );

  /// What the chauffeur actually pocketed for this trip: ride share + tip.
  double get totalReceived => chauffeurEarning + tipAmount;
}

// ─── User / Profile ──────────────────────────────────────────────────────────
class UserProfile {
  final String id;
  final String role;     // 'customer' | 'admin' | 'chauffeur'
  final String fullName;
  final String email;
  final String? phone;
  final String? avatarUrl;
  final bool isActive;
  final DateTime createdAt;

  const UserProfile({
    required this.id, required this.role, required this.fullName,
    required this.email, this.phone, this.avatarUrl,
    this.isActive = true, required this.createdAt,
  });

  factory UserProfile.fromJson(Map<String, dynamic> j) => UserProfile(
    id: j['id'] as String,
    role: j['role'] as String,
    fullName: j['full_name'] as String,
    email: j['email'] as String,
    phone: j['phone'] as String?,
    avatarUrl: j['avatar_url'] as String?,
    isActive: j['is_active'] as bool? ?? true,
    createdAt: DateTime.parse(j['created_at'] as String),
  );

  bool get isCustomer  => role == 'customer';
  bool get isAdmin     => role == 'admin';
  bool get isChauffeur => role == 'chauffeur';

  UserProfile copyWith({String? fullName, String? phone, String? avatarUrl}) => UserProfile(
    id: id, role: role, fullName: fullName ?? this.fullName, email: email,
    phone: phone ?? this.phone,
    avatarUrl: avatarUrl ?? this.avatarUrl,
    isActive: isActive, createdAt: createdAt,
  );
}

// ─── Auth ─────────────────────────────────────────────────────────────────────
class AuthResult {
  final String accessToken;
  final String refreshToken;
  final UserProfile user;

  const AuthResult({
    required this.accessToken, required this.refreshToken, required this.user,
  });

  factory AuthResult.fromJson(Map<String, dynamic> j) => AuthResult(
    accessToken:  j['accessToken'] as String,
    refreshToken: j['refreshToken'] as String,
    user: UserProfile.fromJson(j['user'] as Map<String, dynamic>),
  );
}

// ─── Vehicle Category ─────────────────────────────────────────────────────────
class VehicleCategory {
  final String id;
  final String code;
  final String displayName;
  final String? description;
  final String? imageUrl;
  final int passengerCapacity;
  final int luggageCapacity;
  final double minPriceOneWay;
  final double hourlyRate;
  final int minHours;
  final double stopRateMinPerKm;
  final double stopRateMaxPerKm;

  const VehicleCategory({
    required this.id, required this.code, required this.displayName,
    this.description, this.imageUrl,
    required this.passengerCapacity, required this.luggageCapacity,
    required this.minPriceOneWay, required this.hourlyRate,
    required this.minHours, required this.stopRateMinPerKm,
    required this.stopRateMaxPerKm,
  });

  factory VehicleCategory.fromJson(Map<String, dynamic> j) => VehicleCategory(
  id: j['id'] as String? ?? '',
  code: j['code'] as String,
  displayName: j['display_name'] as String,
  description: j['description'] as String?,
  imageUrl: j['image_url'] as String?,
  passengerCapacity: j['passenger_capacity'] as int? ?? 4,
  luggageCapacity: j['luggage_capacity'] as int? ?? 2,
  minPriceOneWay: (j['min_price_one_way'] as num?)?.toDouble() ?? 0,
  hourlyRate: (j['hourly_rate'] as num?)?.toDouble() ?? 0,
  minHours: j['min_hours'] as int? ?? 3,
  stopRateMinPerKm: (j['stop_rate_min_per_km'] as num?)?.toDouble() ?? 0,
  stopRateMaxPerKm: (j['stop_rate_max_per_km'] as num?)?.toDouble() ?? 0,
);
}

// ─── Price Breakdown ──────────────────────────────────────────────────────────
class PriceBreakdown {
  final double basePrice;
  final double stopsPrice;
  final double optionsPrice;
  final double subtotal;
  final double taxMultiplier;
  final double totalPrice;

  const PriceBreakdown({
    required this.basePrice, required this.stopsPrice,
    required this.optionsPrice, required this.subtotal,
    required this.taxMultiplier, required this.totalPrice,
  });

  factory PriceBreakdown.fromJson(Map<String, dynamic> j) => PriceBreakdown(
    basePrice:     (j['basePrice'] as num).toDouble(),
    stopsPrice:    (j['stopsPrice'] as num).toDouble(),
    optionsPrice:  (j['optionsPrice'] as num).toDouble(),
    subtotal:      (j['subtotal'] as num).toDouble(),
    taxMultiplier: (j['taxMultiplier'] as num).toDouble(),
    totalPrice:    (j['totalPrice'] as num).toDouble(),
  );
}

// ─── Stop ─────────────────────────────────────────────────────────────────────
class ReservationStop {
  final String? id;
  final int orderIndex;
  final String address;
  final double lat;
  final double lng;

  const ReservationStop({
    this.id, required this.orderIndex, required this.address,
    required this.lat, required this.lng,
  });

  factory ReservationStop.fromJson(Map<String, dynamic> j) => ReservationStop(
    id: j['id'] as String?,
    orderIndex: j['order_index'] as int,
    address: j['address'] as String,
    lat: (j['lat'] as num).toDouble(),
    lng: (j['lng'] as num).toDouble(),
  );

  Map<String, dynamic> toJson() => {
    'address': address, 'lat': lat, 'lng': lng,
  };
}

// ─── Reservation ──────────────────────────────────────────────────────────────
class Reservation {
  final String id;
  final String referenceCode;
  final String customerId;
  final String? chauffeurId;
  final String? vehicleId;
  final String categoryId;
  final String type;    // 'one_way_transfer' | 'hourly_chauffeur'
  final String status;
  final String pickupAddress;
  final double pickupLat;
  final double pickupLng;
  final String? destinationAddress;
  final double? destinationLat;
  final double? destinationLng;
  final DateTime scheduledAt;
  final double? distanceKm;
  final int? durationMinutes;
  final int? bookedHours;
  final String? flightNumber;
  final String? trainNumber;
  final String? notesForChauffeur;
  final bool meetAndGreet;
  final bool childSeat; // <-- 1. Champ ajouté
  final double basePrice;
  final double stopsPrice;
  final double optionsPrice;
  final double subtotal;
  final double taxMultiplierApplied;
  final double totalPrice;
  final double discountAmount;
  final List<ReservationStop> stops;
  final VehicleCategory? category;
  final String? customerName;
  final String? customerPhone;
  final String? customerAvatarUrl;
  final String? chauffeurName;
  final String? chauffeurPhone;
  final String? chauffeurAvatarUrl;
  final String? vehicleMake;
  final String? vehicleModel;
  final String? vehicleColor;
  final String? vehiclePlateNumber;
  final String? vehiclePhotoUrl;
  final DateTime createdAt;

  const Reservation({
    required this.id, required this.referenceCode,
    required this.customerId, this.chauffeurId, this.vehicleId,
    required this.categoryId, required this.type, required this.status,
    required this.pickupAddress, required this.pickupLat, required this.pickupLng,
    this.destinationAddress, this.destinationLat, this.destinationLng,
    required this.scheduledAt, this.distanceKm, this.durationMinutes,
    this.bookedHours, this.flightNumber, this.trainNumber,
    this.notesForChauffeur, this.meetAndGreet = false,
    this.childSeat = false, // <-- 2. Paramètre optionnel avec valeur par défaut
    required this.basePrice, required this.stopsPrice,
    required this.optionsPrice, required this.subtotal,
    required this.taxMultiplierApplied, required this.totalPrice,
    this.discountAmount = 0,
    this.stops = const [], this.category, required this.createdAt,
    this.customerName, this.customerPhone, this.customerAvatarUrl,
    this.chauffeurName, this.chauffeurPhone, this.chauffeurAvatarUrl,
    this.vehicleMake, this.vehicleModel, this.vehicleColor,
    this.vehiclePlateNumber, this.vehiclePhotoUrl,
  });

  factory Reservation.fromJson(Map<String, dynamic> j) => Reservation(
    id: j['id'] as String,
    referenceCode: j['reference_code'] as String,
    customerId: j['customer_id'] as String,
    chauffeurId: j['chauffeur_id'] as String?,
    vehicleId: j['vehicle_id'] as String?,
    categoryId: j['category_id'] as String,
    type: j['type'] as String,
    status: j['status'] as String,
    pickupAddress: j['pickup_address'] as String,
    pickupLat: (j['pickup_lat'] as num).toDouble(),
    pickupLng: (j['pickup_lng'] as num).toDouble(),
    destinationAddress: j['destination_address'] as String?,
    destinationLat: (j['destination_lat'] as num?)?.toDouble(),
    destinationLng: (j['destination_lng'] as num?)?.toDouble(),
    scheduledAt: DateTime.parse(j['scheduled_at'] as String),
    distanceKm: (j['distance_km'] as num?)?.toDouble(),
    durationMinutes: j['duration_minutes'] as int?,
    bookedHours: j['booked_hours'] as int?,
    flightNumber: j['flight_number'] as String?,
    trainNumber: j['train_number'] as String?,
    notesForChauffeur: j['notes_for_chauffeur'] as String?,
    meetAndGreet: j['meet_and_greet'] as bool? ?? false,
    childSeat: j['child_seat'] as bool? ?? false, // <-- 3. Parsing du champ Supabase / JSON
    basePrice: (j['base_price'] as num).toDouble(),
    stopsPrice: (j['stops_price'] as num).toDouble(),
    optionsPrice: (j['options_price'] as num).toDouble(),
    subtotal: (j['subtotal'] as num).toDouble(),
    taxMultiplierApplied: (j['tax_multiplier_applied'] as num).toDouble(),
    totalPrice: (j['total_price'] as num).toDouble(),
    discountAmount: (j['discount_amount'] as num?)?.toDouble() ?? 0,
    stops: (j['reservation_stops'] as List<dynamic>? ?? [])
        .map((s) => ReservationStop.fromJson(s as Map<String, dynamic>))
        .toList(),
    category: j['vehicle_categories'] != null
        ? VehicleCategory.fromJson(j['vehicle_categories'] as Map<String, dynamic>)
        : null,
    createdAt: DateTime.parse(j['created_at'] as String),
    customerName: ((j['customers'] as Map<String, dynamic>?)?['profiles']
        as Map<String, dynamic>?)?['full_name'] as String?,
    customerPhone: ((j['customers'] as Map<String, dynamic>?)?['profiles']
        as Map<String, dynamic>?)?['phone'] as String?,
    customerAvatarUrl: ((j['customers'] as Map<String, dynamic>?)?['profiles']
        as Map<String, dynamic>?)?['avatar_url'] as String?,
    chauffeurName: ((j['chauffeurs'] as Map<String, dynamic>?)?['profiles']
        as Map<String, dynamic>?)?['full_name'] as String?,
    chauffeurPhone: ((j['chauffeurs'] as Map<String, dynamic>?)?['profiles']
        as Map<String, dynamic>?)?['phone'] as String?,
    chauffeurAvatarUrl: ((j['chauffeurs'] as Map<String, dynamic>?)?['profiles']
        as Map<String, dynamic>?)?['avatar_url'] as String?,
    vehicleMake: (j['vehicles'] as Map<String, dynamic>?)?['make'] as String?,
    vehicleModel: (j['vehicles'] as Map<String, dynamic>?)?['model'] as String?,
    vehicleColor: (j['vehicles'] as Map<String, dynamic>?)?['color'] as String?,
    vehiclePlateNumber: (j['vehicles'] as Map<String, dynamic>?)?['plate_number'] as String?,
    vehiclePhotoUrl: (j['vehicles'] as Map<String, dynamic>?)?['photo_url'] as String?,
  );

  bool get isActive => ['confirmed', 'chauffeur_assigned', 'on_the_way', 'arrived', 'in_progress']
      .contains(status);
  bool get isCompleted => status == 'completed';
  bool get isCancelled => status == 'cancelled';

  bool get isUpcoming => !isCompleted && !isCancelled;
}

// ─── Tip ──────────────────────────────────────────────────────────────────────
class Tip {
  final String id;
  final String reservationId;
  final double amount;
  final String status; // 'pending' | 'paid' | 'failed'
  final DateTime? paidAt;

  const Tip({
    required this.id, required this.reservationId, required this.amount,
    required this.status, this.paidAt,
  });

  factory Tip.fromJson(Map<String, dynamic> j) => Tip(
    id: j['id'] as String,
    reservationId: j['reservation_id'] as String,
    amount: (j['amount'] as num).toDouble(),
    status: j['status'] as String,
    paidAt: j['paid_at'] != null ? DateTime.parse(j['paid_at'] as String) : null,
  );
}

// ─── Invoice ──────────────────────────────────────────────────────────────────
class Invoice {
  final String id;
  final String reservationId;
  final String? paymentId;
  final String customerId;
  final String invoiceNumber;
  final String status;
  final double subtotal;
  final double taxAmount;
  final double totalAmount;
  final String currency;
  final String? pdfUrl;
  final DateTime issuedAt;

  const Invoice({
    required this.id, required this.reservationId, this.paymentId,
    required this.customerId, required this.invoiceNumber, required this.status,
    required this.subtotal, required this.taxAmount, required this.totalAmount,
    required this.currency, this.pdfUrl, required this.issuedAt,
  });

  factory Invoice.fromJson(Map<String, dynamic> j) => Invoice(
    id: j['id'] as String,
    reservationId: j['reservation_id'] as String,
    paymentId: j['payment_id'] as String?,
    customerId: j['customer_id'] as String,
    invoiceNumber: j['invoice_number'] as String,
    status: j['status'] as String,
    subtotal: (j['subtotal'] as num).toDouble(),
    taxAmount: (j['tax_amount'] as num).toDouble(),
    totalAmount: (j['total_amount'] as num).toDouble(),
    currency: j['currency'] as String? ?? 'USD',
    pdfUrl: j['pdf_url'] as String?,
    issuedAt: DateTime.parse(j['issued_at'] as String),
  );
}

// ─── Notification ─────────────────────────────────────────────────────────────
class AppNotification {
  final String id;
  final String userId;
  final String? reservationId;
  final String type;
  final String title;
  final String body;
  final bool isRead;
  final DateTime createdAt;

  const AppNotification({
    required this.id, required this.userId, this.reservationId,
    required this.type, required this.title, required this.body,
    required this.isRead, required this.createdAt,
  });

  factory AppNotification.fromJson(Map<String, dynamic> j) => AppNotification(
    id: j['id'] as String,
    userId: j['user_id'] as String,
    reservationId: j['reservation_id'] as String?,
    type: j['type'] as String,
    title: j['title'] as String,
    body: j['body'] as String,
    isRead: j['is_read'] as bool? ?? false,
    createdAt: DateTime.parse(j['created_at'] as String),
  );
}

// ─── Location Tracking ────────────────────────────────────────────────────────
class DriverLocation {
  final String reservationId;
  final double lat;
  final double lng;
  final double? heading;
  final double? speedKmh;
  final DateTime at;

  const DriverLocation({
    required this.reservationId, required this.lat, required this.lng,
    this.heading, this.speedKmh, required this.at,
  });

  factory DriverLocation.fromJson(Map<String, dynamic> j) => DriverLocation(
    reservationId: j['reservationId'] as String,
    lat: (j['lat'] as num).toDouble(),
    lng: (j['lng'] as num).toDouble(),
    heading: (j['heading'] as num?)?.toDouble(),
    speedKmh: (j['speedKmh'] as num?)?.toDouble(),
    at: DateTime.parse(j['at'] as String),
  );
}