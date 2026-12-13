import 'package:blacklabelcs/async_value_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timeago/timeago.dart' as timeago;

import '../../core/theme/app_theme.dart';
import '../../providers/providers.dart';
import '../shared/widgets/bl_components.dart';

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  IconData _iconFor(String type) {
    switch (type) {
      case 'reservation_confirmed':
        return Icons.check_circle_outline_rounded;
      case 'chauffeur_assigned':
        return Icons.person_outline_rounded;
      case 'chauffeur_on_the_way':
        return Icons.directions_car_outlined;
      case 'chauffeur_arrived':
        return Icons.location_on_outlined;
      case 'trip_completed':
        return Icons.flag_outlined;
      case 'payment_received':
        return Icons.payment_outlined;
      default:
        return Icons.notifications_outlined;
    }
  }

  /// Affiche la modale de confirmation puis supprime la notification côté serveur.
  Future<bool> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    String id,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: BLColors.blackCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: BLColors.divider, width: 0.5),
        ),
        title: Text(
          'Supprimer la notification ?',
          style: BLTextStyles.headingSmall.copyWith(
            color: BLColors.textPrimary,
            fontSize: 16,
          ),
        ),
        content: Text(
          'Cette notification sera supprimée définitivement. Cette action est irréversible.',
          style: BLTextStyles.bodySmall.copyWith(
            color: BLColors.textSecondary,
            height: 1.4,
          ),
        ),
        actionsPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 12,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(
              'Annuler',
              style: BLTextStyles.bodyMedium.copyWith(
                color: BLColors.textMuted,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent.shade700,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text(
              'Supprimer',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true) return false;

    try {
      await ref.read(notificationsRepoProvider).delete(id);
      ref.invalidate(notificationsProvider);
      return true;
    } catch (e) {
      if (context.mounted) {
        _showCustomSnackBar(
          context,
          message: 'Impossible de supprimer la notification',
          isError: true,
        );
      }
      return false;
    }
  }

  /// Modale de confirmation pour supprimer TOUTES les notifications.
  Future<void> _confirmDeleteAll(
    BuildContext context,
    WidgetRef ref,
    int count,
  ) async {
    if (count == 0) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: BLColors.blackCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: BLColors.divider, width: 0.5),
        ),
        title: Text(
          'Tout effacer ?',
          style: BLTextStyles.headingSmall.copyWith(
            color: BLColors.textPrimary,
            fontSize: 16,
          ),
        ),
        content: Text(
          'Vous allez supprimer définitivement vos $count notification${count > 1 ? 's' : ''}.',
          style: BLTextStyles.bodySmall.copyWith(
            color: BLColors.textSecondary,
            height: 1.4,
          ),
        ),
        actionsPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 12,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(
              'Annuler',
              style: BLTextStyles.bodyMedium.copyWith(
                color: BLColors.textMuted,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent.shade700,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text(
              'Tout effacer',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await ref.read(notificationsRepoProvider).deleteAll();
      ref.invalidate(notificationsProvider);
      if (context.mounted) {
        _showCustomSnackBar(
          context,
          message: 'Toutes les notifications ont été effacées',
        );
      }
    } catch (e) {
      if (context.mounted) {
        _showCustomSnackBar(
          context,
          message: 'Impossible de vider les notifications',
          isError: true,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notificationsAsync = ref.watch(notificationsProvider);
    final count = notificationsAsync.valueOrNull?.length ?? 0;

    return Scaffold(
      backgroundColor: BLColors.black,
      appBar: BLAppBar(
        title: 'Notifications',
        actions: [
          if (count > 0)
            IconButton(
              icon: const Icon(
                Icons.delete_sweep_rounded,
                color: BLColors.gold,
                size: 22,
              ),
              tooltip: 'Tout effacer',
              onPressed: () => _confirmDeleteAll(context, ref, count),
            ),
        ],
      ),
      body: SafeArea(
        child: notificationsAsync.when(
          data: (list) {
            if (list.isEmpty) {
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: const BoxDecoration(
                        color: BLColors.blackElevated,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.notifications_off_outlined,
                        size: 32,
                        color: BLColors.gold,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Aucune notification',
                      style: BLTextStyles.headingSmall.copyWith(
                        color: BLColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Vos mises à jour de réservation apparaîtront ici.',
                      style: BLTextStyles.bodySmall.copyWith(
                        color: BLColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              itemCount: list.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, i) {
                final n = list[i];
                return Dismissible(
                  key: ValueKey(n.id),
                  direction: DismissDirection.endToStart,
                  background: Container(
                    decoration: BoxDecoration(
                      color: Colors.redAccent.shade700,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 20),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(
                          'Supprimer',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                        ),
                        SizedBox(width: 8),
                        Icon(
                          Icons.delete_outline_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                      ],
                    ),
                  ),
                  confirmDismiss: (_) => _confirmDelete(context, ref, n.id),
                  child: BLCard(
                    goldBorder: !n.isRead,
                    onTap: () async {
                      if (!n.isRead) {
                        await ref
                            .read(notificationsRepoProvider)
                            .markRead(n.id);
                        ref.invalidate(notificationsProvider);
                      }
                    },
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Conteneur d'icône d'état
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: BLColors.blackElevated,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: !n.isRead
                                  ? BLColors.gold.withOpacity(0.5)
                                  : BLColors.divider,
                              width: 0.5,
                            ),
                          ),
                          child: Icon(
                            _iconFor(n.type),
                            color: BLColors.gold,
                            size: 18,
                          ),
                        ),
                        const SizedBox(width: 12),

                        // Contenu de la notification
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      n.title,
                                      style: BLTextStyles.headingSmall.copyWith(
                                        color: BLColors.textPrimary,
                                        fontSize: 13,
                                        fontWeight: !n.isRead
                                            ? FontWeight.w700
                                            : FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  if (!n.isRead)
                                    Container(
                                      width: 6,
                                      height: 6,
                                      margin: const EdgeInsets.only(left: 6),
                                      decoration: const BoxDecoration(
                                        color: BLColors.gold,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                n.body,
                                style: BLTextStyles.bodyMedium.copyWith(
                                  color: BLColors.textSecondary,
                                  fontSize: 12,
                                  height: 1.35,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                timeago.format(n.createdAt),
                                style: BLTextStyles.bodySmall.copyWith(
                                  color: BLColors.textMuted,
                                  fontSize: 10,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
          loading: () => const Center(
            child: CircularProgressIndicator(
              color: BLColors.gold,
              strokeWidth: 2,
            ),
          ),
          error: (e, _) => Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.error_outline_rounded,
                  color: BLColors.gold,
                  size: 36,
                ),
                const SizedBox(height: 10),
                Text(
                  'Impossible de charger les notifications',
                  style: BLTextStyles.bodyMedium.copyWith(
                    color: BLColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Affiche un SnackBar personnalisé
void _showCustomSnackBar(
  BuildContext context, {
  required String message,
  bool isError = false,
}) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(
        message,
        style: TextStyle(
          color: isError ? Colors.white : BLColors.textOnGold,
          fontSize: 13,
        ),
      ),
      backgroundColor: isError ? Colors.red : BLColors.gold,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      duration: const Duration(seconds: 3),
    ),
  );
}
