import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';

import '../../core/i18n/app_strings.dart';
import '../../providers/providers.dart';
import '../shared/widgets/bl_components.dart';
import 'places_service.dart';

// --- PALETTE DE COULEURS BLACK & GOLD LUXE ---
class AppGoldTheme {
  static const Color background = Color(0xFF0C0C0C); // Noir profond
  static const Color cardBackground = Color(0xFF161616); // Noir carte
  static const Color cardBorder = Color(0xFF222222); // Bordure carte subtile
  static const Color elevatedBackground = Color(
    0xFF1F1F1F,
  ); // Fond champ/élément secondaire
  static const Color goldAccent = Color(0xFFD4AF37); // Or métallisé principal
  static const Color goldMuted = Color(0xFFC5A059); // Or subtil
  static const Color textPrimary = Color(0xFFEEEEEE); // Blanc cassé
  static const Color textSecondary = Color(0xFF8E8E93); // Gris secondaire
  static const Color textMuted = Color(0xFF636366); // Gris discret
  static const Color error = Color(0xFFE57373); // Rouge erreur
}

class SelectLocationScreen extends ConsumerStatefulWidget {
  final String mode;
  const SelectLocationScreen({super.key, required this.mode});

  @override
  ConsumerState<SelectLocationScreen> createState() =>
      _SelectLocationScreenState();
}

class _SelectLocationScreenState extends ConsumerState<SelectLocationScreen> {
  final _controller = TextEditingController();
  final _placesService = PlacesService();

  Timer? _debounce;
  List<PlaceSuggestion> _suggestions = [];
  bool _loading = false;
  String? _error;

  PlaceDetails? _selected;

  @override
  void initState() {
    super.initState();
    _placesService.startNewSession();
    _controller.addListener(_onQueryChanged);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onQueryChanged() {
    final query = _controller.text;

    if (_selected != null) {
      setState(() => _selected = null);
    }

    _debounce?.cancel();
    _debounce = Timer(
      const Duration(milliseconds: 400),
      () => _fetchSuggestions(query),
    );
  }

  Future<void> _fetchSuggestions(String query) async {
    if (query.trim().isEmpty) {
      setState(() {
        _suggestions = [];
        _loading = false;
        _error = null;
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final results = await _placesService.autocomplete(query);
      if (!mounted) return;
      setState(() {
        _suggestions = results;
        _loading = false;
      });
    } catch (e, st) {
      debugPrint('Autocomplete error: $e\n$st');
      if (!mounted) return;
      setState(() {
        _error = 'Impossible de récupérer les suggestions';
        _loading = false;
      });
    }
  }

  Future<void> _selectSuggestion(PlaceSuggestion suggestion) async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final details = await _placesService.getDetails(suggestion.placeId);
      if (!mounted) return;
      _controller.removeListener(_onQueryChanged);
      _controller.text = suggestion.description;
      _controller.selection = TextSelection.fromPosition(
        TextPosition(offset: _controller.text.length),
      );
      _controller.addListener(_onQueryChanged);
      setState(() {
        _selected = details;
        _suggestions = [];
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Impossible de résoudre cette adresse';
        _loading = false;
      });
    }
  }

  Future<void> _useCurrentLocation() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        throw Exception('Permission de géolocalisation refusée');
      }

      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      final details = await _placesService.reverseGeocode(
        position.latitude,
        position.longitude,
      );

