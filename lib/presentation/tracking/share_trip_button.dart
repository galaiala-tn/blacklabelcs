import 'dart:ui';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/theme/app_theme.dart';
import 'providers_snippet.dart';
import 'sharing_models.dart';

/// Méthode globale pour traiter la création du lien et l'ouverture du sheet
Future<void> _createLinkAndShowSheet(
  BuildContext context,
  WidgetRef ref,
  String reservationId,
) async {
  try {
    final repo = ref.read(sharingRepoProvider);
    final link = await repo.createLink(reservationId);
    final url = repo.publicViewUrl(link.token);

    if (!context.mounted) return;
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ShareLinkSheet(link: link, viewUrl: url),
    );
  } on DioException catch (e) {
    if (!context.mounted) return;
    _showCustomSnackBar(
      context,
      message: _dioMessage(e) ?? 'Impossible de créer le lien de partage',
      isError: true,
    );
  }
}

/// Bouton pleine largeur (Pour l'écran de détail de réservation)
class ShareTripButton extends ConsumerStatefulWidget {
  final String reservationId;

  const ShareTripButton({super.key, required this.reservationId});

  @override
  ConsumerState<ShareTripButton> createState() => _ShareTripButtonState();
}

class _ShareTripButtonState extends ConsumerState<ShareTripButton> {
  bool _loading = false;

  Future<void> _handleTap() async {
    if (_loading) return;
    setState(() => _loading = true);
    await _createLinkAndShowSheet(context, ref, widget.reservationId);
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: ElevatedButton(
        onPressed: _loading ? null : _handleTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: BLColors.gold,
          foregroundColor: BLColors.textOnGold,
          disabledBackgroundColor: BLColors.gold.withOpacity(0.5),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          elevation: 0,
        ),
        child: _loading
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: BLColors.textOnGold,
                ),
              )
            : const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.ios_share_rounded, size: 18),
                  SizedBox(width: 8),
                  Text(
                    'Partager le trajet',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, letterSpacing: 0.5),
                  ),
                ],
              ),
      ),
    );
  }
}

/// Bouton rond compact 42x42 avec effet de verre (Pour la top bar du suivi)
class ShareIconButton extends ConsumerStatefulWidget {
  final String reservationId;

  const ShareIconButton({super.key, required this.reservationId});

  @override
  ConsumerState<ShareIconButton> createState() => _ShareIconButtonState();
}

class _ShareIconButtonState extends ConsumerState<ShareIconButton> {
  bool _loading = false;

  Future<void> _handleTap() async {
    if (_loading) return;
    setState(() => _loading = true);
    await _createLinkAndShowSheet(context, ref, widget.reservationId);
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return ClipOval(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Material(
          color: BLColors.black.withOpacity(0.6),
          child: InkWell(
            onTap: _handleTap,
            child: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: BLColors.divider, width: 0.5),
              ),
              child: _loading
                  ? const Padding(
                      padding: EdgeInsets.all(12),
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: BLColors.gold,
                      ),
                    )
                  : const Icon(Icons.ios_share_rounded, color: BLColors.textPrimary, size: 18),
            ),
          ),
        ),
      ),
    );
  }
}

/// Modal Bottom Sheet de gestion du lien de partage
class _ShareLinkSheet extends ConsumerStatefulWidget {
  final ShareLink link;
  final String viewUrl;

  const _ShareLinkSheet({required this.link, required this.viewUrl});

  @override
  ConsumerState<_ShareLinkSheet> createState() => _ShareLinkSheetState();
}

class _ShareLinkSheetState extends ConsumerState<_ShareLinkSheet> {
  bool _revoking = false;
  bool _revoked = false;

  Future<void> _revoke() async {
    setState(() => _revoking = true);
    try {
      await ref.read(sharingRepoProvider).revoke(widget.link.id);
      if (mounted) setState(() => _revoked = true);
    } on DioException catch (e) {
      if (mounted) {
        _showCustomSnackBar(
          context,
          message: _dioMessage(e) ?? 'Impossible de révoquer le lien',
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => _revoking = false);
    }
  }

  void _copyToClipboard() {
    Clipboard.setData(ClipboardData(text: widget.viewUrl));
    _showCustomSnackBar(context, message: 'Lien copié dans le presse-papier');
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 12,
        bottom: MediaQuery.of(context).viewInsets.bottom + 32,
      ),
      decoration: const BoxDecoration(
        color: BLColors.blackCard,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(top: BorderSide(color: BLColors.divider, width: 0.5)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Poignée visuelle (Drag handle)
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: BLColors.divider,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 20),

          // En-tête
          Row(
            children: [
              const Icon(Icons.share_location_rounded, color: BLColors.gold, size: 22),
              const SizedBox(width: 10),
              Text(
                'PARTAGE DE TRAJET',
                style: BLTextStyles.headingSmall.copyWith(
                  color: BLColors.gold,
                  fontSize: 14,
                  letterSpacing: 1.2,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Toute personne disposant de ce lien pourra suivre la position du chauffeur en temps réel.',
            style: BLTextStyles.bodySmall.copyWith(color: BLColors.textSecondary, height: 1.4),
          ),
          const SizedBox(height: 16),

          // Champ d'affichage du lien avec bouton de copie
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: BLColors.blackElevated,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: BLColors.divider, width: 0.5),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    widget.viewUrl,
                    style: BLTextStyles.bodySmall.copyWith(color: BLColors.textPrimary),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.copy_rounded, color: BLColors.gold, size: 18),
                  onPressed: _copyToClipboard,
                  tooltip: 'Copier le lien',
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Actions
          if (!_revoked) ...[
            ElevatedButton.icon(
              onPressed: () => Share.share(
                'Suivez mon trajet BlackLabel en direct : ${widget.viewUrl}',
                subject: 'Suivi de trajet BlackLabel',
              ),
              icon: const Icon(Icons.ios_share_rounded, size: 18),
              label: const Text('Partager via...'),
              style: ElevatedButton.styleFrom(
                backgroundColor: BLColors.gold,
                foregroundColor: BLColors.textOnGold,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: _revoking ? null : _revoke,
              icon: _revoking
                  ? const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.redAccent),
                    )
                  : const Icon(Icons.link_off_rounded, size: 18),
              label: Text(_revoking ? 'Révocation…' : 'Révoker ce lien'),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.redAccent,
                side: const BorderSide(color: Colors.redAccent, width: 0.8),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ] else
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.redAccent.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.redAccent.withOpacity(0.3)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline, color: Colors.redAccent, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Ce lien a été révoqué et ne fonctionne plus.',
                      style: BLTextStyles.bodySmall.copyWith(color: Colors.redAccent),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Affiche un SnackBar personnalisé respectant le thème
void _showCustomSnackBar(BuildContext context, {required String message, bool isError = false}) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(
        message,
        style: TextStyle(color: isError ? Colors.white : BLColors.textOnGold, fontSize: 13),
      ),
      backgroundColor: isError ? Colors.red : BLColors.gold,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      duration: const Duration(seconds: 3),
    ),
  );
}

/// Extraire le message d'erreur d'une réponse DioException
String? _dioMessage(DioException e) {
  final data = e.response?.data;
  if (data is Map && data['message'] != null) return data['message'].toString();
  return null;
}