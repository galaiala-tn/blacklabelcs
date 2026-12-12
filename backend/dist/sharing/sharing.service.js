"use strict";
var __decorate = (this && this.__decorate) || function (decorators, target, key, desc) {
    var c = arguments.length, r = c < 3 ? target : desc === null ? desc = Object.getOwnPropertyDescriptor(target, key) : desc, d;
    if (typeof Reflect === "object" && typeof Reflect.decorate === "function") r = Reflect.decorate(decorators, target, key, desc);
    else for (var i = decorators.length - 1; i >= 0; i--) if (d = decorators[i]) r = (c < 3 ? d(r) : c > 3 ? d(target, key, r) : d(target, key)) || r;
    return c > 3 && r && Object.defineProperty(target, key, r), r;
};
var __metadata = (this && this.__metadata) || function (k, v) {
    if (typeof Reflect === "object" && typeof Reflect.metadata === "function") return Reflect.metadata(k, v);
};
Object.defineProperty(exports, "__esModule", { value: true });
exports.SharingService = void 0;
const common_1 = require("@nestjs/common");
const supabase_service_1 = require("../supabase/supabase.service");
let SharingService = class SharingService {
    constructor(supabase) {
        this.supabase = supabase;
    }
    async createLink(customerId, dto) {
        const client = this.supabase.getClient();
        const { data: reservation, error: fetchError } = await client
            .from('reservations')
            .select('id, customer_id, status')
            .eq('id', dto.reservationId)
            .single();
        if (fetchError || !reservation)
            throw new common_1.NotFoundException('Reservation not found');
        if (reservation.customer_id !== customerId) {
            throw new common_1.ForbiddenException('This is not your reservation');
        }
        if (['completed', 'cancelled'].includes(reservation.status)) {
            throw new common_1.BadRequestException('Cannot share a trip that has already ended');
        }
        const { data, error } = await client
            .from('trip_share_tokens')
            .insert({ reservation_id: dto.reservationId, created_by: customerId })
            .select()
            .single();
        if (error)
            throw new common_1.BadRequestException(error.message);
        return data;
    }
    async revoke(customerId, tokenId) {
        const { error, count } = await this.supabase
            .getClient()
            .from('trip_share_tokens')
            .update({ revoked_at: new Date().toISOString() }, { count: 'exact' })
            .eq('id', tokenId)
            .eq('created_by', customerId);
        if (error)
            throw new common_1.BadRequestException(error.message);
        if (!count)
            throw new common_1.NotFoundException('Share link not found');
        return { revoked: true };
    }
    async getPublicTrip(token) {
        const client = this.supabase.getClient();
        const { data: shareToken, error } = await client
            .from('trip_share_tokens')
            .select('reservation_id, expires_at, revoked_at')
            .eq('token', token)
            .single();
        if (error || !shareToken)
            throw new common_1.NotFoundException('This link is invalid');
        if (shareToken.revoked_at)
            throw new common_1.BadRequestException('This link has been revoked');
        if (new Date(shareToken.expires_at) < new Date()) {
            throw new common_1.BadRequestException('This link has expired');
        }
        const { data: reservation, error: resError } = await client
            .from('reservations')
            .select(`id, reference_code, status, pickup_address, pickup_lat, pickup_lng,
         destination_address, destination_lat, destination_lng, scheduled_at,
         chauffeurs:chauffeur_id(id, profiles:id(full_name)), vehicle_categories(display_name)`)
            .eq('id', shareToken.reservation_id)
            .single();
        if (resError || !reservation)
            throw new common_1.NotFoundException('Trip not found');
        const { data: lastLocation } = await client
            .from('tracking_history')
            .select('lat, lng, recorded_at')
            .eq('reservation_id', shareToken.reservation_id)
            .order('recorded_at', { ascending: false })
            .limit(1)
            .maybeSingle();
        const chauffeurName = reservation.chauffeurs?.profiles?.full_name;
        return {
            referenceCode: reservation.reference_code,
            status: reservation.status,
            pickupAddress: reservation.pickup_address,
            destinationAddress: reservation.destination_address,
            scheduledAt: reservation.scheduled_at,
            categoryName: reservation.vehicle_categories?.display_name,
            chauffeurFirstName: chauffeurName ? chauffeurName.split(' ')[0] : null,
            lastLocation: lastLocation ? { lat: lastLocation.lat, lng: lastLocation.lng, at: lastLocation.recorded_at } : null,
        };
    }
};
exports.SharingService = SharingService;
exports.SharingService = SharingService = __decorate([
    (0, common_1.Injectable)(),
    __metadata("design:paramtypes", [supabase_service_1.SupabaseService])
], SharingService);
//# sourceMappingURL=sharing.service.js.map