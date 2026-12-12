import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_constants.dart';
import '../../core/i18n/app_strings.dart';
import '../../data/models/models.dart';
import '../../providers/providers.dart';

// --- PALETTE DE COULEURS BLACK & GOLD LUXE ---
class AppGoldTheme {
  static const Color background = Color(0xFF0C0C0C);       // Noir profond
  static const Color cardBackground = Color(0xFF161616);   // Noir carte
  static const Color cardBorder = Color(0xFF222222);       // Bordure carte subtile
  static const Color elevatedBackground = Color(0xFF1F1F1F); // Fond carte sélectionnée/élément secondaire
  static const Color goldAccent = Color(0xFFD4AF37);       // Or métallisé principal
  static const Color goldSubtle = Color(0xFFC5A059);       // Or textuel/détails
  static const Color goldLight = Color(0xFFF3E5AB);        // Or clair pour contour fin
  static const Color textPrimary = Color(0xFFEEEEEE);      // Blanc cassé
  static const Color textSecondary = Color(0xFF8E8E93);    // Gris secondaire
  static const Color textMuted = Color(0xFF636366);        // Gris discret
  static const Color dividerColor = Color(0xFF222222);     // Séparateurs fins
}

class SelectCategoryScreen extends ConsumerStatefulWidget {
  const SelectCategoryScreen({super.key});

  @override
  ConsumerState<SelectCategoryScreen> createState() => _SelectCategoryScreenState();
}

