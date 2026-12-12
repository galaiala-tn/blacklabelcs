class AppConstants {
  AppConstants._();

  // ─── Storage keys ───────────────────────────────
  static const String kAccessToken    = 'access_token';
  static const String kRefreshToken   = 'refresh_token';
  static const String kUserId         = 'user_id';
  static const String kUserRole       = 'user_role';
  static const String kFcmToken       = 'fcm_token';

  // ─── Reservation types ──────────────────────────
  static const String kOneWayTransfer   = 'one_way_transfer';
  static const String kHourlyChauffeur  = 'hourly_chauffeur';

  // ─── Vehicle category codes ─────────────────────
  static const String kBusiness    = 'business';
  static const String kBusinessVan = 'business_van';
  static const String kFirstClass  = 'first_class';

  // ─── Map styles ─────────────────────────────────
  // Dark map style for the black & gold theme
  static const String kMapStyleDark = '''
[
  {"elementType":"geometry","stylers":[{"color":"#0b0b0b"}]},
  {"elementType":"labels.text.fill","stylers":[{"color":"#aaaaaa"}]},
  {"elementType":"labels.text.stroke","stylers":[{"color":"#0b0b0b"}]},
  {"featureType":"road","elementType":"geometry","stylers":[{"color":"#1a1a1a"}]},
  {"featureType":"road","elementType":"geometry.stroke","stylers":[{"color":"#2a2a2a"}]},
  {"featureType":"water","elementType":"geometry","stylers":[{"color":"#060606"}]},
  {"featureType":"poi","stylers":[{"visibility":"off"}]},
  {"featureType":"transit","stylers":[{"visibility":"off"}]},
  {"featureType":"road.highway","elementType":"geometry","stylers":[{"color":"#D4AF37","lightness":-60}]}
]
''';

  // ─── Misc ───────────────────────────────────────
  static const int kLocationUpdateIntervalSeconds = 4;
  static const double kDefaultMapZoom = 14.5;
  static const double kDriverArrivedRadius = 200; // metres
}
