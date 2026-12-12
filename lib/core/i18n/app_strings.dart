// app_strings.dart (additions - add these entries inside _translations map)
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/providers.dart';

class AppStrings {
  final String languageCode;
  const AppStrings(this.languageCode);

  static const Map<String, Map<String, String>> _translations = {
    // ─── AUTH & PROFILE ─────────────────────────────────────────────────────
    'sign_in':            {'en': 'Sign in', 'fr': 'Se connecter'},
    'sign_out':           {'en': 'Sign out', 'fr': 'Se déconnecter'},
    'register':           {'en': 'Register', 'fr': "S'inscrire"},
    'welcome_back':       {'en': 'Welcome back', 'fr': 'Bon retour'},
    'email_address':      {'en': 'Email address', 'fr': 'Adresse e-mail'},
    'password':           {'en': 'Password', 'fr': 'Mot de passe'},
    'home':               {'en': 'Home', 'fr': 'Accueil'},
    'book_a_service':     {'en': 'Book a service', 'fr': 'Réserver un service'},
    'recent_bookings':    {'en': 'Recent bookings', 'fr': 'Réservations récentes'},
    'no_bookings_yet':    {'en': 'No bookings yet', 'fr': 'Aucune réservation pour le moment'},
    'one_way_transfer':   {'en': 'One Way Transfer', 'fr': 'Trajet simple'},
    'hourly_chauffeur':   {'en': 'Hourly Chauffeur', 'fr': 'Chauffeur à l\'heure'},
    'confirm_and_pay':    {'en': 'Confirm & Pay', 'fr': 'Confirmer et payer'},
    'total':              {'en': 'Total', 'fr': 'Total'},
    'subtotal':           {'en': 'Subtotal', 'fr': 'Sous-total'},
    'service_and_tax':    {'en': 'Service & tax', 'fr': 'Service et taxe'},
    'promo_code':         {'en': 'Promo code', 'fr': 'Code promo'},
    'apply':              {'en': 'Apply', 'fr': 'Appliquer'},
    'discount':           {'en': 'Discount', 'fr': 'Réduction'},
    'invoices':           {'en': 'Invoices', 'fr': 'Factures'},
    'notifications':      {'en': 'Notifications', 'fr': 'Notifications'},
    'profile':            {'en': 'Profile', 'fr': 'Profil'},
    'settings':           {'en': 'Settings', 'fr': 'Paramètres'},
    'language':           {'en': 'Language', 'fr': 'Langue'},
    'dark_mode':          {'en': 'Dark mode', 'fr': 'Mode sombre'},
    'saved_addresses':    {'en': 'Saved addresses', 'fr': 'Adresses enregistrées'},
    'add_address':        {'en': 'Add address', 'fr': 'Ajouter une adresse'},
    'no_saved_addresses': {'en': 'No saved addresses yet', 'fr': 'Aucune adresse enregistrée'},
    'rate_your_trip':     {'en': 'Rate your trip', 'fr': 'Évaluez votre trajet'},
    'leave_a_comment':    {'en': 'Leave a comment (optional)', 'fr': 'Laissez un commentaire (facultatif)'},
    'submit_review':      {'en': 'Submit review', 'fr': 'Envoyer l\'avis'},
    'thanks_for_feedback':{'en': 'Thanks for your feedback!', 'fr': 'Merci pour votre retour !'},
    'recurring_bookings': {'en': 'Recurring bookings', 'fr': 'Réservations récurrentes'},
    'make_recurring':     {'en': 'Make this recurring', 'fr': 'Rendre récurrent'},
    'days_of_week':       {'en': 'Days of week', 'fr': 'Jours de la semaine'},
    'time':               {'en': 'Time', 'fr': 'Heure'},
    'my_earnings':        {'en': 'My earnings', 'fr': 'Mes gains'},
    'total_earnings':     {'en': 'Total earnings', 'fr': 'Gains totaux'},
    'completed_trips':    {'en': 'Completed trips', 'fr': 'Trajets terminés'},
    'chat':               {'en': 'Chat', 'fr': 'Discussion'},
    'type_a_message':     {'en': 'Type a message...', 'fr': 'Écrire un message...'},
    'send':               {'en': 'Send', 'fr': 'Envoyer'},
    'cancel':             {'en': 'Cancel', 'fr': 'Annuler'},
    'save':               {'en': 'Save', 'fr': 'Enregistrer'},
    'delete':             {'en': 'Delete', 'fr': 'Supprimer'},
    'welcome':                 {'en': 'Welcome', 'fr': 'Bienvenue'},
    'guest':                   {'en': 'Guest', 'fr': 'Invité'},
    'or':                      {'en': 'or', 'fr': 'ou'},
    'could_not_load_bookings': {'en': 'Could not load bookings', 'fr': 'Impossible de charger les réservations'},
    'phone':                   {'en': 'Phone', 'fr': 'Téléphone'},
    'not_set':                 {'en': 'Not set', 'fr': 'Non renseigné'},
    'account_type':            {'en': 'Account type', 'fr': 'Type de compte'},
    'could_not_load_profile':  {'en': 'Could not load profile', 'fr': 'Impossible de charger le profil'},

    // ─── BOOKING & VEHICLES ─────────────────────────────────────────────────
    'available_vehicles': {'en': 'AVAILABLE VEHICLES', 'fr': 'VÉHICULES DISPONIBLES'},
    'booking_title':      {'en': 'BOOKING', 'fr': 'RÉSERVATION'},
    'one_way_short':      {'en': 'One Way', 'fr': 'Aller Simple'},
    'hourly_short':       {'en': 'Hourly Service', 'fr': 'Service Horaire'},
    'continue_button':    {'en': 'Continue', 'fr': 'Continuer'},
    'could_not_load_vehicles': {'en': 'Could not load vehicles', 'fr': 'Impossible de charger les véhicules'},
    'confirm':            {'en': 'Confirm', 'fr': 'Confirmer'},
    'destination':        {'en': 'Destination', 'fr': 'Destination'},
    'add_stop':           {'en': 'Add stop', 'fr': 'Ajouter une escale'},
    'pickup_location':    {'en': 'Pickup location', 'fr': 'Lieu de prise en charge'},
    'where_going':        {'en': 'Where are you going?', 'fr': 'Où allez-vous ?'},
    'add_intermediate_stop': {'en': 'Add an intermediate stop', 'fr': 'Ajouter une escale intermédiaire'},
    'where_pick_up':      {'en': 'Where should we pick you up?', 'fr': 'Où devons-nous vous prendre ?'},
    'search_address':     {'en': 'Search address...', 'fr': 'Rechercher une adresse...'},
    'use_current_location': {'en': 'Use current location', 'fr': 'Utiliser ma position actuelle'},

    // ─── BOOKING DETAILS & CONFIRMATION ────────────────────────────────────
    'trip_details':       {'en': 'Trip details', 'fr': 'Détails du trajet'},
    'total_incl_tax':     {'en': 'TOTAL (INCL. TAX)', 'fr': 'TOTAL (TTC)'},
    'pickup':             {'en': 'Pickup', 'fr': 'Lieu de départ'},
    'when':               {'en': 'When', 'fr': 'Date & Heure'},
    'duration':           {'en': 'Duration', 'fr': 'Durée'},
    'hours':              {'en': 'hours', 'fr': 'heures'},
    'pickup_date_time':   {'en': 'Pickup date & time', 'fr': 'Date & heure de prise en charge'},
    'select_date_time':   {'en': 'Select date & time', 'fr': 'Sélectionner la date & l\'heure'},
    'duration_min_hours': {'en': 'Duration (minimum 3 hours)', 'fr': 'Durée (minimum 3 heures)'},
    'flight_number_optional': {'en': 'Flight number (optional)', 'fr': 'Numéro de vol (facultatif)'},
    'train_number_optional':  {'en': 'Train number (optional)', 'fr': 'Numéro de train (facultatif)'},
    'notes_for_chauffeur_optional': {'en': 'Notes for chauffeur (optional)', 'fr': 'Notes pour le chauffeur (facultatif)'},
    'notes_hint':         {'en': 'e.g. call on arrival', 'fr': 'ex: appeler à l\'arrivée'},
    'meet_and_greet':     {'en': 'Meet & Greet', 'fr': 'Accueil personnalisé'},
    'meet_and_greet_desc':{'en': 'Chauffeur meets you inside with a name sign (+30)', 'fr': 'Le chauffeur vous accueille à l\'intérieur avec une pancarte (+30)'},
    'included_plus_30':   {'en': 'Included (+\$30)', 'fr': 'Inclus (+30)'},
    'child_seat':         {'en': 'Child Seat', 'fr': 'Siège enfant'},
    'child_seat_desc':    {'en': 'Request a child / baby seat for the trip (+15)', 'fr': 'Demander un siège enfant / bébé pour le trajet (+15)'},
    'recurring_desc':     {'en': 'Repeat this trip automatically on chosen days', 'fr': 'Répéter automatiquement ce trajet les jours choisis'},
    'base_fare':          {'en': 'Base fare', 'fr': 'Tarif de base'},
    'stops':              {'en': 'Stops', 'fr': 'Escales'},
    'options':            {'en': 'Options', 'fr': 'Options'},
    'calculating':        {'en': 'Calculating...', 'fr': 'Calcul en cours...'},
    'get_price_continue': {'en': 'Get price & continue', 'fr': 'Obtenir le prix et continuer'},
    'continue_btn':       {'en': 'Continue', 'fr': 'Continuer'},

    // ─── TIP SECTION & ERRORS ───────────────────────────────────────────────
    'tip_your_chauffeur': {'en': 'Tip your chauffeur', 'fr': 'Donner un pourboire'},
    'tip_description':    {'en': 'One hundred percent goes to your chauffeur.', 'fr': '100% de la somme est reversée à votre chauffeur.'},
    'already_tipped':     {'en': 'You have already tipped this booking', 'fr': 'Vous avez déjà tipé cette réservation'},
    'or_custom_amount':   {'en': 'Or enter a custom amount', 'fr': 'Ou entrez un montant personnalisé'},
    'send_tip':           {'en': 'Send tip', 'fr': 'Envoyer le pourboire'},
    'enter_valid_amount': {'en': 'Enter a valid amount', 'fr': 'Veuillez entrer un montant valide'},
    'thanks_for_tipping': {'en': 'Thanks for tipping', 'fr': 'Merci pour le pourboire'},
    'payment_not_completed': {'en': 'Payment was not completed', 'fr': 'Le paiement n\'a pas été finalisé'},
    'something_went_wrong': {'en': 'Something went wrong', 'fr': 'Une erreur est survenue'},
    'could_not_load_reservation': {'en': 'Could not load reservation', 'fr': 'Impossible de charger la réservation'},
    'could_not_process_tip': {'en': 'Could not process this tip. Please try again.', 'fr': 'Impossible de traiter ce pourboire. Veuillez réapparaître.'},
    'could_not_load_trip': {'en': 'Could not load trip', 'fr': 'Impossible de charger le trajet'},
    'your_chauffeur':      {'en': 'Your chauffeur', 'fr': 'Votre chauffeur'},

    // ─── MY RESERVATIONS ────────────────────────────────────────────────────
    'my_reservations':          {'en': 'My Reservations', 'fr': 'Mes Réservations'},
    'upcoming':                 {'en': 'Upcoming', 'fr': 'À venir'},
    'past':                     {'en': 'Past', 'fr': 'Passées'},
    'no_upcoming_reservations': {'en': 'No upcoming reservations', 'fr': 'Aucune réservation à venir'},
    'no_past_reservations':     {'en': 'No past reservations', 'fr': 'Aucune réservation passée'},
    'retry':                    {'en': 'Retry', 'fr': 'Réessayer'},

    // ─── STATUS LABELS ──────────────────────────────────────────────────────
    'status_pending':             {'en': 'Pending', 'fr': 'En attente'},
    'status_confirmed':           {'en': 'Confirmed', 'fr': 'Confirmée'},
    'status_chauffeur_assigned':  {'en': 'Assigned', 'fr': 'Assigné'},
    'status_on_the_way':          {'en': 'On the way', 'fr': 'En route'},
    'status_arrived':             {'en': 'Arrived', 'fr': 'Arrivé'},
    'status_in_progress':         {'en': 'In progress', 'fr': 'En cours'},
    'status_completed':           {'en': 'Completed', 'fr': 'Terminée'},
    'status_cancelled':           {'en': 'Cancelled', 'fr': 'Annulée'},

    // ─── CHAUFFEUR APP ──────────────────────────────────────────────────────
    'trips':                    {'en': 'Trips', 'fr': 'Courses'},
    'earnings':                 {'en': 'Earnings', 'fr': 'Gains'},
    'dashboard':                {'en': 'Dashboard', 'fr': 'Tableau de bord'},
    'chauffeur':                {'en': 'Chauffeur', 'fr': 'Chauffeur'},
    'in_progress':              {'en': 'In progress', 'fr': 'En cours'},
    'completed':                {'en': 'Completed', 'fr': 'Terminées'},
    'no_trips_assigned':        {'en': 'No trips assigned yet', 'fr': 'Aucune course assignée pour le moment'},
    'no_ongoing_trips':         {'en': 'No ongoing trips', 'fr': 'Aucune course en cours'},
    'no_completed_trips':       {'en': 'No completed trips', 'fr': 'Aucune course terminée'},
    'could_not_load_trips':     {'en': 'Could not load trips', 'fr': 'Impossible de charger les courses'},
    'tips':                     {'en': 'Tips', 'fr': 'Pourboires'},
    'past_reservations':        {'en': 'Past', 'fr': 'Passées'},
    'new_reservations':         {'en': 'New', 'fr': 'Nouvelles'},
    'no_tips_yet':              {'en': 'No tips yet', 'fr': 'Aucun pourboire pour le moment'},
    'no_new_reservations':      {'en': 'No new reservations', 'fr': 'Aucune nouvelle réservation'},
    'could_not_load_earnings':  {'en': 'Could not load earnings', 'fr': 'Impossible de charger les gains'},
    'could_not_load_res_list':  {'en': 'Could not load reservations', 'fr': 'Impossible de charger les réservations'},
    'could_not_load_tips':      {'en': 'Could not load tips', 'fr': 'Impossible de charger les pourboires'},
    'client':                   {'en': 'Client', 'fr': 'Client'},
    'total_price':               {'en': 'Total price', 'fr': 'Prix total'},
    'navigate_to_pickup':        {'en': 'Navigate to pickup', 'fr': 'Naviguer vers le point de départ'},
    'chat_with_customer':        {'en': 'Chat with customer', 'fr': 'Discuter avec le client'},
    'trip_info':                 {'en': 'Trip info', 'fr': 'Infos du trajet'},
    'flight_label':               {'en': 'Flight', 'fr': 'Vol'},
    'train_label':                {'en': 'Train', 'fr': 'Train'},
    'notes_label':                {'en': 'Notes', 'fr': 'Notes'},
    'meet_and_greet_requested':   {'en': 'Meet & Greet requested', 'fr': 'Accueil personnalisé demandé'},
    'no_action_available':        {'en': 'No action available', 'fr': 'Aucune action disponible'},
    'start_driving_to_pickup':    {'en': 'Start driving to pickup', 'fr': 'Se rendre au point de départ'},
    'mark_arrived':               {'en': 'Mark arrived', 'fr': 'Marquer comme arrivé'},
    'start_trip':                 {'en': 'Start trip', 'fr': 'Démarrer le trajet'},
    'complete_trip':              {'en': 'Complete trip', 'fr': 'Terminer le trajet'},
    'could_not_update_status':    {'en': 'Could not update trip status', 'fr': 'Impossible de mettre à jour le statut'},

    // ─── HOME & CAROUSEL ────────────────────────────────────────────────────
    'hero_title_1':       {'en': 'EXCELLENCE\nON EVERY TRIP', 'fr': "L'EXCELLENCE\nÀ CHAQUE TRAJET"},
    'hero_subtitle_1':    {'en': 'Book your chauffeur-driven car in pure elegance.', 'fr': 'Réservez votre voiture\navec chauffeur en toute élégance.'},
    'hero_button_1':      {'en': 'Book now', 'fr': 'Réserver maintenant'},

    'hero_title_2':       {'en': 'PRESTIGE &\nABSOLUTE COMFORT', 'fr': 'PRESTIGE &\nCONFORT ABSOLU'},
    'hero_subtitle_2':    {'en': 'Travel business class with our private chauffeurs.', 'fr': 'Voyagez en classe affaires\navec nos chauffeurs privés.'},
    'hero_button_2':      {'en': 'Explore offers', 'fr': 'Découvrir nos offres'},

    'hero_title_3':       {'en': 'TAILORED\nVIP SERVICE', 'fr': 'SERVICE VIP\nSUR MESURE'},
    'hero_subtitle_3':    {'en': 'Airport transfers and 24/7 availability.', 'fr': 'Transferts aéroports et mises\nà disposition 24/7.'},
    'hero_button_3':      {'en': 'Book a chauffeur', 'fr': 'Réserver un chauffeur'},

    // ─── QUICK ACTIONS ──────────────────────────────────────────────────────
    'qa_one_way_title':    {'en': 'One Way', 'fr': 'Aller Simple'},
    'qa_one_way_sub':      {'en': 'Point to point transfer', 'fr': 'Transfert point à point'},
    'qa_hourly_title':     {'en': 'Hourly Service', 'fr': 'Mise à Disposition'},
    'qa_hourly_sub':       {'en': 'By the hour or day', 'fr': 'À l\'heure ou à la journée'},
    'qa_airport_title':    {'en': 'Airport Transfer', 'fr': 'Transfert Aéroport'},
    'qa_airport_sub':      {'en': 'Punctuality guaranteed', 'fr': 'Ponctualité assurée'},
    'qa_bookings_title':   {'en': 'My Bookings', 'fr': 'Mes Réservations'},
    'qa_bookings_sub':     {'en': 'Manage your trips', 'fr': 'Gérez vos trajets'},
 // ─── NOUVEAUX AJOUTS POUR L'ÉDITION DU PROFIL ──────────────────────────
  'edit_name':              {'en': 'Edit Name', 'fr': 'Modifier le nom'},
  'enter_name':             {'en': 'Enter your full name', 'fr': 'Entrez votre nom complet'},
  'edit_phone':             {'en': 'Edit Phone Number', 'fr': 'Modifier le numéro de téléphone'},
  'enter_phone':            {'en': 'Enter your phone number', 'fr': 'Entrez votre numéro de téléphone'},
  'failed_to_update_name':  {'en': 'Failed to update name', 'fr': 'Échec de la mise à jour du nom'},
  'failed_to_update_phone': {'en': 'Failed to update phone number', 'fr': 'Échec de la mise à jour du téléphone'},
    // ─── CATEGORIES ─────────────────────────────────────────────────────────
    'our_categories':      {'en': 'OUR CATEGORIES', 'fr': 'NOS CATÉGORIES'},
    'see_all':             {'en': 'See all', 'fr': 'Voir tout'},
    'starting_from':       {'en': 'Starting from\n', 'fr': 'À partir de\n'},
    'from_price':          {'en': 'from ', 'fr': 'dès '},
    'about_this_class':    {'en': 'ABOUT THIS CLASS', 'fr': 'À PROPOS DE CETTE CLASSE'},
    'whats_included':      {'en': 'WHAT IS INCLUDED', 'fr': 'CE QUI EST INCLUS'},
    'book_class':          {'en': 'Book ', 'fr': 'Réserver la classe '},

    // Descriptions & Features - Business
    'cat_business_desc':   {
      'en': 'The right balance between comfort and efficiency. Ideal for your daily business trips with a punctual and discreet chauffeur.',
      'fr': 'Le juste équilibre entre confort et efficacité. Idéale pour vos trajets professionnels au quotidien, avec un chauffeur ponctuel et discret.'
    },
    'feat_max_3_passengers': {'en': '3 passengers maximum', 'fr': '3 passagers maximum'},
    'feat_sedan_ac':         {'en': 'Air-conditioned premium sedan', 'fr': 'Berline premium climatisée'},
    'feat_certified_driver': {'en': 'Certified professional chauffeur', 'fr': 'Chauffeur professionnel certifié'},
    'feat_wifi_water':       {'en': 'Onboard Wi-Fi & complimentary water', 'fr': 'Wifi à bord & eau offerte'},

    // Descriptions & Features - Business Van
    'cat_van_desc':        {
      'en': 'Designed for groups and families. Generous space without sacrificing refinement, perfect for traveling together.',
      'fr': 'Pensé pour les groupes et les familles. Un espace généreux sans sacrifier le raffinement, parfait pour vos déplacements en toute convivialité.'
    },
    'feat_max_6_passengers': {'en': '6 passengers maximum', 'fr': '6 passagers maximum'},
    'feat_spacious_van':     {'en': 'Spacious van with XL trunk', 'fr': 'Van spacieux avec coffre XL'},

    // Descriptions & Features - First Class
    'cat_first_desc':      {
      'en': 'Absolute excellence. A high-end transport experience reserved for those who accept no compromise on luxury and service.',
      'fr': 'L\'excellence absolue. Une expérience de transport haut de gamme, réservée à ceux qui n\'acceptent aucun compromis sur le luxe et le service.'
    },
    'feat_prestige_sedan':   {'en': 'Prestige luxury sedan', 'fr': 'Berline de prestige haut de gamme'},
    'feat_vip_driver':       {'en': 'Dedicated VIP chauffeur', 'fr': 'Chauffeur VIP dédié'},
    'feat_premium_refresh':  {'en': 'Refreshments & premium Wi-Fi', 'fr': 'Rafraîchissements & Wifi premium'},
  };

  String t(String key) => _translations[key]?[languageCode] ?? _translations[key]?['en'] ?? key;
}

final stringsProvider = Provider<AppStrings>((ref) {
  final locale = ref.watch(localeProvider);
  return AppStrings(locale.languageCode);
});

extension AppStringsRef on WidgetRef {
  String tr(String key) => watch(stringsProvider).t(key);
}