import {
  BadRequestException,
  ForbiddenException,
  Injectable,
  Logger,
  NotFoundException,
} from '@nestjs/common';
import { SupabaseService } from '../supabase/supabase.service';
import { CreateShareLinkDto } from './dto/sharing.dto';

@Injectable()
export class SharingService {
  private readonly logger = new Logger(SharingService.name);

  constructor(private readonly supabase: SupabaseService) {}

  async createLink(customerId: string, dto: CreateShareLinkDto) {
    const client = this.supabase.getClient();

    const { data: reservation, error: fetchError } = await client
      .from('reservations')
      .select('id, customer_id, status')
      .eq('id', dto.reservationId)
      .single();

    if (fetchError || !reservation) throw new NotFoundException('Reservation not found');
    if (reservation.customer_id !== customerId) {
      throw new ForbiddenException('This is not your reservation');
    }
    if (['completed', 'cancelled'].includes(reservation.status)) {
      throw new BadRequestException('Cannot share a trip that has already ended');
    }

    const { data, error } = await client
      .from('trip_share_tokens')
      .insert({ reservation_id: dto.reservationId, created_by: customerId })
      .select()
      .single();

    if (error) throw new BadRequestException(error.message);
    return data;
  }

  async revoke(customerId: string, tokenId: string) {
    const { error, count } = await this.supabase
      .getClient()
      .from('trip_share_tokens')
      .update({ revoked_at: new Date().toISOString() }, { count: 'exact' })
      .eq('id', tokenId)
      .eq('created_by', customerId);

    if (error) throw new BadRequestException(error.message);
    if (!count) throw new NotFoundException('Share link not found');
    return { revoked: true };
  }

  /**
   * Public, unauthenticated, token-scoped. Returns only what a friend
   * following the trip needs — never the customer's full profile, payment
   * details, or anything beyond this one reservation's live status.
   *
   * Les requêtes sont volontairement SIMPLES (aucune jointure PostgREST) :
   * une relation mal nommée faisait échouer toute la page. Seule la lecture de la
   * réservation est indispensable ; chauffeur, catégorie et position sont optionnels.
   */
  async getPublicTrip(token: string) {
    const client = this.supabase.getClient();

    const { data: shareToken, error } = await client
      .from('trip_share_tokens')
      .select('reservation_id, expires_at, revoked_at')
      .eq('token', token)
      .maybeSingle();

    if (error) this.logger.error(`getPublicTrip: token lookup failed: ${error.message}`);
    if (error || !shareToken) throw new NotFoundException('This link is invalid');
    if (shareToken.revoked_at) throw new BadRequestException('This link has been revoked');
    if (new Date(shareToken.expires_at) < new Date()) {
      throw new BadRequestException('This link has expired');
    }

    // 1) Réservation (colonnes simples, déjà utilisées par l'API REST)
    const { data: reservation, error: resError } = await client
      .from('reservations')
      .select(
        'id, reference_code, status, pickup_address, destination_address, scheduled_at, chauffeur_id, category_id',
      )
      .eq('id', shareToken.reservation_id)
      .maybeSingle();

    if (resError) {
      this.logger.error(`getPublicTrip: reservation query failed: ${resError.message}`);
      throw new NotFoundException('Trip not found');
    }
    if (!reservation) throw new NotFoundException('Trip not found');

    // 2) Nom du chauffeur (optionnel)
    let chauffeurName: string | undefined;
    if (reservation.chauffeur_id) {
      const { data: profile, error: profileError } = await client
        .from('profiles')
        .select('full_name')
        .eq('id', reservation.chauffeur_id)
        .maybeSingle();
      if (profileError) {
        this.logger.warn(`getPublicTrip: chauffeur name lookup failed: ${profileError.message}`);
      }
      chauffeurName = (profile?.full_name as string | undefined) ?? undefined;
    }

    // 3) Catégorie du véhicule (optionnel)
    let categoryName: string | undefined;
    if (reservation.category_id) {
      const { data: category, error: categoryError } = await client
        .from('vehicle_categories')
        .select('display_name')
        .eq('id', reservation.category_id)
        .maybeSingle();
      if (categoryError) {
        this.logger.warn(`getPublicTrip: category lookup failed: ${categoryError.message}`);
      }
      categoryName = (category?.display_name as string | undefined) ?? undefined;
    }

    // 4) Dernière position connue (optionnelle)
    const { data: lastLocation, error: locationError } = await client
      .from('tracking_history')
      .select('lat, lng, recorded_at')
      .eq('reservation_id', shareToken.reservation_id)
      .order('recorded_at', { ascending: false })
      .limit(1)
      .maybeSingle();
    if (locationError) {
      this.logger.warn(`getPublicTrip: last location lookup failed: ${locationError.message}`);
    }

    return {
      referenceCode: reservation.reference_code,
      status: reservation.status,
      pickupAddress: reservation.pickup_address,
      destinationAddress: reservation.destination_address,
      scheduledAt: reservation.scheduled_at,
      categoryName,
      chauffeurFirstName: chauffeurName ? chauffeurName.split(' ')[0] : null,
      lastLocation: lastLocation
        ? { lat: lastLocation.lat, lng: lastLocation.lng, at: lastLocation.recorded_at }
        : null,
    };
  }
}