// import 'package:flutter/material.dart';
// import 'package:flutter_riverpod/flutter_riverpod.dart';
// import 'package:flutter_stripe/flutter_stripe.dart' as stripe;
// import 'package:url_launcher/url_launcher.dart';

// import '../../data/models/models.dart';
// import '../../providers/providers.dart';

// // --- PALETTE DE COULEURS BLACK & GOLD LUXE ---
// class AppGoldTheme {
//   static const Color background = Color(0xFF0C0C0C);       // Noir profond
//   static const Color cardBackground = Color(0xFF161616);   // Noir carte
//   static const Color cardBorder = Color(0xFF222222);       // Bordure subtile
//   static const Color elevatedBackground = Color(0xFF1F1F1F); // Fond éléments secondaires
//   static const Color goldAccent = Color(0xFFD4AF37);       // Or principal
//   static const Color goldSubtle = Color(0xFFC5A059);       // Or pour textes fins
//   static const Color goldLight = Color(0xFFF3E5AB);        // Or clair (sélections)
//   static const Color textPrimary = Color(0xFFEEEEEE);      // Blanc cassé
//   static const Color textSecondary = Color(0xFF8E8E93);    // Gris secondaire
//   static const Color textMuted = Color(0xFF636366);        // Gris foncé/discret
//   static const Color dividerColor = Color(0xFF222222);     // Séparateurs fins
  
//   // Couleurs de statut
//   static const Color success = Color(0xFF4CAF50);          // Vert confirmation
//   static const Color warning = Color(0xFFFFB74D);          // Orange en attente
//   static const Color error = Color(0xFFE53935);            // Rouge d'erreur
//   static const Color routeEnd = Color(0xFF9E9E9E);         // Couleur fin de trajet
// }

// class ReservationDetailScreen extends ConsumerWidget {
//   final String id;
//   const ReservationDetailScreen({super.key, required this.id});

//   Future<void> _makePhoneCall(String phoneNumber) async {
//     final Uri launchUri = Uri(scheme: 'tel', path: phoneNumber);
//     if (await canLaunchUrl(launchUri)) {
//       await launchUrl(launchUri);
//     }
//   }

//   @override
//   Widget build(BuildContext context, WidgetRef ref) {
//     final reservationAsync = ref.watch(reservationDetailProvider(id));

//     return Scaffold(
//       backgroundColor: AppGoldTheme.background,
//       appBar: _buildAppBar(context),
//       body: reservationAsync.when(
//         data: (r) {
//           final hasChauffeur = r.chauffeurName != null || r.chauffeurId != null;
          
//           final subtotal = r.basePrice + r.stopsPrice + r.optionsPrice;
//           const taxMultiplier = 1.20; // 20% TVA
//           final totalPrice = r.totalPrice;
//           final taxAmount = totalPrice - subtotal;
//           final hasTaxBreakdown = taxAmount > 0.01;

//           return SafeArea(
//             child: ListView(
//               padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
//               children: [
//                 // === EN-TÊTE : Code Référence + Statut ===
//                 _buildHeader(r.referenceCode, r.status),

//                 const SizedBox(height: 20),

//                 // === CARTE CHAUFFEUR ===
//                 if (hasChauffeur) ...[
//                   _buildDriverCard(
//                     name: r.chauffeurName ?? 'Chauffeur assigné',
//                     phone: r.chauffeurPhone,
//                     avatarUrl: r.chauffeurAvatarUrl,
//                   ),
//                   const SizedBox(height: 16),
//                 ],

//                 // === CARTE ITINÉRAIRE & TRAJET ===
//                 _buildItineraryCard(
//                   categoryName: r.category?.displayName,
//                   pickupAddress: r.pickupAddress,
//                   destinationAddress: r.destinationAddress,
//                   scheduledAt: r.scheduledAt,
//                   distanceKm: r.distanceKm,
//                   bookedHours: r.bookedHours,
//                 ),

//                 const SizedBox(height: 16),