class _SelectCategoryScreenState extends ConsumerState<SelectCategoryScreen> {
  String _type = AppConstants.kOneWayTransfer;
  String? _selectedCategoryId;
  bool _isAutoSelected = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (!_isAutoSelected) {
      final extraData = GoRouterState.of(context).extra;

      if (extraData != null) {
        String? targetTitle;
        if (extraData is Map<String, dynamic>) {
          targetTitle = extraData['title']?.toString();
        } else if (extraData is String) {
          targetTitle = extraData;
        }

        if (targetTitle != null) {
          final categoriesAsync = ref.read(categoriesProvider);
          categoriesAsync.whenData((categories) {
            try {
              final matchedCategory = categories.firstWhere(
                (cat) =>
                    cat.displayName.toLowerCase().trim() == targetTitle!.toLowerCase().trim() ||
                    cat.code.toLowerCase().trim() == targetTitle.toLowerCase().trim(),
              );
              setState(() => _selectedCategoryId = matchedCategory.id);
            } catch (_) {
              if (categories.isNotEmpty) {
                setState(() => _selectedCategoryId = categories.first.id);
              }
            }
          });
        }
      }
      _isAutoSelected = true;
    }
  }

  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(categoriesProvider);
    final strings = ref.watch(stringsProvider);

    return Scaffold(
      backgroundColor: AppGoldTheme.background,
      appBar: _buildAppBar(context, strings),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 12),

              // Sélecteur segmenté de service
              _SegmentedTypeSelector(
                selectedType: _type,
                onTypeChanged: (newType) => setState(() => _type = newType),
                strings: strings,
              ),

              const SizedBox(height: 24),

              Text(
                strings.t('available_vehicles').toUpperCase(),
                style: const TextStyle(
                  color: AppGoldTheme.textSecondary,
                  fontSize: 10,
                  letterSpacing: 2.0,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),

              // Liste de véhicules
              Expanded(
                child: categoriesAsync.when(
                  data: (categories) {
                    if (_selectedCategoryId == null && categories.isNotEmpty) {
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (mounted && _selectedCategoryId == null) {
                          setState(() => _selectedCategoryId = categories.first.id);
                        }
                      });
                    }

                    return ListView.separated(
                      physics: const BouncingScrollPhysics(),
                      itemCount: categories.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (_, i) => _CategoryCard(
                        category: categories[i],
                        type: _type,
                        selected: _selectedCategoryId == categories[i].id,
                        onTap: () => setState(() => _selectedCategoryId = categories[i].id),
                        strings: strings,
                      ).animate(delay: (i * 50).ms).fadeIn(duration: 250.ms).slideY(begin: 0.05, end: 0),
                    );
                  },
                  loading: () => const Center(
                    child: CircularProgressIndicator(
                      color: AppGoldTheme.goldAccent,
                      strokeWidth: 2,
                    ),
                  ),
                  error: (e, _) => Center(
                    child: Text(
                      strings.t('could_not_load_vehicles'),
                      style: const TextStyle(
                        color: AppGoldTheme.textMuted,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // Bouton d'action globale
              _buildBottomActionButton(strings),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context, AppStrings strings) {
    return AppBar(
      backgroundColor: AppGoldTheme.background,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      leading: IconButton(
        icon: const Icon(
          Icons.arrow_back_ios_new_rounded,
          color: AppGoldTheme.textPrimary,
          size: 18,
        ),
        onPressed: () => context.pop(),
      ),
      title: Text(
        strings.t('booking_title').toUpperCase(),
        style: const TextStyle(
          color: AppGoldTheme.textPrimary,
          letterSpacing: 2.0,
          fontWeight: FontWeight.w400,
          fontSize: 13,
        ),
      ),
    );
  }

  Widget _buildBottomActionButton(AppStrings strings) {
    final isEnabled = _selectedCategoryId != null;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: double.infinity,
      height: 52,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: isEnabled ? AppGoldTheme.goldAccent : AppGoldTheme.elevatedBackground,
          foregroundColor: isEnabled ? AppGoldTheme.background : AppGoldTheme.textMuted,
          elevation: isEnabled ? 2 : 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(
              color: isEnabled ? AppGoldTheme.goldLight : AppGoldTheme.cardBorder,
              width: 0.8,
            ),
          ),
        ),
        onPressed: isEnabled
            ? () {
                ref.read(bookingProvider.notifier).setType(_type);
                ref.read(bookingProvider.notifier).setCategory(_selectedCategoryId!);
                context.push('/book/location?mode=pickup');
              }
            : null,
        child: Text(
          strings.t('continue_button').toUpperCase(),
          style: TextStyle(
            color: isEnabled ? AppGoldTheme.background : AppGoldTheme.textMuted,
            letterSpacing: 1.5,
            fontWeight: FontWeight.w700,
            fontSize: 12,
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// SEGMENTED TYPE SELECTOR
// ─────────────────────────────────────────────────────────────────────────────
class _SegmentedTypeSelector extends StatelessWidget {
  final String selectedType;
  final ValueChanged<String> onTypeChanged;
  final AppStrings strings;

  const _SegmentedTypeSelector({
    required this.selectedType,
    required this.onTypeChanged,
    required this.strings,
  });

  @override
  Widget build(BuildContext context) {
    final isOneWay = selectedType == AppConstants.kOneWayTransfer;

    return Container(
      height: 46,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppGoldTheme.cardBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppGoldTheme.cardBorder,
          width: 1,
        ),
      ),
      child: Stack(
        children: [
          AnimatedAlign(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeInOut,
            alignment: isOneWay ? Alignment.centerLeft : Alignment.centerRight,
            child: FractionallySizedBox(
              widthFactor: 0.5,
              heightFactor: 1.0,
              child: Container(
                decoration: BoxDecoration(
                  color: AppGoldTheme.elevatedBackground,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AppGoldTheme.goldAccent.withOpacity(0.5),
                    width: 0.8,
                  ),
                ),
              ),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => onTypeChanged(AppConstants.kOneWayTransfer),
                  child: Center(
                    child: Text(
                      strings.t('one_way_short').toUpperCase(),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: isOneWay ? FontWeight.w700 : FontWeight.w400,
                        color: isOneWay ? AppGoldTheme.goldAccent : AppGoldTheme.textSecondary,
                        letterSpacing: 1.0,
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => onTypeChanged(AppConstants.kHourlyChauffeur),
                  child: Center(
                    child: Text(
                      strings.t('hourly_short').toUpperCase(),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: !isOneWay ? FontWeight.w700 : FontWeight.w400,
                        color: !isOneWay ? AppGoldTheme.goldAccent : AppGoldTheme.textSecondary,
                        letterSpacing: 1.0,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// CATEGORY CARD
// ─────────────────────────────────────────────────────────────────────────────
class _CategoryCard extends StatelessWidget {
  final VehicleCategory category;
  final String type;
  final bool selected;
  final VoidCallback onTap;
  final AppStrings strings;

  const _CategoryCard({
    required this.category,
    required this.type,
    required this.selected,
    required this.onTap,
    required this.strings,
  });

  @override
  Widget build(BuildContext context) {
    final priceLabel = type == AppConstants.kOneWayTransfer
        ? '${strings.t('from_price')} ${category.minPriceOneWay.toStringAsFixed(0)} €'
        : '${category.hourlyRate.toStringAsFixed(0)} €/h';

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      decoration: BoxDecoration(
        color: selected ? AppGoldTheme.elevatedBackground : AppGoldTheme.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: selected ? AppGoldTheme.goldAccent : AppGoldTheme.cardBorder,
          width: selected ? 1.0 : 0.8,
        ),
        boxShadow: selected
            ? [
                BoxShadow(
                  color: AppGoldTheme.goldAccent.withOpacity(0.15),
                  blurRadius: 12,
                  spreadRadius: 1,
                )
              ]
            : [
                BoxShadow(
                  color: Colors.black.withOpacity(0.4),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                )
              ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          splashColor: AppGoldTheme.goldAccent.withOpacity(0.08),
          highlightColor: Colors.transparent,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                _buildVehicleImage(category.code),
                const SizedBox(width: 14),
                Expanded(
                  child: _buildInfo(),
                ),
                const SizedBox(width: 8),
                _buildTrailing(priceLabel),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInfo() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          category.displayName.toUpperCase(),
          style: const TextStyle(
            color: AppGoldTheme.textPrimary,
            fontSize: 12,
            letterSpacing: 0.8,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          _subtitleFor(category.code),
          style: const TextStyle(
            color: AppGoldTheme.textSecondary,
            fontSize: 10,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            _buildSpecBadge(Icons.person_outline_rounded, '${category.passengerCapacity}'),
            const SizedBox(width: 14),
            _buildSpecBadge(Icons.work_outline_rounded, '${category.luggageCapacity}'),
          ],
        ),
      ],
    );
  }

  Widget _buildSpecBadge(IconData icon, String value) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: AppGoldTheme.textSecondary),
        const SizedBox(width: 4),
        Text(
          value,
          style: const TextStyle(
            color: AppGoldTheme.textSecondary,
            fontSize: 11,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildTrailing(String priceLabel) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          priceLabel,
          style: TextStyle(
            color: selected ? AppGoldTheme.goldAccent : AppGoldTheme.textPrimary,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
            fontSize: 12,
          ),
          textAlign: TextAlign.right,
        ),
        const SizedBox(height: 10),
        AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: 20,
          height: 20,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: selected ? AppGoldTheme.goldAccent : Colors.transparent,
            border: Border.all(
              color: selected ? AppGoldTheme.goldAccent : AppGoldTheme.textMuted,
              width: 1.2,
            ),
          ),
          child: selected
              ? const Icon(Icons.check_rounded, size: 12, color: AppGoldTheme.background)
              : null,
        ),
      ],
    );
  }

  String _subtitleFor(String code) {
    switch (code) {
      case AppConstants.kBusinessVan:
        return 'Mercedes V-Class ou équivalent';
      case AppConstants.kFirstClass:
        return 'Mercedes S-Class ou équivalent';
      default:
        return 'Mercedes E-Class ou équivalent';
    }
  }

  Widget _buildVehicleImage(String code) {
    String imagePath;

    switch (code) {
      case AppConstants.kBusinessVan:
        imagePath = 'assets/images/Lincoln-Navigator.png';
        break;
      case AppConstants.kFirstClass:
        imagePath = 'assets/images/first_class.png';
        break;
      default:
        imagePath = 'assets/images/Lincoln-Aviator.png';
        break;
    }

    return SizedBox(
      width: 76,
      height: 48,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.asset(
          imagePath,
          fit: BoxFit.contain,
          errorBuilder: (context, error, stackTrace) {
            return Container(
              decoration: BoxDecoration(
                color: AppGoldTheme.elevatedBackground,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.directions_car_outlined,
                color: AppGoldTheme.textMuted,
                size: 24,
              ),
            );
          },
        ),
      ),
    );
  }
}