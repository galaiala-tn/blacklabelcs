// À coller dans lib/data/repositories/repositories.dart (mêmes imports que
// le reste du fichier : Dio, ApiClient, models.dart déjà importés en haut).

// ─────────────────────────────────────────────
// Sharing Repository — liens de suivi de trajet en direct qu'un client
// peut envoyer à quelqu'un qui n'a pas l'app. Miroir de
// sharing.controller.ts / sharing.service.ts.
// ─────────────────────────────────────────────
import 'package:blacklabelcs/data/datasources/api_client.dart';
import 'package:blacklabelcs/presentation/tracking/sharing_models.dart';
import 'package:dio/dio.dart';

class SharingRepository {
  final Dio _dio = ApiClient.instance.dio;

  /// POST /sharing (auth requise) — crée un lien de partage pour [reservationId].
  /// Le backend vérifie que la réservation appartient à l'utilisateur et
  /// qu'elle n'est ni 'completed' ni 'cancelled' (403 / 400 sinon).
  Future<ShareLink> createLink(String reservationId) async {
    try {
      final res = await _dio.post(
        '/sharing',
        data: {'reservationId': reservationId},
      );
      return ShareLink.fromJson(res.data as Map<String, dynamic>);
    } on DioException catch (e) {
      print('Error creating share link: ${e.response?.data ?? e.message}');
      rethrow;
    }
  }

  /// DELETE /sharing/:id (auth requise) — révoque un lien appartenant à
  /// l'utilisateur courant. 404 si le lien n'existe pas / n'est pas à lui.
  Future<void> revoke(String shareLinkId) async {
    try {
      await _dio.delete('/sharing/$shareLinkId');
    } on DioException catch (e) {
      print('Error revoking share link: ${e.response?.data ?? e.message}');
      rethrow;
    }
  }

  /// GET /public/track/:token (SANS auth) — utilisé quand l'app ouvre
  /// elle-même un lien partagé (deep link), miroir de
  /// SharingController.getJson.
  Future<PublicTrip> getPublicTrip(String token) async {
    try {
      final res = await _dio.get('/public/track/$token');
      return PublicTrip.fromJson(res.data as Map<String, dynamic>);
    } on DioException catch (e) {
      print('Error fetching public trip: ${e.response?.data ?? e.message}');
      rethrow;
    }
  }

  /// Construit la même URL que la page HTML publique rendue côté backend
  /// (sharing.controller.ts `getHtml`). Utilise ApiClient.instance.dio.options.baseUrl,
  /// donc suppose que SharingController est servi sous le même préfixe REST
  /// que le reste de l'API (ex: /api/v1) — contrairement au namespace
  /// socket.io `/tracking`, qui lui tourne à la racine du serveur HTTP
  /// (cf. TrackingScreen._connectSocket, qui retire '/api/v1' pour ça).
  String publicViewUrl(String token) {
    final base = _dio.options.baseUrl.replaceAll(RegExp(r'/+$'), '');
    return '$base/public/track/$token/view';
  }
}