//                 // === CARTE DÉTAIL DES TARIFS ===
//                 _buildPricingCard(
//                   basePrice: r.basePrice,
//                   stopsPrice: r.stopsPrice,
//                   optionsPrice: r.optionsPrice,
//                   subtotal: subtotal,
//                   taxMultiplier: taxMultiplier,
//                   taxAmount: taxAmount,
//                   totalPrice: totalPrice,
//                   showTaxBreakdown: hasTaxBreakdown,
//                 ),

//                 // === SECTION POURBOIRE ===
//                 if (r.isCompleted) ...[
//                   const SizedBox(height: 20),
//                   _TipSection(reservationId: r.id),
//                 ],
//               ],
//             ),
//           );
//         },
//         loading: () => const Center(
//           child: CircularProgressIndicator(
//             color: AppGoldTheme.goldAccent,
//             strokeWidth: 2.0,
//           ),
//         ),
//         error: (e, _) => const Center(
//           child: Column(
//             mainAxisAlignment: MainAxisAlignment.center,
//             children: [
//               Icon(Icons.error_outline_rounded, color: AppGoldTheme.goldAccent, size: 40),
//               SizedBox(height: 12),
//               Text(
//                 'Impossible de charger les détails du trajet',
//                 style: TextStyle(
//                   color: AppGoldTheme.textSecondary,
//                   fontSize: 14,
//                 ),
//               ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }

//   PreferredSizeWidget _buildAppBar(BuildContext context) {
//     return AppBar(
//       backgroundColor: AppGoldTheme.background,
//       elevation: 0,
//       scrolledUnderElevation: 0,
//       centerTitle: true,
//       leading: IconButton(
//         onPressed: () => Navigator.of(context).pop(),
//         icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18, color: AppGoldTheme.textPrimary),
//       ),
//       title: const Text(
//         'DÉTAILS DU TRAJET',
//         style: TextStyle(
//           color: AppGoldTheme.textPrimary,
//           letterSpacing: 2.0,
//           fontWeight: FontWeight.w400,
//           fontSize: 13,
//         ),
//       ),
//     );
//   }

//   Widget _buildHeader(String referenceCode, String status) {
//     final statusColor = _getStatusColor(status);
//     final statusText = _getStatusText(status);

