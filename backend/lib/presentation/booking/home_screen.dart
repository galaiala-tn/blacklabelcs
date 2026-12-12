import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/i18n/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/providers.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int _activeHeroIndex = 0;
  late final PageController _heroPageController;
  Timer? _heroTimer;

  @override
  void initState() {
    super.initState();
    _heroPageController = PageController();
    _startAutoSlide();
  }

  void _startAutoSlide() {
    _heroTimer?.cancel();
    _heroTimer = Timer.periodic(const Duration(seconds: 5), (timer) {
      if (_heroPageController.hasClients) {
        final nextPage = (_activeHeroIndex + 1) % 3;
        _heroPageController.animateToPage(
          nextPage,
          duration: const Duration(milliseconds: 600),
          curve: Curves.easeInOutCubic,
        );
      }
    });
  }

  @override
  void dispose() {
    _heroTimer?.cancel();
    _heroPageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(stringsProvider);

    final heroSlides = [
      {
        'title': strings.t('hero_title_1'),
        'subtitle': strings.t('hero_subtitle_1'),
        'buttonText': strings.t('hero_button_1'),
        'image': 'assets/images/hero_car.png',
      },
      {
        'title': strings.t('hero_title_2'),
        'subtitle': strings.t('hero_subtitle_2'),
        'buttonText': strings.t('hero_button_2'),
        'image': 'assets/images/hero_car_2.png',
      },
      {
        'title': strings.t('hero_title_3'),
        'subtitle': strings.t('hero_subtitle_3'),
        'buttonText': strings.t('hero_button_3'),
        'image': 'assets/images/hero_car_3.png',
      },
    ];

    final quickActions = [
      {
        'icon': Icons.directions_car_filled_outlined,
        'title': strings.t('qa_one_way_title'),
        'subtitle': strings.t('qa_one_way_sub'),
        'route': '/book/category',
        'type': 'one_way',
      },
      {
        'icon': Icons.access_time_rounded,
        'title': strings.t('qa_hourly_title'),
        'subtitle': strings.t('qa_hourly_sub'),
        'route': '/book/category',
        'type': 'hourly_chauffeur',
      },
      {
        'icon': Icons.flight_takeoff_rounded,
        'title': strings.t('qa_airport_title'),
        'subtitle': strings.t('qa_airport_sub'),
        'route': '/book/category',
        'type': 'airport_transfer',
      },
      {
        'icon': Icons.calendar_month_outlined,
        'title': strings.t('qa_bookings_title'),
        'subtitle': strings.t('qa_bookings_sub'),
        'route': '/reservations',
        'type': null,
      },
    ];

    final categories = [
      {
        'title': 'BUSINESS',
        'price': '\$90',
        'image': 'assets/images/car_business.png',
        'passenger_capacity': 3,
        'luggage_capacity': 2,
        'description': strings.t('cat_business_desc'),
        'features': [
          strings.t('feat_max_3_passengers'),
          strings.t('feat_sedan_ac'),
          strings.t('feat_certified_driver'),
          strings.t('feat_wifi_water'),
        ],
      },
      {
        'title': 'FIRST CLASS',
        'price': '\$160',
        'image': 'assets/images/car_first.png',
        'passenger_capacity': 3,
        'luggage_capacity': 2,
        'description': strings.t('cat_first_desc'),
        'features': [
          strings.t('feat_max_3_passengers'),
          strings.t('feat_prestige_sedan'),
          strings.t('feat_vip_driver'),
          strings.t('feat_premium_refresh'),
        ],
      },
      {
        'title': 'BUSINESS VAN',
        'price': '\$110',
        'image': 'assets/images/car_van.png',
        'passenger_capacity': 6,
        'luggage_capacity': 6,
        'description': strings.t('cat_van_desc'),
        'features': [
          strings.t('feat_max_6_passengers'),
          strings.t('feat_spacious_van'),
          strings.t('feat_certified_driver'),
          strings.t('feat_wifi_water'),
        ],
      },
    ];

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildTopBar(context),
              _buildHeroSection(context, heroSlides),
              const SizedBox(height: 24),
              _buildQuickActions(context, quickActions),
              const SizedBox(height: 28),
              _buildCategoriesSection(context, categories, strings),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  // ───────────────────────────────────────────────────────────────────────────
  // 1. Top Bar
  // ───────────────────────────────────────────────────────────────────────────
  Widget _buildTopBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            icon: Icon(Icons.menu_rounded, color: context.blColors.textPrimary, size: 26),
            onPressed: () {},
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset(
                'assets/images/logo.png',
                width: 38,
                height: 38,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => Icon(Icons.star, color: context.blColors.accent, size: 28),
              ),
              const SizedBox(height: 2),
              Text(
                'BLACK LABEL',
                style: BLTextStyles.headingSmall.copyWith(
                  letterSpacing: 3,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  color: context.blColors.textPrimary,
                ),
              ),
              Text(
                'CAR SERVICE',
                style: BLTextStyles.labelSmall.copyWith(
                  letterSpacing: 2.5,
                  fontSize: 8,
                  color: context.blColors.accent,
                ),
              ),
            ],
          ),
          Stack(
            children: [
              IconButton(
                icon: Icon(Icons.notifications_none_rounded, color: context.blColors.textPrimary, size: 24),
                onPressed: () => context.push('/notifications'),
              ),
              Positioned(
                right: 12,
                top: 12,
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: context.blColors.accent,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ───────────────────────────────────────────────────────────────────────────
  // 2. Hero Section
  // ───────────────────────────────────────────────────────────────────────────
  Widget _buildHeroSection(BuildContext context, List<Map<String, String>> heroSlides) {
    return SizedBox(
      height: 240,
      width: double.infinity,
      child: Stack(
        children: [
          NotificationListener<UserScrollNotification>(
            onNotification: (notification) {
              _startAutoSlide();
              return true;
            },
            child: PageView.builder(
              controller: _heroPageController,
              itemCount: heroSlides.length,
              onPageChanged: (index) {
                setState(() => _activeHeroIndex = index);
              },
              itemBuilder: (context, index) {
                final slide = heroSlides[index];

                return Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.asset(
                      slide['image']!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        color: context.blColors.surfaceAlt,
                        child: Icon(Icons.directions_car, size: 80, color: context.blColors.textMuted),
                      ),
                    ),
                    Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Theme.of(context).scaffoldBackgroundColor.withOpacity(0.95),
                            Theme.of(context).scaffoldBackgroundColor.withOpacity(0.4),
                            Colors.transparent,
                          ],
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            slide['title']!,
                            style: BLTextStyles.displayMedium.copyWith(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              height: 1.2,
                              color: context.blColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            slide['subtitle']!,
                            style: BLTextStyles.bodySmall.copyWith(
                              color: context.blColors.textSecondary,
                              height: 1.3,
                            ),
                          ),
                          const SizedBox(height: 16),
                          InkWell(
                            onTap: () {
                              ref.read(bookingProvider.notifier).reset();
                              context.push('/book/category');
                            },
                            borderRadius: BorderRadius.circular(8),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                              decoration: BoxDecoration(
                                border: Border.all(color: context.blColors.accent, width: 1),
                                borderRadius: BorderRadius.circular(8),
                                color: context.blColors.accent.withOpacity(0.1),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    slide['buttonText']!,
                                    style: BLTextStyles.labelSmall.copyWith(
                                      color: context.blColors.accent,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Icon(Icons.arrow_forward_rounded, color: context.blColors.accent, size: 14),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          Positioned(
            bottom: 12,
            left: 0,
            right: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(heroSlides.length, (index) {
                final isActive = index == _activeHeroIndex;
                return GestureDetector(
                  onTap: () {
                    _heroPageController.animateToPage(
                      index,
                      duration: const Duration(milliseconds: 500),
                      curve: Curves.easeInOutCubic,
                    );
                    _startAutoSlide();
                  },
                  child: AnimatedContainer(
                    duration: 300.ms,
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: isActive ? 22 : 8,
                    height: 4,
                    decoration: BoxDecoration(
                      color: isActive ? context.blColors.accent : context.blColors.textMuted.withOpacity(0.4),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 400.ms);
  }

  // ───────────────────────────────────────────────────────────────────────────
  // 3. Quick Actions Grid
  // ───────────────────────────────────────────────────────────────────────────
  Widget _buildQuickActions(BuildContext context, List<Map<String, dynamic>> items) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final cardWidth = (constraints.maxWidth - 24) / 4;
          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: items.map((item) {
              return SizedBox(
                width: cardWidth,
                child: InkWell(
                  onTap: () {
                    if (item['type'] != null) {
                      ref.read(bookingProvider.notifier).reset();
                    }
                    context.push(item['route'] as String);
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: Column(
                    children: [
                      Container(
                        height: 58,
                        width: 58,
                        decoration: BoxDecoration(
                          color: context.blColors.surfaceAlt,
                          shape: BoxShape.circle,
                          border: Border.all(color: context.blColors.accent.withOpacity(0.3), width: 1),
                        ),
                        child: Icon(
                          item['icon'] as IconData,
                          color: context.blColors.accent,
                          size: 24,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        item['title'] as String,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        style: BLTextStyles.bodySmall.copyWith(
                          color: context.blColors.textPrimary,
                          fontWeight: FontWeight.w600,
                          fontSize: 10,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        item['subtitle'] as String,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        style: BLTextStyles.bodySmall.copyWith(
                          color: context.blColors.textMuted,
                          fontSize: 9,
                          height: 1.1,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          );
        },
      ),
    );
  }

  // ───────────────────────────────────────────────────────────────────────────
  // 4. Section NOS CATÉGORIES
  // ───────────────────────────────────────────────────────────────────────────
  Widget _buildCategoriesSection(BuildContext context, List<Map<String, dynamic>> categories, AppStrings strings) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Text(
            strings.t('our_categories').toUpperCase(),
            style: BLTextStyles.headingSmall.copyWith(
              fontSize: 12,
              letterSpacing: 1.4,
              fontWeight: FontWeight.bold,
              color: context.blColors.accent,
            ),
          ),
        ),
        const SizedBox(height: 14),
        SizedBox(
          height: 230,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: categories.length,
            itemBuilder: (context, index) {
              final cat = categories[index];
              final int passengers = cat['passenger_capacity'] ?? 0;
              final int luggage = cat['luggage_capacity'] ?? 0;

              return Container(
                width: 180,
                margin: const EdgeInsets.only(right: 14),
                decoration: BoxDecoration(
                  color: context.blColors.surfaceAlt,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: context.blColors.accent.withOpacity(0.2),
                    width: 0.8,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: InkWell(
                    onTap: () => _showCategoryDetailsSheet(context, cat),
                    splashColor: context.blColors.accent.withOpacity(0.1),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 5,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              Image.asset(
                                cat['image']!,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => Center(
                                  child: Icon(Icons.directions_car, size: 50, color: context.blColors.textMuted),
                                ),
                              ),
                              Positioned(
                                left: 0,
                                right: 0,
                                bottom: 0,
                                height: 40,
                                child: Container(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        context.blColors.surfaceAlt.withOpacity(0),
                                        context.blColors.surfaceAlt,
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          flex: 5,
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      cat['title']!,
                                      style: BLTextStyles.bodySmall.copyWith(
                                        color: context.blColors.textPrimary,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12,
                                        letterSpacing: 0.6,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Row(
                                      children: [
                                        Row(
                                          children: [
                                            Icon(Icons.person_outline, size: 14, color: context.blColors.textSecondary),
                                            const SizedBox(width: 3),
                                            Text(
                                              '$passengers',
                                              style: BLTextStyles.bodySmall.copyWith(
                                                color: context.blColors.textSecondary,
                                                fontSize: 11,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(width: 12),
                                        Row(
                                          children: [
                                            Icon(Icons.work_outline, size: 14, color: context.blColors.textSecondary),
                                            const SizedBox(width: 3),
                                            Text(
                                              '$luggage',
                                              style: BLTextStyles.bodySmall.copyWith(
                                                color: context.blColors.textSecondary,
                                                fontSize: 11,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    RichText(
                                      text: TextSpan(
                                        children: [
                                          TextSpan(
                                            text: strings.t('starting_from'),
                                            style: BLTextStyles.bodySmall.copyWith(
                                              color: context.blColors.textMuted,
                                              fontSize: 9,
                                            ),
                                          ),
                                          TextSpan(
                                            text: cat['price']!,
                                            style: BLTextStyles.bodySmall.copyWith(
                                              color: context.blColors.accent,
                                              fontWeight: FontWeight.bold,
                                              fontSize: 14,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.all(6),
                                      decoration: BoxDecoration(
                                        color: context.blColors.accent.withOpacity(0.15),
                                        shape: BoxShape.circle,
                                      ),
                                      child: Icon(
                                        Icons.arrow_forward_rounded,
                                        color: context.blColors.accent,
                                        size: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  void _showCategoryDetailsSheet(BuildContext context, Map<String, dynamic> cat) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      barrierColor: Colors.black.withOpacity(0.6),
      builder: (sheetContext) => _CategoryDetailsSheet(category: cat),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Bottom Sheet Widget — Détails de la catégorie
// ─────────────────────────────────────────────────────────────────────────────
class _CategoryDetailsSheet extends ConsumerWidget {
  const _CategoryDetailsSheet({required this.category});

  final Map<String, dynamic> category;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(stringsProvider);

    final String title = category['title'] as String;
    final String price = category['price'] as String;
    final String image = category['image'] as String;
    final String description = category['description'] as String;
    final List<String> features = (category['features'] as List).cast<String>();

    return DraggableScrollableSheet(
      initialChildSize: 0.75,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: Theme.of(context).scaffoldBackgroundColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            child: CustomScrollView(
              controller: scrollController,
              physics: const BouncingScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 250,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.asset(
                          image,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Center(
                            child: Icon(Icons.directions_car, size: 72, color: context.blColors.textMuted),
                          ),
                        ),
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 0,
                          height: 90,
                          child: Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Theme.of(context).scaffoldBackgroundColor.withOpacity(0),
                                  Theme.of(context).scaffoldBackgroundColor,
                                ],
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          top: 12,
                          left: 0,
                          right: 0,
                          child: Center(
                            child: Container(
                              width: 40,
                              height: 4,
                              decoration: BoxDecoration(
                                color: context.blColors.textMuted.withOpacity(0.5),
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          top: 16,
                          right: 16,
                          child: InkWell(
                            onTap: () => Navigator.of(context).pop(),
                            borderRadius: BorderRadius.circular(20),
                            child: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.black.withOpacity(0.5),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(Icons.close_rounded, color: context.blColors.textPrimary, size: 18),
                            ),
                          ),
                        ),
                        Positioned(
                          left: 20,
                          right: 20,
                          bottom: 16,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  title,
                                  style: BLTextStyles.displayMedium.copyWith(
                                    color: context.blColors.textPrimary,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 22,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  color: context.blColors.accent.withOpacity(0.15),
                                  borderRadius: BorderRadius.circular(30),
                                  border: Border.all(color: context.blColors.accent.withOpacity(0.4)),
                                ),
                                child: RichText(
                                  text: TextSpan(
                                    children: [
                                      TextSpan(
                                        text: strings.t('from_price'),
                                        style: BLTextStyles.bodySmall.copyWith(color: context.blColors.textMuted, fontSize: 10),
                                      ),
                                      TextSpan(
                                        text: price,
                                        style: BLTextStyles.bodySmall.copyWith(
                                          color: context.blColors.accent,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 15,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(22, 16, 22, 12),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          strings.t('about_this_class').toUpperCase(),
                          style: BLTextStyles.labelSmall.copyWith(
                            color: context.blColors.accent,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.1,
                            fontSize: 11,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          description,
                          style: BLTextStyles.bodySmall.copyWith(
                            color: context.blColors.textSecondary,
                            height: 1.5,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 24),
                        Text(
                          strings.t('whats_included').toUpperCase(),
                          style: BLTextStyles.labelSmall.copyWith(
                            color: context.blColors.accent,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.1,
                            fontSize: 11,
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 22),
                  sliver: SliverList.separated(
                    itemCount: features.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, i) {
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          color: context.blColors.surfaceAlt,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: context.blColors.accent.withOpacity(0.15),
                            width: 0.6,
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(5),
                              decoration: BoxDecoration(
                                color: context.blColors.accent.withOpacity(0.15),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(Icons.check_rounded, color: context.blColors.accent, size: 14),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                features[i],
                                style: BLTextStyles.bodySmall.copyWith(
                                  color: context.blColors.textPrimary,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(22, 24, 22, 28),
                  sliver: SliverToBoxAdapter(
                    child: SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        onPressed: () {
                          ref.read(bookingProvider.notifier).reset();
                          Navigator.of(context).pop();
                          context.push('/book/category', extra: category);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: context.blColors.accent,
                          foregroundColor: Colors.black,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          elevation: 0,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              '${strings.t('book_class')} $title',
                              style: BLTextStyles.bodySmall.copyWith(
                                color: Colors.black,
                                fontWeight: FontWeight.bold,
                                fontSize: 13.5,
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Icon(Icons.arrow_forward_rounded, size: 16),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}