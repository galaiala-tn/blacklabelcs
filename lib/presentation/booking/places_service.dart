import 'dart:convert';
import 'dart:math';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Levée quand une position / adresse est en dehors de la Tunisie.
class OutsideTunisiaException implements Exception {
  final String message;
  const OutsideTunisiaException([this.message = 'Position hors de Tunisie']);

  @override
  String toString() => message;
}

class PlaceSuggestion {
  final String placeId;
  final String description;

  PlaceSuggestion({required this.placeId, required this.description});

  factory PlaceSuggestion.fromJson(Map<String, dynamic> json) =>
      PlaceSuggestion(
        placeId: json['placeId'] as String,
        description: json['description'] as String,
      );
}

class PlaceDetails {
  final String placeId;
  final String formattedAddress;
  final double lat;
  final double lng;

  // Composants détaillés (optionnels selon la précision du résultat)
  final String? streetNumber;
  final String? route;
  final String? neighborhood;
  final String? city;
  final String? governorate;
  final String? postalCode;
  final String? countryCode;

  /// ROOFTOP, RANGE_INTERPOLATED, GEOMETRIC_CENTER, APPROXIMATE
  final String? locationType;

  PlaceDetails({
    required this.placeId,
    required this.formattedAddress,
    required this.lat,
    required this.lng,
    this.streetNumber,
    this.route,
    this.neighborhood,
    this.city,
    this.governorate,
    this.postalCode,
    this.countryCode,
    this.locationType,
  });

  /// Vrai si l'adresse pointe vraiment un bâtiment / une rue précise.
  bool get isPrecise =>
      locationType == 'ROOFTOP' || locationType == 'RANGE_INTERPOLATED';

  /// Adresse exacte reconstruite à partir des composants,
  /// avec repli sur [formattedAddress].
  String get exactAddress {
    bool has(String? s) => s != null && s.isNotEmpty;

    final street = [streetNumber, route].where(has).join(' ');
    final parts = <String>[
      if (street.isNotEmpty) street,
      if (has(neighborhood)) neighborhood!,
      if (has(city)) city!,
      if (has(postalCode)) postalCode!,
      if (has(governorate)) governorate!,
    ];
    return parts.isEmpty ? formattedAddress : parts.join(', ');
  }

  factory PlaceDetails.fromJson(Map<String, dynamic> json) {
    // Le backend peut renvoyer des champs à plat ou les address_components Google.
    final comps = (json['addressComponents'] as List<dynamic>?) ?? const [];

    String? pick(String type, {bool shortName = false}) {
      for (final c in comps) {
        final m = c as Map<String, dynamic>;
        final types =
            (m['types'] as List<dynamic>? ?? const []).cast<String>();
        if (types.contains(type)) {
          return (shortName ? m['short_name'] : m['long_name']) as String?;
        }
      }
      return null;
    }

    return PlaceDetails(
      placeId: json['placeId'] as String,
      formattedAddress: json['formattedAddress'] as String,
      lat: (json['lat'] as num).toDouble(),
      lng: (json['lng'] as num).toDouble(),
      streetNumber: json['streetNumber'] as String? ?? pick('street_number'),
      route: json['route'] as String? ?? pick('route'),
      neighborhood: json['neighborhood'] as String? ??
          pick('sublocality') ??
          pick('neighborhood'),
      city: json['city'] as String? ?? pick('locality'),
      governorate: json['governorate'] as String? ??
          pick('administrative_area_level_1'),
      postalCode: json['postalCode'] as String? ?? pick('postal_code'),
      countryCode:
          json['countryCode'] as String? ?? pick('country', shortName: true),
      locationType: json['locationType'] as String?,
    );
  }
}

/// Calls OUR backend (/maps/autocomplete, /maps/place-details,
/// /maps/reverse-geocode), which itself proxies Google server-side.
/// Never call maps.googleapis.com directly from the app: it's blocked by CORS
/// on Flutter Web and would expose the API key.
class PlacesService {
  static const String _countryCode = 'tn';
  static const String _language = 'fr';

  // Rectangle englobant approximatif de la Tunisie (pré-filtre rapide).
  static const double _minLat = 30.2;
  static const double _maxLat = 37.6;
  static const double _minLng = 7.5;
  static const double _maxLng = 11.7;

