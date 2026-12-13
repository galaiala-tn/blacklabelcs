// À coller dans lib/providers/providers.dart. Nécessite en plus, en haut
// du fichier :
//
//   import 'dart:async';

// ─────────────────────────────────────────────
// Sharing (à ajouter avec les autres repo providers, ex. juste après
// earningsRepoProvider)
// ─────────────────────────────────────────────
import 'dart:async';

import 'package:blacklabelcs/presentation/tracking/sharing_models.dart';
import 'package:blacklabelcs/presentation/tracking/sharing_repository_snippet.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final sharingRepoProvider = Provider((_) => SharingRepository());

/// Trajet public par token — utilisé quand l'app ouvre elle-même un lien
/// partagé (deep link vers /public/track/:token). Se réactualise toutes
/// les 15s, comme le <meta http-equiv="refresh" content="15"> de la page
/// HTML publique côté backend (sharing.controller.ts).
///
/// `.autoDispose` : le provider (et son timer) est détruit dès que
/// l'écran de suivi n'est plus affiché.
final publicTripProvider = FutureProvider.autoDispose
    .family<PublicTrip, String>((ref, token) async {
      final trip = await ref.read(sharingRepoProvider).getPublicTrip(token);

      final timer = Timer(const Duration(seconds: 15), () {
        ref.invalidateSelf();
      });
      ref.onDispose(timer.cancel);

      return trip;
    });