      if (!mounted) return;
      _controller.removeListener(_onQueryChanged);
      _controller.text = details.formattedAddress;
      _controller.selection = TextSelection.fromPosition(
        TextPosition(offset: _controller.text.length),
      );
      _controller.addListener(_onQueryChanged);
      setState(() {
        _selected = details;
        _suggestions = [];
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Impossible de récupérer la position actuelle';
        _loading = false;
      });
    }
  }

  void _confirm() {
    final selected = _selected;
    if (selected == null) return;

    final notifier = ref.read(bookingProvider.notifier);

    if (widget.mode == 'pickup') {
      notifier.setPickup(selected.formattedAddress, selected.lat, selected.lng);
      context.push('/book/location?mode=destination');
    } else if (widget.mode == 'destination') {
      notifier.setDestination(
        selected.formattedAddress,
        selected.lat,
        selected.lng,
      );
      context.push('/book/details');
    } else {
      notifier.addStop({
        'address': selected.formattedAddress,
        'lat': selected.lat,
        'lng': selected.lng,
      });
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDestination = widget.mode == 'destination';
    final isStop = widget.mode == 'stop';
    final savedLocationsAsync = ref.watch(savedLocationsProvider);
    final strings = ref.watch(stringsProvider);
    final showSuggestions =
        _controller.text.trim().isNotEmpty && _selected == null;

    return Scaffold(
      backgroundColor: AppGoldTheme.background,
      appBar: BLAppBar(
        title: isDestination
            ? strings.t('destination')
            : (isStop ? strings.t('add_stop') : strings.t('pickup_location')),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Sous-titre
              Text(
                isDestination
                    ? strings.t('where_going')
                    : (isStop
                          ? strings.t('add_intermediate_stop')
                          : strings.t('where_pick_up')),
                style: const TextStyle(
                  color: AppGoldTheme.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 14),

              // Champ de recherche
              TextField(
                controller: _controller,
                style: const TextStyle(
                  color: AppGoldTheme.textPrimary,
                  fontSize: 14,
                ),
                cursorColor: AppGoldTheme.goldAccent,
                decoration: InputDecoration(
                  hintText: strings.t('search_address'),
                  hintStyle: const TextStyle(
                    color: AppGoldTheme.textMuted,
                    fontSize: 14,
                  ),
                  filled: true,
                  fillColor: AppGoldTheme.elevatedBackground,
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    color: AppGoldTheme.goldAccent,
                    size: 20,
                  ),
                  suffixIcon: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_loading)
                        const Padding(
                          padding: EdgeInsets.all(12),
                          child: SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppGoldTheme.goldAccent,
                            ),
                          ),
                        )
                      else if (_controller.text.isNotEmpty)
                        IconButton(
                          icon: const Icon(
                            Icons.clear_rounded,
                            color: AppGoldTheme.textMuted,
                            size: 18,
                          ),
                          onPressed: () {
                            _controller.clear();
                            setState(() => _selected = null);
                          },
                        ),
                      if (!isDestination && !isStop)
                        IconButton(
                          icon: const Icon(
                            Icons.my_location_rounded,
                            color: AppGoldTheme.goldAccent,
                            size: 20,
                          ),
                          tooltip: strings.t('use_current_location'),
                          onPressed: _useCurrentLocation,
                        ),
                    ],
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(
                      color: AppGoldTheme.cardBorder,
                      width: 0.8,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(
                      color: AppGoldTheme.goldAccent,
                      width: 1.0,
                    ),
                  ),
                ),
              ),

              // Message d'erreur
              if (_error != null) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    const Icon(
                      Icons.error_outline_rounded,
                      color: AppGoldTheme.error,
                      size: 16,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        _error!,
                        style: const TextStyle(
                          color: AppGoldTheme.error,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ],

              const SizedBox(height: 20),

              // Liste principale (Suggestions ou Adresses sauvegardées)
              Expanded(
                child: showSuggestions
                    ? ListView.separated(
                        itemCount: _suggestions.length,
                        separatorBuilder: (_, __) => const Divider(
                          color: AppGoldTheme.cardBorder,
                          height: 1,
                        ),
                        itemBuilder: (context, index) {
                          final s = _suggestions[index];
                          return ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 2,
                            ),
                            leading: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: const BoxDecoration(
                                color: AppGoldTheme.elevatedBackground,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.location_on_outlined,
                                color: AppGoldTheme.goldAccent,
                                size: 18,
                              ),
                            ),
                            title: Text(
                              s.description,
                              style: const TextStyle(
                                color: AppGoldTheme.textPrimary,
                                fontSize: 14,
                              ),
                            ),
                            onTap: () => _selectSuggestion(s),
                          );
                        },
                      )
                    : savedLocationsAsync.maybeWhen(
                        data: (locations) {
                          if (locations.isEmpty) {
                            return const Center(
                              child: Text(
                                'Saisissez une adresse dans la barre de recherche.',
                                style: TextStyle(
                                  color: AppGoldTheme.textMuted,
                                  fontSize: 13,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            );
                          }
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                strings.t('saved_addresses').toUpperCase(),
                                style: const TextStyle(
                                  color: AppGoldTheme.goldAccent,
                                  fontSize: 11,
                                  letterSpacing: 1.2,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Expanded(
                                child: ListView.separated(
                                  itemCount: locations.length,
                                  separatorBuilder: (_, __) =>
                                      const SizedBox(height: 10),
                                  itemBuilder: (_, i) {
                                    final loc = locations[i];
                                    return BLCard(
                                      onTap: () {
                                        final notifier = ref.read(
                                          bookingProvider.notifier,
                                        );
                                        if (widget.mode == 'pickup') {
                                          notifier.setPickup(
                                            loc.formattedAddress,
                                            loc.lat,
                                            loc.lng,
                                          );
                                          context.push(
                                            '/book/location?mode=destination',
                                          );
                                        } else if (widget.mode ==
                                            'destination') {
                                          notifier.setDestination(
                                            loc.formattedAddress,
                                            loc.lat,
                                            loc.lng,
                                          );
                                          context.push('/book/details');
                                        } else {
                                          notifier.addStop({
                                            'address': loc.formattedAddress,
                                            'lat': loc.lat,
                                            'lng': loc.lng,
                                          });
                                          context.pop();
                                        }
                                      },
                                      child: Row(
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.all(8),
                                            decoration: const BoxDecoration(
                                              color: AppGoldTheme
                                                  .elevatedBackground,
                                              shape: BoxShape.circle,
                                            ),
                                            child: const Icon(
                                              Icons.bookmark_border_rounded,
                                              color: AppGoldTheme.goldAccent,
                                              size: 18,
                                            ),
                                          ),
                                          const SizedBox(width: 14),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  loc.label ?? 'Adresse',
                                                  style: const TextStyle(
                                                    color: AppGoldTheme
                                                        .textPrimary,
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                                const SizedBox(height: 2),
                                                Text(
                                                  loc.formattedAddress,
                                                  style: const TextStyle(
                                                    color: AppGoldTheme
                                                        .textSecondary,
                                                    fontSize: 11,
                                                  ),
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                              ],
                                            ),
                                          ),
                                          const Icon(
                                            Icons.chevron_right_rounded,
                                            color: AppGoldTheme.textMuted,
                                            size: 20,
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ],
                          );
                        },
                        orElse: () => const SizedBox(),
                      ),
              ),

              const SizedBox(height: 16),

              // Bouton de confirmation
              BLButton(
                label: strings.t('confirm'),
                onTap: _selected == null ? null : _confirm,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