//     return Container(
//       padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
//       decoration: BoxDecoration(
//         color: AppGoldTheme.cardBackground,
//         borderRadius: BorderRadius.circular(12),
//         border: Border.all(color: AppGoldTheme.cardBorder, width: 1),
//       ),
//       child: Row(
//         mainAxisAlignment: MainAxisAlignment.spaceBetween,
//         children: [
//           Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               const Text(
//                 'RÉFÉRENCE',
//                 style: TextStyle(
//                   color: AppGoldTheme.textSecondary,
//                   fontSize: 8,
//                   letterSpacing: 1.0,
//                 ),
//               ),
//               const SizedBox(height: 2),
//               Text(
//                 referenceCode,
//                 style: const TextStyle(
//                   color: AppGoldTheme.textPrimary,
//                   fontWeight: FontWeight.w600,
//                   letterSpacing: 0.5,
//                   fontSize: 15,
//                 ),
//               ),
//             ],
//           ),
//           Container(
//             padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
//             decoration: BoxDecoration(
//               color: statusColor.withOpacity(0.12),
//               borderRadius: BorderRadius.circular(8),
//               border: Border.all(color: statusColor.withOpacity(0.3), width: 0.8),
//             ),
//             child: Text(
//               statusText.toUpperCase(),
//               style: TextStyle(
//                 color: statusColor,
//                 fontSize: 10,
//                 fontWeight: FontWeight.w700,
//                 letterSpacing: 1.0,
//               ),
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildDriverCard({
//     required String name,
//     String? phone,
//     String? avatarUrl,
//   }) {
//     return Container(
//       padding: const EdgeInsets.all(16),
//       decoration: _cardDecoration(),
//       child: Row(
//         children: [
//           _ChauffeurAvatar(avatarUrl: avatarUrl, radius: 24),
//           const SizedBox(width: 14),
//           Expanded(
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 const Text(
//                   'VOTRE CHAUFFEUR',
//                   style: TextStyle(
//                     color: AppGoldTheme.goldSubtle,
//                     fontSize: 9,
//                     letterSpacing: 1.2,
//                     fontWeight: FontWeight.w600,
//                   ),
//                 ),
//                 const SizedBox(height: 4),
//                 Text(
//                   name,
//                   style: const TextStyle(
//                     color: AppGoldTheme.textPrimary,
//                     fontWeight: FontWeight.w500,
//                     fontSize: 15,
//                   ),
//                 ),
//               ],
//             ),
//           ),
//           if (phone != null && phone.isNotEmpty)
//             Material(
//               color: Colors.transparent,
//               child: InkWell(
//                 borderRadius: BorderRadius.circular(20),
//                 onTap: () => _makePhoneCall(phone),
//                 child: Container(
//                   padding: const EdgeInsets.all(12),
//                   decoration: BoxDecoration(
//                     color: AppGoldTheme.elevatedBackground,
//                     shape: BoxShape.circle,
//                     border: Border.all(color: AppGoldTheme.goldAccent.withOpacity(0.5), width: 0.8),
//                   ),
//                   child: const Icon(
//                     Icons.phone_rounded,
//                     size: 18,
//                     color: AppGoldTheme.goldAccent,
//                   ),
//                 ),
//               ),
//             ),
//         ],
//       ),
//     );
//   }

//   Widget _buildItineraryCard({
//     String? categoryName,
//     required String pickupAddress,
//     String? destinationAddress,
//     required DateTime scheduledAt,
//     double? distanceKm,
//     int? bookedHours,
//   }) {
//     final hasDestination = destinationAddress != null && destinationAddress.isNotEmpty;

//     return Container(
//       padding: const EdgeInsets.all(18),
//       decoration: _cardDecoration(),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           if (categoryName != null && categoryName.isNotEmpty) ...[
//             Row(
//               mainAxisAlignment: MainAxisAlignment.spaceBetween,
//               children: [
//                 Text(
//                   categoryName.toUpperCase(),
//                   style: const TextStyle(
//                     color: AppGoldTheme.goldSubtle,
//                     fontSize: 10,
//                     letterSpacing: 1.5,
//                     fontWeight: FontWeight.w700,
//                   ),
//                 ),
//                 const Icon(Icons.directions_car_rounded, size: 16, color: AppGoldTheme.goldAccent),
//               ],
//             ),
//             const SizedBox(height: 16),
//           ],

//           // Visualisation de l'itinéraire
//           Stack(
//             children: [
//               // Ligne verticale connectant Départ et Arrivée
//               Positioned(
//                 left: 7,
//                 top: 14,
//                 bottom: 14,
//                 child: Container(
//                   width: 1.5,
//                   color: AppGoldTheme.dividerColor,
//                 ),
//               ),
//               Column(
//                 children: [
//                   _ItineraryRow(
//                     isStart: true,
//                     label: 'DÉPART',
//                     address: pickupAddress,
//                   ),
//                   const SizedBox(height: 16),
//                   _ItineraryRow(
//                     isStart: false,
//                     label: hasDestination ? 'ARRIVÉE' : 'SERVICE HORAIRE',
//                     address: hasDestination ? destinationAddress! : '${bookedHours ?? 1} Heure(s) de mise à disposition',
//                   ),
//                 ],
//               ),
//             ],
//           ),

//           const SizedBox(height: 18),
//           const Divider(height: 1, color: AppGoldTheme.dividerColor),
//           const SizedBox(height: 14),

//           // Date et Distance
//           Row(
//             children: [
//               const Icon(Icons.access_time_rounded, size: 14, color: AppGoldTheme.goldAccent),
//               const SizedBox(width: 8),
//               Text(
//                 _formatDateTime(scheduledAt),
//                 style: const TextStyle(
//                   color: AppGoldTheme.textPrimary,
//                   fontSize: 12,
//                   fontWeight: FontWeight.w500,
//                 ),
//               ),
//               const Spacer(),
//               if (distanceKm != null)
//                 Container(
//                   padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
//                   decoration: BoxDecoration(
//                     color: AppGoldTheme.elevatedBackground,
//                     borderRadius: BorderRadius.circular(6),
//                     border: Border.all(color: AppGoldTheme.cardBorder, width: 0.8),
//                   ),
//                   child: Text(
//                     '${distanceKm.toStringAsFixed(0)} km',
//                     style: const TextStyle(
//                       color: AppGoldTheme.textSecondary,
//                       fontSize: 11,
//                       fontWeight: FontWeight.w500,
//                     ),
//                   ),
//                 ),
//             ],
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildPricingCard({
//     required double basePrice,
//     required double stopsPrice,
//     required double optionsPrice,
//     required double subtotal,
//     required double taxMultiplier,
//     required double taxAmount,
//     required double totalPrice,
//     required bool showTaxBreakdown,
//   }) {
//     return Container(
//       padding: const EdgeInsets.all(18),
//       decoration: _cardDecoration(),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           const Text(
//             'RÉCAPITULATIF DU TARIF',
//             style: TextStyle(
//               color: AppGoldTheme.textSecondary,
//               fontSize: 9,
//               letterSpacing: 1.2,
//               fontWeight: FontWeight.w600,
//             ),
//           ),
//           const SizedBox(height: 12),
//           _PriceLine('Tarif de base', basePrice),
//           if (stopsPrice > 0) _PriceLine('Arrêts supplémentaires', stopsPrice),
//           if (optionsPrice > 0) _PriceLine('Options à bord', optionsPrice),

//           const Padding(
//             padding: EdgeInsets.symmetric(vertical: 8),
//             child: Divider(height: 1, color: AppGoldTheme.dividerColor),
//           ),

//           _PriceLine('Sous-total HT', subtotal),

//           if (showTaxBreakdown) ...[
//             _PriceLine(
//               'TVA (${((taxMultiplier - 1) * 100).toStringAsFixed(0)}%)',
//               taxAmount,
//               muted: true,
//             ),
//           ],

//           const Padding(
//             padding: EdgeInsets.symmetric(vertical: 8),
//             child: Divider(height: 1, color: AppGoldTheme.goldAccent),
//           ),

//           _PriceLine('Total TTC', totalPrice, isTotal: true),
//         ],
//       ),
//     );
//   }

//   BoxDecoration _cardDecoration() {
//     return BoxDecoration(
//       color: AppGoldTheme.cardBackground,
//       borderRadius: BorderRadius.circular(16),
//       border: Border.all(color: AppGoldTheme.cardBorder, width: 1),
//       boxShadow: [
//         BoxShadow(
//           color: Colors.black.withOpacity(0.5),
//           blurRadius: 10,
//           offset: const Offset(0, 4),
//         ),
//       ],
//     );
//   }

//   Color _getStatusColor(String status) {
//     switch (status.toLowerCase()) {
//       case 'confirmed':
//       case 'confirmée':
//         return AppGoldTheme.goldAccent;
//       case 'completed':
//       case 'terminée':
//         return AppGoldTheme.success;
//       case 'pending':
//       case 'en attente':
//         return AppGoldTheme.warning;
//       case 'cancelled':
//       case 'annulée':
//         return AppGoldTheme.error;
//       default:
//         return AppGoldTheme.goldAccent;
//     }
//   }

//   String _getStatusText(String status) {
//     switch (status.toLowerCase()) {
//       case 'confirmed':
//         return 'Confirmée';
//       case 'pending':
//         return 'En attente';
//       case 'cancelled':
//         return 'Annulée';
//       case 'completed':
//         return 'Terminée';
//       default:
//         return status;
//     }
//   }

//   String _formatDateTime(DateTime dt) {
//     const months = ['Jan', 'Fév', 'Mar', 'Avr', 'Mai', 'Juin', 'Juil', 'Août', 'Sep', 'Oct', 'Nov', 'Déc'];
//     final hour = dt.hour.toString().padLeft(2, '0');
//     final minute = dt.minute.toString().padLeft(2, '0');
//     return '${dt.day} ${months[dt.month - 1]} ${dt.year} • $hour:$minute';
//   }
// }

// // === ITINERARY ROW AVEC INDICATEUR ===
// class _ItineraryRow extends StatelessWidget {
//   final bool isStart;
//   final String label;
//   final String address;

//   const _ItineraryRow({
//     required this.isStart,
//     required this.label,
//     required this.address,
//   });

//   @override
//   Widget build(BuildContext context) {
//     return Row(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         Container(
//           margin: const EdgeInsets.only(top: 3),
//           width: 15,
//           height: 15,
//           decoration: BoxDecoration(
//             color: isStart ? AppGoldTheme.goldAccent : AppGoldTheme.cardBackground,
//             shape: BoxShape.circle,
//             border: Border.all(
//               color: isStart ? AppGoldTheme.goldAccent : AppGoldTheme.routeEnd,
//               width: 3,
//             ),
//           ),
//         ),
//         const SizedBox(width: 12),
//         Expanded(
//           child: Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               Text(
//                 label,
//                 style: TextStyle(
//                   color: isStart ? AppGoldTheme.goldAccent : AppGoldTheme.textSecondary,
//                   fontSize: 9,
//                   letterSpacing: 1.0,
//                   fontWeight: FontWeight.w600,
//                 ),
//               ),
//               const SizedBox(height: 2),
//               Text(
//                 address,
//                 style: const TextStyle(
//                   color: AppGoldTheme.textPrimary,
//                   fontSize: 13,
//                   fontWeight: FontWeight.w400,
//                 ),
//               ),
//             ],
//           ),
//         ),
//       ],
//     );
//   }
// }

// // === CHAUFFEUR AVATAR ===
// class _ChauffeurAvatar extends StatefulWidget {
//   final String? avatarUrl;
//   final double radius;
//   const _ChauffeurAvatar({required this.avatarUrl, required this.radius});

//   @override
//   State<_ChauffeurAvatar> createState() => _ChauffeurAvatarState();
// }

// class _ChauffeurAvatarState extends State<_ChauffeurAvatar> {
//   bool _hasError = false;

//   @override
//   void didUpdateWidget(covariant _ChauffeurAvatar oldWidget) {
//     super.didUpdateWidget(oldWidget);
//     if (oldWidget.avatarUrl != widget.avatarUrl) {
//       _hasError = false;
//     }
//   }

//   @override
//   Widget build(BuildContext context) {
//     final url = widget.avatarUrl;
//     final showImage = url != null && url.isNotEmpty && !_hasError;

//     return Container(
//       decoration: BoxDecoration(
//         shape: BoxShape.circle,
//         border: Border.all(color: AppGoldTheme.goldAccent.withOpacity(0.5), width: 1.0),
//       ),
//       child: CircleAvatar(
//         radius: widget.radius,
//         backgroundColor: AppGoldTheme.elevatedBackground,
//         child: showImage
//             ? ClipOval(
//                 child: Image.network(
//                   url,
//                   width: widget.radius * 2,
//                   height: widget.radius * 2,
//                   fit: BoxFit.cover,
//                   errorBuilder: (context, error, stackTrace) {
//                     WidgetsBinding.instance.addPostFrameCallback((_) {
//                       if (mounted) setState(() => _hasError = true);
//                     });
//                     return Icon(Icons.person_rounded, size: widget.radius * 1.1, color: AppGoldTheme.goldAccent);
//                   },
//                 ),
//               )
//             : Icon(Icons.person_rounded, size: widget.radius * 1.1, color: AppGoldTheme.goldAccent),
//       ),
//     );
//   }
// }

// // === PRICE LINE ===
// class _PriceLine extends StatelessWidget {
//   final String label;
//   final double value;
//   final bool isTotal;
//   final bool muted;

//   const _PriceLine(
//     this.label,
//     this.value, {
//     this.isTotal = false,
//     this.muted = false,
//   });

//   @override
//   Widget build(BuildContext context) {
//     return Padding(
//       padding: const EdgeInsets.symmetric(vertical: 4),
//       child: Row(
//         mainAxisAlignment: MainAxisAlignment.spaceBetween,
//         children: [
//           Text(
//             label,
//             style: TextStyle(
//               color: isTotal
//                   ? AppGoldTheme.textPrimary
//                   : (muted ? AppGoldTheme.textMuted : AppGoldTheme.textSecondary),
//               fontWeight: isTotal ? FontWeight.w600 : FontWeight.w400,
//               fontSize: isTotal ? 14 : (muted ? 12 : 13),
//             ),
//           ),
//           Text(
//             '${value.toStringAsFixed(0)} €',
//             style: TextStyle(
//               color: isTotal ? AppGoldTheme.goldAccent : (muted ? AppGoldTheme.textMuted : AppGoldTheme.textPrimary),
//               fontWeight: isTotal ? FontWeight.w700 : FontWeight.w500,
//               fontSize: isTotal ? 18 : (muted ? 12 : 13),
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }

// // === TIP SECTION ===
// class _TipSection extends ConsumerWidget {
//   final String reservationId;
//   const _TipSection({required this.reservationId});

//   @override
//   Widget build(BuildContext context, WidgetRef ref) {
//     final tipAsync = ref.watch(tipForReservationProvider(reservationId));

//     return tipAsync.when(
//       loading: () => const SizedBox.shrink(),
//       error: (_, __) => const SizedBox.shrink(),
//       data: (tip) {
//         final alreadyTipped = tip != null && tip.status == 'paid';

//         if (alreadyTipped) {
//           return Container(
//             padding: const EdgeInsets.all(16),
//             decoration: BoxDecoration(
//               color: AppGoldTheme.cardBackground,
//               borderRadius: BorderRadius.circular(16),
//               border: Border.all(color: AppGoldTheme.cardBorder, width: 1),
//             ),
//             child: Row(
//               children: [
//                 const Icon(Icons.star_rounded, size: 20, color: AppGoldTheme.goldAccent),
//                 const SizedBox(width: 10),
//                 Text(
//                   'Pourboire de ${tip.amount.toStringAsFixed(0)} €',
//                   style: const TextStyle(
//                     color: AppGoldTheme.textPrimary,
//                     fontWeight: FontWeight.w500,
//                   ),
//                 ),
//                 const Spacer(),
//                 Container(
//                   padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
//                   decoration: BoxDecoration(
//                     color: AppGoldTheme.success.withOpacity(0.15),
//                     borderRadius: BorderRadius.circular(6),
//                   ),
//                   child: const Text(
//                     'ENVOYÉ',
//                     style: TextStyle(
//                       color: AppGoldTheme.success,
//                       fontSize: 9,
//                       fontWeight: FontWeight.w700,
//                     ),
//                   ),
//                 ),
//               ],
//             ),
//           );
//         }

//         return ElevatedButton(
//           style: ElevatedButton.styleFrom(
//             backgroundColor: AppGoldTheme.goldAccent,
//             foregroundColor: AppGoldTheme.background,
//             padding: const EdgeInsets.symmetric(vertical: 16),
//             shape: RoundedRectangleBorder(
//               borderRadius: BorderRadius.circular(14),
//             ),
//             elevation: 0,
//           ),
//           onPressed: () => _showTipSheet(context, ref, reservationId),
//           child: const Row(
//             mainAxisAlignment: MainAxisAlignment.center,
//             children: [
//               Icon(Icons.favorite_rounded, size: 18),
//               SizedBox(width: 8),
//               Text(
//                 'AJOUTER UN POURBOIRE',
//                 style: TextStyle(
//                   fontSize: 11,
//                   letterSpacing: 1.2,
//                   fontWeight: FontWeight.w700,
//                 ),
//               ),
//             ],
//           ),
//         );
//       },
//     );
//   }

//   void _showTipSheet(BuildContext context, WidgetRef ref, String reservationId) {
//     showModalBottomSheet(
//       context: context,
//       backgroundColor: AppGoldTheme.cardBackground,
//       isScrollControlled: true,
//       shape: const RoundedRectangleBorder(
//         borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
//       ),
//       builder: (_) => _TipBottomSheet(reservationId: reservationId),
//     );
//   }
// }

// // === TIP BOTTOM SHEET ===
// class _TipBottomSheet extends ConsumerStatefulWidget {
//   final String reservationId;
//   const _TipBottomSheet({required this.reservationId});

//   @override
//   ConsumerState<_TipBottomSheet> createState() => _TipBottomSheetState();
// }

// class _TipBottomSheetState extends ConsumerState<_TipBottomSheet> {
//   static const _quickAmounts = [5.0, 10.0, 20.0];

//   double? _selectedAmount;
//   final _customController = TextEditingController();
//   bool _submitting = false;
//   String? _error;

//   double? get _amount {
//     if (_selectedAmount != null) return _selectedAmount;
//     final parsed = double.tryParse(_customController.text.trim().replaceAll(',', '.'));
//     return (parsed != null && parsed > 0) ? parsed : null;
//   }

//   Future<void> _submit() async {
//     final amount = _amount;
//     if (amount == null) {
//       setState(() => _error = 'Montant invalide');
//       return;
//     }

//     setState(() {
//       _submitting = true;
//       _error = null;
//     });

//     try {
//       final clientSecret = await ref
//           .read(tipProvider.notifier)
//           .startTip(widget.reservationId, amount);

//       await stripe.Stripe.instance.initPaymentSheet(
//         paymentSheetParameters: stripe.SetupPaymentSheetParameters(
//           paymentIntentClientSecret: clientSecret,
//           merchantDisplayName: 'BlackLabel',
//         ),
//       );
//       await stripe.Stripe.instance.presentPaymentSheet();

//       await ref.read(tipProvider.notifier).confirmed(widget.reservationId);

//       if (!mounted) return;
//       Navigator.of(context).pop();
//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(
//           content: Text(
//             'Merci pour votre pourboire de ${amount.toStringAsFixed(0)} € !',
//             style: const TextStyle(color: AppGoldTheme.textPrimary),
//           ),
//           backgroundColor: AppGoldTheme.elevatedBackground,
//           behavior: SnackBarBehavior.floating,
//           shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
//         ),
//       );
//     } on stripe.StripeException catch (e) {
//       if (e.error.code == stripe.FailureCode.Canceled) {
//         setState(() => _submitting = false);
//         return;
//       }
//       setState(() {
//         _error = e.error.localizedMessage ?? 'Paiement échoué';
//         _submitting = false;
//       });
//     } catch (e) {
//       setState(() {
//         _error = 'Erreur lors du traitement. Réessayez.';
//         _submitting = false;
//       });
//     }
//   }

//   @override
//   void dispose() {
//     _customController.dispose();
//     super.dispose();
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Padding(
//       padding: EdgeInsets.only(
//         left: 24,
//         right: 24,
//         top: 28,
//         bottom: MediaQuery.of(context).viewInsets.bottom + 28,
//       ),
//       child: Column(
//         mainAxisSize: MainAxisSize.min,
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           const Text(
//             'Ajouter un pourboire',
//             style: TextStyle(
//               color: AppGoldTheme.textPrimary,
//               fontWeight: FontWeight.w600,
//               fontSize: 18,
//             ),
//           ),
//           const SizedBox(height: 4),
//           const Text(
//             'L\'intégralité du montant sera directement reversée au chauffeur.',
//             style: TextStyle(
//               color: AppGoldTheme.textSecondary,
//               fontSize: 12,
//             ),
//           ),
//           const SizedBox(height: 20),

//           // Boutons de montants rapides
//           Row(
//             children: _quickAmounts.map((amount) {
//               final selected = _selectedAmount == amount;
//               return Expanded(
//                 child: Padding(
//                   padding: const EdgeInsets.symmetric(horizontal: 4),
//                   child: InkWell(
//                     borderRadius: BorderRadius.circular(12),
//                     onTap: () => setState(() {
//                       _selectedAmount = amount;
//                       _customController.clear();
//                       _error = null;
//                     }),
//                     child: Container(
//                       padding: const EdgeInsets.symmetric(vertical: 14),
//                       alignment: Alignment.center,
//                       decoration: BoxDecoration(
//                         borderRadius: BorderRadius.circular(12),
//                         color: selected ? AppGoldTheme.goldAccent : AppGoldTheme.elevatedBackground,
//                         border: Border.all(
//                           color: selected ? AppGoldTheme.goldLight : AppGoldTheme.cardBorder,
//                           width: 0.8,
//                         ),
//                       ),
//                       child: Text(
//                         '${amount.toStringAsFixed(0)} €',
//                         style: TextStyle(
//                           color: selected ? AppGoldTheme.background : AppGoldTheme.textPrimary,
//                           fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
//                         ),
//                       ),
//                     ),
//                   ),
//                 ),
//               );
//             }).toList(),
//           ),

//           const SizedBox(height: 14),

//           // Champ Montant personnalisable
//           Container(
//             decoration: BoxDecoration(
//               color: AppGoldTheme.elevatedBackground,
//               borderRadius: BorderRadius.circular(12),
//               border: Border.all(color: AppGoldTheme.cardBorder, width: 0.8),
//             ),
//             child: TextField(
//               controller: _customController,
//               keyboardType: const TextInputType.numberWithOptions(decimal: true),
//               onChanged: (_) => setState(() {
//                 _selectedAmount = null;
//                 _error = null;
//               }),
//               style: const TextStyle(
//                 color: AppGoldTheme.textPrimary,
//                 fontWeight: FontWeight.w500,
//               ),
//               decoration: const InputDecoration(
//                 hintText: 'Autre montant (€)',
//                 hintStyle: TextStyle(
//                   color: AppGoldTheme.textMuted,
//                 ),
//                 prefixIcon: Icon(Icons.euro_rounded, size: 16, color: AppGoldTheme.goldAccent),
//                 border: InputBorder.none,
//                 contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
//               ),
//             ),
//           ),

//           if (_error != null) ...[
//             const SizedBox(height: 8),
//             Text(
//               _error!,
//               style: const TextStyle(
//                 color: AppGoldTheme.error,
//                 fontSize: 12,
//               ),
//             ),
//           ],

//           const SizedBox(height: 20),

//           // Bouton d'envoi du pourboire
//           SizedBox(
//             width: double.infinity,
//             child: ElevatedButton(
//               style: ElevatedButton.styleFrom(
//                 backgroundColor: AppGoldTheme.goldAccent,
//                 foregroundColor: AppGoldTheme.background,
//                 padding: const EdgeInsets.symmetric(vertical: 16),
//                 shape: RoundedRectangleBorder(
//                   borderRadius: BorderRadius.circular(12),
//                 ),
//               ),
//               onPressed: _submitting ? null : _submit,
//               child: _submitting
//                   ? const SizedBox(
//                       height: 18,
//                       width: 18,
//                       child: CircularProgressIndicator(
//                         strokeWidth: 2.0,
//                         color: AppGoldTheme.background,
//                       ),
//                     )
//                   : const Text(
//                       'CONFIRMER LE POURBOIRE',
//                       style: TextStyle(
//                         fontSize: 11,
//                         letterSpacing: 1.5,
//                         fontWeight: FontWeight.w700,
//                       ),
//                     ),
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }