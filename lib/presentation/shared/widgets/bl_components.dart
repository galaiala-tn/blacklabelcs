import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/i18n/app_strings.dart';

// --- PALETTE DE COULEURS BLACK & GOLD LUXE ---
class AppGoldTheme {
  static const Color background = Color(0xFF0C0C0C);       // Noir profond
  static const Color cardBackground = Color(0xFF161616);   // Noir carte
  static const Color cardBorder = Color(0xFF222222);       // Bordure carte subtile
  static const Color elevatedBackground = Color(0xFF1F1F1F); // Fond élevé
  static const Color goldAccent = Color(0xFFD4AF37);       // Or métallisé principal
  static const Color goldMuted = Color(0xFFC5A059);        // Or doux / bordures
  static const Color goldLight = Color(0xFFF3E5AB);        // Or clair
  static const Color textPrimary = Color(0xFFEEEEEE);      // Blanc cassé
  static const Color textSecondary = Color(0xFF8E8E93);    // Gris secondaire
  static const Color textMuted = Color(0xFF636366);        // Gris discret
  static const Color error = Color(0xFFE57373);            // Rouge erreur
}

// ─────────────────────────────────────────────
// BLButton — primary gold CTA with shimmer effect
// ─────────────────────────────────────────────
class BLButton extends StatefulWidget {
  final String label;
  final VoidCallback? onTap;
  final bool loading;
  final bool outlined;
  final Widget? leadingIcon;
  final double height;

  const BLButton({
    super.key,
    required this.label,
    this.onTap,
    this.loading = false,
    this.outlined = false,
    this.leadingIcon,
    this.height = 54,
  });

  @override
  State<BLButton> createState() => _BLButtonState();
}

class _BLButtonState extends State<BLButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap?.call();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 120),
        child: Container(
          height: widget.height,
          decoration: widget.outlined
              ? BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppGoldTheme.goldAccent, width: 1.5),
                )
              : BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  gradient: const LinearGradient(
                    colors: [AppGoldTheme.goldAccent, AppGoldTheme.goldMuted],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
          child: Center(
            child: widget.loading
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      color: AppGoldTheme.background,
                      strokeWidth: 2,
                    ),
                  )
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (widget.leadingIcon != null) ...[
                        widget.leadingIcon!,
                        const SizedBox(width: 8),
                      ],
                      Text(
                        widget.label.toUpperCase(),
                        style: TextStyle(
                          fontFamily: 'Montserrat',
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.2,
                          color: widget.outlined ? AppGoldTheme.goldAccent : AppGoldTheme.background,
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

// ─────────────────────────────────────────────
// BLCard
// ─────────────────────────────────────────────
class BLCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final bool goldBorder;
  final VoidCallback? onTap;
  final double radius;

  const BLCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.goldBorder = false,
    this.onTap,
    this.radius = 16,
  });

  @override
  Widget build(BuildContext context) {
    final decoration = BoxDecoration(
      color: AppGoldTheme.cardBackground,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
        color: goldBorder ? AppGoldTheme.goldAccent : AppGoldTheme.cardBorder,
        width: goldBorder ? 1.0 : 0.8,
      ),
      boxShadow: goldBorder
          ? [
              BoxShadow(
                color: AppGoldTheme.goldAccent.withOpacity(0.15),
                blurRadius: 10,
                spreadRadius: 1,
              )
            ]
          : [
              BoxShadow(
                color: Colors.black.withOpacity(0.3),
                blurRadius: 6,
                offset: const Offset(0, 3),
              )
            ],
    );

    final content = Container(
      decoration: decoration,
      padding: padding,
      child: child,
    );

    if (onTap != null) {
      return GestureDetector(
        onTap: onTap,
        child: content,
      );
    }
    return content;
  }
}

// ─────────────────────────────────────────────
// BLTextField
// ─────────────────────────────────────────────
class BLTextField extends StatelessWidget {
  final String label;
  final String? hint;
  final TextEditingController? controller;
  final bool obscure;
  final TextInputType? keyboardType;
  final Widget? suffix;
  final Widget? prefix;
  final String? Function(String?)? validator;
  final void Function(String)? onChanged;
  final int maxLines;
  final bool readOnly;
  final VoidCallback? onTap;

  const BLTextField({
    super.key,
    required this.label,
    this.hint,
    this.controller,
    this.obscure = false,
    this.keyboardType,
    this.suffix,
    this.prefix,
    this.validator,
    this.onChanged,
    this.maxLines = 1,
    this.readOnly = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: AppGoldTheme.textSecondary,
            fontSize: 12,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.8,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          obscureText: obscure,
          keyboardType: keyboardType,
          validator: validator,
          onChanged: onChanged,
          maxLines: maxLines,
          readOnly: readOnly,
          onTap: onTap,
          style: const TextStyle(
            color: AppGoldTheme.textPrimary,
            fontSize: 14,
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(
              color: AppGoldTheme.textMuted,
              fontSize: 14,
            ),
            filled: true,
            fillColor: AppGoldTheme.cardBackground,
            suffixIcon: suffix,
            prefixIcon: prefix,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppGoldTheme.cardBorder, width: 0.8),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppGoldTheme.goldAccent, width: 1.0),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppGoldTheme.error, width: 0.8),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppGoldTheme.error, width: 1.0),
            ),
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────
// BLStatusBadge — colored pill for reservation status
// ─────────────────────────────────────────────
class BLStatusBadge extends ConsumerWidget {
  final String status;
  const BLStatusBadge({super.key, required this.status});

  static const _colors = {
    'pending': Color(0xFF777777),
    'confirmed': AppGoldTheme.goldAccent,
    'chauffeur_assigned': Color(0xFF42A5F5),
    'on_the_way': Color(0xFF66BB6A),
    'arrived': Color(0xFF26C6DA),
    'in_progress': Color(0xFF26C6DA),
    'completed': Color(0xFF4CAF50),
    'cancelled': AppGoldTheme.error,
  };

  static const _labelKeys = {
    'pending': 'status_pending',
    'confirmed': 'status_confirmed',
    'chauffeur_assigned': 'status_chauffeur_assigned',
    'on_the_way': 'status_on_the_way',
    'arrived': 'status_arrived',
    'in_progress': 'status_in_progress',
    'completed': 'status_completed',
    'cancelled': 'status_cancelled',
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(stringsProvider);
    final color = _colors[status] ?? AppGoldTheme.textMuted;
    final labelKey = _labelKeys[status];
    final label = labelKey != null ? strings.t(labelKey) : status;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.4), width: 0.5),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// BLGoldDivider
// ─────────────────────────────────────────────
class BLGoldDivider extends StatelessWidget {
  const BLGoldDivider({super.key});

  @override
  Widget build(BuildContext context) => Container(
        height: 1,
        decoration: const BoxDecoration(
          gradient: LinearGradient(colors: [
            Colors.transparent,
            AppGoldTheme.goldMuted,
            Colors.transparent,
          ]),
        ),
      );
}

// ─────────────────────────────────────────────
// BLPriceDisplay — the big price shown on booking summary
// ─────────────────────────────────────────────
class BLPriceDisplay extends StatelessWidget {
  final double amount;
  final String? label;
  const BLPriceDisplay({super.key, required this.amount, this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (label != null)
          Text(
            label!,
            style: const TextStyle(
              color: AppGoldTheme.textSecondary,
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
        if (label != null) const SizedBox(height: 4),
        Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.only(top: 6),
              child: Text(
                '€',
                style: TextStyle(
                  color: AppGoldTheme.goldAccent,
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Text(
              amount.toStringAsFixed(2).split('.')[0],
              style: const TextStyle(
                color: AppGoldTheme.textPrimary,
                fontSize: 36,
                fontWeight: FontWeight.w700,
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                '.${amount.toStringAsFixed(2).split('.')[1]}',
                style: const TextStyle(
                  color: AppGoldTheme.goldAccent,
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────
// BLLoadingOverlay
// ─────────────────────────────────────────────
class BLLoadingOverlay extends StatelessWidget {
  final String? message;
  const BLLoadingOverlay({super.key, this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black.withOpacity(0.75),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              width: 48,
              height: 48,
              child: CircularProgressIndicator(
                color: AppGoldTheme.goldAccent,
                strokeWidth: 2,
              ),
            ),
            if (message != null) ...[
              const SizedBox(height: 20),
              Text(
                message!,
                style: const TextStyle(
                  color: AppGoldTheme.textPrimary,
                  fontSize: 14,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ],
        ),
      ),
    ).animate().fadeIn(duration: 200.ms);
  }
}

// ─────────────────────────────────────────────
// BLAppBar — consistent top bar
// ─────────────────────────────────────────────
class BLAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final bool showBack;
  final List<Widget>? actions;

  const BLAppBar({
    super.key,
    required this.title,
    this.showBack = true,
    this.actions,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      title: Text(
        title.toUpperCase(),
        style: const TextStyle(
          color: AppGoldTheme.textPrimary,
          fontSize: 13,
          letterSpacing: 2.0,
          fontWeight: FontWeight.w400,
        ),
      ),
      centerTitle: true,
      backgroundColor: AppGoldTheme.background,
      elevation: 0,
      scrolledUnderElevation: 0,
      leading: showBack
          ? IconButton(
              icon: const Icon(
                Icons.arrow_back_ios_new_rounded,
                color: AppGoldTheme.textPrimary,
                size: 18,
              ),
              onPressed: () => Navigator.of(context).pop(),
            )
          : null,
      automaticallyImplyLeading: showBack,
      actions: actions,
    );
  }
}