  final String _baseUrl;
  String _sessionToken = _newSessionToken();

  PlacesService() : _baseUrl = dotenv.env['API_BASE_URL'] ?? '';

  /// À appeler quand l'utilisateur démarre une nouvelle recherche
  /// (ex: ouverture de SelectLocationScreen).
  void startNewSession() {
    _sessionToken = _newSessionToken();
  }

  /// Vérifie qu'une coordonnée est dans la zone de la Tunisie.
  static bool isInTunisia(double lat, double lng) {
    return lat >= _minLat &&
        lat <= _maxLat &&
        lng >= _minLng &&
        lng <= _maxLng;
  }

  Future<List<PlaceSuggestion>> autocomplete(String input) async {
    if (input.trim().isEmpty) return [];

    final uri =
        Uri.parse('$_baseUrl/maps/autocomplete').replace(queryParameters: {
      'input': input,
      'sessionToken': _sessionToken,
      'country': _countryCode,
      'language': _language,
    });

    final res = await http.get(uri);
    if (res.statusCode != 200) {
      throw Exception('Autocomplete failed (${res.statusCode}): ${res.body}');
    }

    final List<dynamic> data = jsonDecode(res.body) as List<dynamic>;
    return data
        .map((e) => PlaceSuggestion.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<PlaceDetails> getDetails(String placeId) async {
    final uri =
        Uri.parse('$_baseUrl/maps/place-details').replace(queryParameters: {
      'placeId': placeId,
      'sessionToken': _sessionToken,
      'language': _language,
    });

    final res = await http.get(uri);
    if (res.statusCode != 200) {
      throw Exception('Place details failed (${res.statusCode}): ${res.body}');
    }

    final details =
        PlaceDetails.fromJson(jsonDecode(res.body) as Map<String, dynamic>);

    // La session est terminée une fois le lieu résolu.
    startNewSession();

    _ensureInTunisia(details);
    return details;
  }

  Future<PlaceDetails> reverseGeocode(double lat, double lng) async {
    if (!isInTunisia(lat, lng)) {
      throw const OutsideTunisiaException();
    }

    // 1) Résultat précis d'abord (bâtiment / adresse de rue).
    final precise = await _reverseCall(lat, lng, precise: true);
    if (precise != null) {
      _ensureInTunisia(precise);
      return precise;
    }

    // 2) Repli : meilleur résultat disponible.
    final fallback = await _reverseCall(lat, lng, precise: false);
    if (fallback == null) {
      throw Exception('Aucune adresse trouvée pour cette position');
    }
    _ensureInTunisia(fallback);
    return fallback;
  }

  Future<PlaceDetails?> _reverseCall(double lat, double lng,
      {required bool precise}) async {
    final params = <String, String>{
      'lat': lat.toStringAsFixed(7),
      'lng': lng.toStringAsFixed(7),
      'language': _language,
      if (precise) 'resultType': 'street_address|premise|subpremise',
      if (precise) 'locationType': 'ROOFTOP|RANGE_INTERPOLATED',
    };

    final uri = Uri.parse('$_baseUrl/maps/reverse-geocode')
        .replace(queryParameters: params);

    final res = await http.get(uri);
    if (res.statusCode == 404) return null; // ZERO_RESULTS côté backend
    if (res.statusCode != 200) {
      throw Exception(
          'Reverse geocode failed (${res.statusCode}): ${res.body}');
    }

    final body = jsonDecode(res.body);
    if (body == null || (body is Map && body.isEmpty)) return null;
    return PlaceDetails.fromJson(body as Map<String, dynamic>);
  }

  /// Vérifie la Tunisie via le code pays renvoyé (plus fiable que le rectangle).
  void _ensureInTunisia(PlaceDetails d) {
    if (d.countryCode != null) {
      if (d.countryCode != 'TN') {
        throw const OutsideTunisiaException('Adresse hors de Tunisie');
      }
    } else if (!isInTunisia(d.lat, d.lng)) {
      throw const OutsideTunisiaException('Adresse hors de Tunisie');
    }
  }

  static String _newSessionToken() {
    final rand = Random.secure();
    final bytes = List<int>.generate(16, (_) => rand.nextInt(256));
    return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }
}