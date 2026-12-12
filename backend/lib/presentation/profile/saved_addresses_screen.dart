import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/i18n/app_strings.dart';
import '../../providers/providers.dart';

// --- PALETTE DE COULEURS BASÉE SUR L'IMAGE ---
class AppGoldTheme {
  static const Color background = Color(0xFF0C0C0C);       // Noir profond
  static const Color cardBackground = Color(0xFF161616);   // Noir carte légèrement surélevé
  static const Color cardBorder = Color(0xFF222222);       // Bordure carte subtile
  static const Color goldAccent = Color(0xFFD4AF37);       // Or métallisé
  static const Color goldSubtle = Color(0xFFC5A059);       // Or textuel/icônes
  static const Color textPrimary = Color(0xFFEEEEEE);      // Blanc cassé
  static const Color textSecondary = Color(0xFF8E8E93);    // Gris secondaire
  static const Color dividerColor = Color(0xFF222222);     // Séparateurs fins
  static const Color logoutRed = Color(0xFFE53935);        // Rouge d'action/suppression
}

const _mockPlaces = [
  {'address': '123 Rue de la Paix, Paris', 'placeId': 'mock_1', 'lat': 48.8698, 'lng': 2.3308},
  {'address': 'Aéroport Charles de Gaulle, Paris', 'placeId': 'mock_2', 'lat': 49.0097, 'lng': 2.5479},
  {'address': 'Tour Eiffel, Paris', 'placeId': 'mock_3', 'lat': 48.8584, 'lng': 2.2945},
];

class SavedAddressesScreen extends ConsumerWidget {
  const SavedAddressesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locationsAsync = ref.watch(savedLocationsProvider);
    final strings = ref.watch(stringsProvider);

    return Scaffold(
      backgroundColor: AppGoldTheme.background,
      appBar: AppBar(
        backgroundColor: AppGoldTheme.background,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: AppGoldTheme.goldAccent, size: 20),
          onPressed: () => context.pop(),
        ),
        title: Text(
          strings.t('saved_addresses'),
          style: const TextStyle(
            color: AppGoldTheme.textPrimary,
            fontSize: 20,
            fontWeight: FontWeight.w400,
            letterSpacing: 0.5,
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppGoldTheme.goldAccent,
        foregroundColor: AppGoldTheme.background,
        elevation: 4,
        icon: const Icon(Icons.add_rounded, size: 20),
        label: Text(
          strings.t('add_address'),
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            letterSpacing: 0.3,
          ),
        ),
        onPressed: () => showModalBottomSheet(
          context: context,
          backgroundColor: AppGoldTheme.cardBackground,
          isScrollControlled: true,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          builder: (_) => const _AddAddressSheet(),
        ),
      ),
      body: SafeArea(
        child: locationsAsync.when(
          data: (locations) {
            if (locations.isEmpty) {
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: AppGoldTheme.goldSubtle.withOpacity(0.3), width: 1),
                      ),
                      child: const Icon(
                        Icons.bookmark_border_rounded,
                        size: 32,
                        color: AppGoldTheme.goldSubtle,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      strings.t('no_saved_addresses'),
                      style: const TextStyle(
                        color: AppGoldTheme.textSecondary,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
              itemCount: locations.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (_, i) {
                final loc = locations[i];
                return Container(
                  decoration: BoxDecoration(
                    color: AppGoldTheme.cardBackground,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppGoldTheme.cardBorder, width: 1),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: AppGoldTheme.goldSubtle.withOpacity(0.3), width: 1),
                          ),
                          child: const Icon(
                            Icons.location_on_outlined,
                            color: AppGoldTheme.goldSubtle,
                            size: 18,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                loc.label ?? 'Address',
                                style: const TextStyle(
                                  color: AppGoldTheme.textPrimary,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                loc.formattedAddress,
                                style: const TextStyle(
                                  color: AppGoldTheme.textSecondary,
                                  fontSize: 13,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            color: AppGoldTheme.logoutRed,
                            size: 20,
                          ),
                          onPressed: () async {
                            await ref.read(locationsRepoProvider).delete(loc.id);
                            ref.invalidate(savedLocationsProvider);
                          },
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
          loading: () => const Center(
            child: CircularProgressIndicator(color: AppGoldTheme.goldAccent, strokeWidth: 2),
          ),
          error: (e, _) => const Center(
            child: Text(
              'Could not load addresses',
              style: TextStyle(color: AppGoldTheme.textSecondary),
            ),
          ),
        ),
      ),
    );
  }
}

class _AddAddressSheet extends ConsumerStatefulWidget {
  const _AddAddressSheet();

  @override
  ConsumerState<_AddAddressSheet> createState() => _AddAddressSheetState();
}

class _AddAddressSheetState extends ConsumerState<_AddAddressSheet> {
  final _labelController = TextEditingController();
  Map<String, Object>? _selected;
  bool _saving = false;

  @override
  void dispose() {
    _labelController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_selected == null) return;
    setState(() => _saving = true);
    try {
      await ref.read(locationsRepoProvider).create(
        label: _labelController.text.trim().isEmpty ? null : _labelController.text.trim(),
        formattedAddress: _selected!['address'] as String,
        placeId: _selected!['placeId'] as String,
        lat: _selected!['lat'] as double,
        lng: _selected!['lng'] as double,
      );
      ref.invalidate(savedLocationsProvider);
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 12,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: AppGoldTheme.textSecondary.withOpacity(0.5),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'New address',
            style: TextStyle(
              color: AppGoldTheme.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 20),
          TextFormField(
            controller: _labelController,
            style: const TextStyle(color: AppGoldTheme.textPrimary),
            decoration: InputDecoration(
              labelText: 'Label (optional)',
              hintText: 'Home, Office...',
              labelStyle: const TextStyle(color: AppGoldTheme.textSecondary),
              hintStyle: TextStyle(color: AppGoldTheme.textSecondary.withOpacity(0.5)),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppGoldTheme.cardBorder),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppGoldTheme.goldAccent),
              ),
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'ADDRESS',
            style: TextStyle(
              color: AppGoldTheme.goldSubtle,
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 10),

          for (final p in _mockPlaces)
            GestureDetector(
              onTap: () => setState(() => _selected = p),
              child: Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
                decoration: BoxDecoration(
                  color: _selected == p
                      ? AppGoldTheme.goldAccent.withOpacity(0.12)
                      : AppGoldTheme.background,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: _selected == p ? AppGoldTheme.goldAccent : AppGoldTheme.cardBorder,
                    width: _selected == p ? 1.2 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: _selected == p
                              ? AppGoldTheme.goldAccent
                              : AppGoldTheme.goldSubtle.withOpacity(0.3),
                          width: 1,
                        ),
                      ),
                      child: Icon(
                        Icons.location_on_outlined,
                        color: _selected == p ? AppGoldTheme.goldAccent : AppGoldTheme.goldSubtle,
                        size: 16,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        p['address'] as String,
                        style: TextStyle(
                          color: _selected == p ? AppGoldTheme.textPrimary : AppGoldTheme.textSecondary,
                          fontSize: 14,
                          fontWeight: _selected == p ? FontWeight.w500 : FontWeight.w400,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppGoldTheme.goldAccent,
                foregroundColor: AppGoldTheme.background,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 0,
              ),
              onPressed: _selected == null || _saving ? null : _save,
              child: Text(
                _saving ? 'Saving…' : 'Save',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
              ),
            ),
          ),
        ],
      ),
    );
  }
}