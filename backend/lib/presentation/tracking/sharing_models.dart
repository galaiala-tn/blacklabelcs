// lib/data/models/sharing_models.dart
//
// Miroir des DTOs / réponses de sharing.controller.ts, sharing.service.ts
// et sharing.dto.ts. À placer dans lib/data/models/ puis exporter depuis
// lib/data/models/models.dart :
//
//   export 'sharing_models.dart';
//
// `status` est une String brute (ex: 'on_the_way'), comme Reservation.status
// — passez-la directement à BLStatusBadge(status: trip.status).

class TripLocation {
  final double lat;
  final double lng;
  final DateTime at;

  const TripLocation({required this.lat, required this.lng, required this.at});

  factory TripLocation.fromJson(Map<String, dynamic> json) {
    return TripLocation(
      lat: (json['lat'] as num).toDouble(),
      lng: (json['lng'] as num).toDouble(),
      at: DateTime.parse(json['at'] as String),
    );
  }
}

/// Miroir exact du payload de `SharingService.getPublicTrip`
/// (endpoint public `GET /public/track/:token`, pas d'auth).
class PublicTrip {
  final String referenceCode;
  final String status;
  final String pickupAddress;
  final String? destinationAddress;
  final DateTime? scheduledAt;
  final String? categoryName;
  final String? chauffeurFirstName;
  final TripLocation? lastLocation;

  const PublicTrip({
    required this.referenceCode,
    required this.status,
    required this.pickupAddress,
    this.destinationAddress,
    this.scheduledAt,
    this.categoryName,
    this.chauffeurFirstName,
    this.lastLocation,
  });

  factory PublicTrip.fromJson(Map<String, dynamic> json) {
    return PublicTrip(
      referenceCode: json['referenceCode'] as String,
      status: json['status'] as String,
      pickupAddress: json['pickupAddress'] as String,
      destinationAddress: json['destinationAddress'] as String?,
      scheduledAt: json['scheduledAt'] != null ? DateTime.parse(json['scheduledAt'] as String) : null,
      categoryName: json['categoryName'] as String?,
      chauffeurFirstName: json['chauffeurFirstName'] as String?,
      lastLocation: json['lastLocation'] != null
          ? TripLocation.fromJson(json['lastLocation'] as Map<String, dynamic>)
          : null,
    );
  }
}

/// Miroir de la ligne renvoyée par `POST /sharing` (table Supabase
/// `trip_share_tokens`). Ajustez les clés si vos colonnes diffèrent.
class ShareLink {
  final String id;
  final String token;
  final String reservationId;
  final String createdBy;
  final DateTime? createdAt;
  final DateTime? expiresAt;
  final DateTime? revokedAt;

  const ShareLink({
    required this.id,
    required this.token,
    required this.reservationId,
    required this.createdBy,
    this.createdAt,
    this.expiresAt,
    this.revokedAt,
  });

  factory ShareLink.fromJson(Map<String, dynamic> json) {
    return ShareLink(
      id: json['id'] as String,
      token: json['token'] as String,
      reservationId: json['reservation_id'] as String,
      createdBy: json['created_by'] as String,
      createdAt: json['created_at'] != null ? DateTime.parse(json['created_at'] as String) : null,
      expiresAt: json['expires_at'] != null ? DateTime.parse(json['expires_at'] as String) : null,
      revokedAt: json['revoked_at'] != null ? DateTime.parse(json['revoked_at'] as String) : null,
    );
  }
}
