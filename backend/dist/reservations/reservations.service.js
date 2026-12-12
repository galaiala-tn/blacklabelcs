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
var ReservationsService_1;
Object.defineProperty(exports, "__esModule", { value: true });
exports.ReservationsService = void 0;
const common_1 = require("@nestjs/common");
const supabase_service_1 = require("../supabase/supabase.service");
const pricing_service_1 = require("../pricing/pricing.service");
const maps_service_1 = require("../maps/maps.service");
const notifications_service_1 = require("../notifications/notifications.service");
const tracking_gateway_1 = require("../tracking/tracking.gateway");
const invoices_service_1 = require("../invoices/invoices.service");
const promo_service_1 = require("../promo/promo.service");
const credits_service_1 = require("../credits/credits.service");
const enums_1 = require("../common/enums");
let ReservationsService = ReservationsService_1 = class ReservationsService {
    constructor(supabase, pricingService, mapsService, notificationsService, trackingGateway, invoicesService, promoService, creditsService) {
        this.supabase = supabase;
        this.pricingService = pricingService;
        this.mapsService = mapsService;
        this.notificationsService = notificationsService;
        this.trackingGateway = trackingGateway;
        this.invoicesService = invoicesService;
        this.promoService = promoService;
        this.creditsService = creditsService;
        this.logger = new common_1.Logger(ReservationsService_1.name);
    }
    async create(customerId, dto) {
        if (dto.type === enums_1.ReservationType.ONE_WAY_TRANSFER) {
            return this.createOneWay(customerId, dto);
        }
        return this.createHourly(customerId, dto);
    }
    async createOneWay(customerId, dto) {
        if (dto.destinationLat === undefined || dto.destinationLng === undefined || !dto.destinationAddress) {
            throw new common_1.BadRequestException('destinationAddress/lat/lng are required for one_way_transfer');
        }
        const origin = { lat: dto.pickupLat, lng: dto.pickupLng };
        const destination = { lat: dto.destinationLat, lng: dto.destinationLng };
        const direct = await this.mapsService.calculateDirectDistance(origin, destination);
        let extraStopsKm = 0;
        if (dto.stops && dto.stops.length > 0) {
            const withStops = await this.mapsService.calculateRoute(origin, destination, dto.stops.map((s) => ({ lat: s.lat, lng: s.lng })));
            extraStopsKm = Math.max(0, round2(withStops.totalDistanceKm - direct.totalDistanceKm));
        }
        const breakdown = await this.pricingService.quoteOneWayTransfer({
            categoryId: dto.categoryId,
            distanceKm: direct.totalDistanceKm,
            extraStopsKm,
            stopRatePerKm: dto.stopRatePerKm,
            meetAndGreet: dto.meetAndGreet,
        });
        return this.persistReservation(customerId, dto, {
            distanceKm: direct.totalDistanceKm,
            durationMinutes: direct.totalDurationMinutes,
            bookedHours: null,
            breakdown,
        });
    }
    async createHourly(customerId, dto) {
        if (!dto.bookedHours || dto.bookedHours < 3) {
            throw new common_1.BadRequestException('bookedHours is required and must be at least 3 for hourly_chauffeur');
        }
        let extraStopsKm = 0;
        if (dto.stops && dto.stops.length > 0 && dto.destinationLat !== undefined && dto.destinationLng !== undefined) {
            const origin = { lat: dto.pickupLat, lng: dto.pickupLng };
            const destination = { lat: dto.destinationLat, lng: dto.destinationLng };
            const direct = await this.mapsService.calculateDirectDistance(origin, destination);
            const withStops = await this.mapsService.calculateRoute(origin, destination, dto.stops.map((s) => ({ lat: s.lat, lng: s.lng })));
            extraStopsKm = Math.max(0, round2(withStops.totalDistanceKm - direct.totalDistanceKm));
        }
        const breakdown = await this.pricingService.quoteHourlyChauffeur({
            categoryId: dto.categoryId,
            hours: dto.bookedHours,
            extraStopsKm,
            stopRatePerKm: dto.stopRatePerKm,
            meetAndGreet: dto.meetAndGreet,
        });
        return this.persistReservation(customerId, dto, {
            distanceKm: null,
            durationMinutes: null,
            bookedHours: dto.bookedHours,
            breakdown,
        });
    }
    async persistReservation(customerId, dto, computed) {
        const client = this.supabase.getClient();
        let discountAmount = 0;
        let promoCodeId = null;
        let finalTotalPrice = computed.breakdown.totalPrice;
        if (dto.promoCode) {
            const { discount } = await this.promoService.preview(customerId, {
                code: dto.promoCode,
                categoryId: dto.categoryId,
                subtotal: computed.breakdown.subtotal,
            });
            discountAmount = discount;
            const discountedSubtotal = Math.max(computed.breakdown.subtotal - discountAmount, 0);
            finalTotalPrice = round2(discountedSubtotal * computed.breakdown.taxMultiplier);
            const promo = await this.promoService.findByCode(dto.promoCode);
            promoCodeId = promo.id;
        }
        let creditApplied = 0;
        if (dto.useCredit) {
            const { balance } = await this.creditsService.getBalance(customerId);
            const subtotalAfterPromo = Math.max(computed.breakdown.subtotal - discountAmount, 0);
            creditApplied = round2(Math.min(balance, subtotalAfterPromo));
            if (creditApplied > 0) {
                const subtotalAfterCredit = Math.max(subtotalAfterPromo - creditApplied, 0);
                finalTotalPrice = round2(subtotalAfterCredit * computed.breakdown.taxMultiplier);
            }
        }
        const { data: reservation, error } = await client
            .from('reservations')
            .insert({
            customer_id: customerId,
            category_id: dto.categoryId,
            type: dto.type,
            status: enums_1.ReservationStatus.CONFIRMED,
            pickup_address: dto.pickupAddress,
            pickup_lat: dto.pickupLat,
            pickup_lng: dto.pickupLng,
            destination_address: dto.destinationAddress ?? null,
            destination_lat: dto.destinationLat ?? null,
            destination_lng: dto.destinationLng ?? null,
            scheduled_at: dto.scheduledAt,
            distance_km: computed.distanceKm,
            duration_minutes: computed.durationMinutes,
            booked_hours: computed.bookedHours,
            flight_number: dto.flightNumber ?? null,
            train_number: dto.trainNumber ?? null,
            notes_for_chauffeur: dto.notesForChauffeur ?? null,
            meet_and_greet: dto.meetAndGreet ?? false,
            base_price: computed.breakdown.basePrice,
            stops_price: computed.breakdown.stopsPrice,
            options_price: computed.breakdown.optionsPrice,
            subtotal: computed.breakdown.subtotal,
            tax_multiplier_applied: computed.breakdown.taxMultiplier,
            promo_code_id: promoCodeId,
            discount_amount: discountAmount,
            credit_applied: creditApplied,
            total_price: finalTotalPrice,
        })
            .select()
            .single();
        if (error || !reservation) {
            throw new common_1.BadRequestException(error?.message ?? 'Could not create reservation');
        }
        if (promoCodeId && dto.promoCode) {
            await this.promoService.redeem(dto.promoCode, customerId, reservation.id, discountAmount).catch((err) => {
                this.logger.error(`Promo redemption failed for reservation ${reservation.id}: ${err.message}`);
            });
        }
        if (creditApplied > 0) {
            await this.creditsService.debitForTrip(customerId, creditApplied, reservation.id).catch((err) => {
                this.logger.error(`Credit debit failed for reservation ${reservation.id}: ${err.message}`);
            });
        }
        if (dto.stops && dto.stops.length > 0) {
            const stopRows = dto.stops.map((s, idx) => ({
                reservation_id: reservation.id,
                order_index: idx,
                address: s.address,
                lat: s.lat,
                lng: s.lng,
                extra_distance_km: 0,
                extra_price: 0,
            }));
            const { error: stopsError } = await client.from('reservation_stops').insert(stopRows);
            if (stopsError)
                this.logger.error(`Failed to persist stops: ${stopsError.message}`);
        }
        await this.notificationsService.sendTemplate(customerId, enums_1.NotificationType.RESERVATION_CONFIRMED, reservation.id);
        return reservation;
    }
    async listForCustomer(customerId) {
        return this.selectReservations().eq('customer_id', customerId);
    }
    async listForChauffeur(chauffeurId) {
        return this.selectReservations().eq('chauffeur_id', chauffeurId);
    }
    async listAll() {
        return this.selectReservations();
    }
    async getById(id, user) {
        const { data, error } = await this.supabase
            .getClient()
            .from('reservations')
            .select(`*, reservation_stops(*), vehicle_categories(code, display_name), chauffeurs(id, profiles!chauffeurs_id_fkey(full_name, phone, avatar_url), vehicles!fk_chauffeurs_vehicle(make, model, color, plate_number, photo_url)), vehicles(make, model, color, plate_number, photo_url)`)
            .eq('id', id)
            .single();
        if (error || !data)
            throw new common_1.NotFoundException('Reservation not found');
        const row = data;
        const involved = row.customer_id === user.id || row.chauffeur_id === user.id;
        if (!involved && user.role !== enums_1.AppRole.ADMIN) {
            throw new common_1.ForbiddenException('You do not have access to this reservation');
        }
        if (!row.vehicles && row.chauffeurs?.vehicles) {
            row.vehicles = row.chauffeurs.vehicles;
        }
        return row;
    }
    selectReservations() {
        return this.supabase
            .getClient()
            .from('reservations')
            .select('*, vehicle_categories(code, display_name)')
            .order('scheduled_at', { ascending: false });
    }
    async assignChauffeur(reservationId, dto) {
        const client = this.supabase.getClient();
        const { data: chauffeur, error: chauffeurError } = await client
            .from('chauffeurs')
            .select('id, verification_status')
            .eq('id', dto.chauffeurId)
            .single();
        if (chauffeurError || !chauffeur)
            throw new common_1.NotFoundException('Chauffeur not found');
        if (chauffeur.verification_status !== 'approved') {
            throw new common_1.BadRequestException('This chauffeur has not been verified yet (license/insurance documents pending admin approval)');
        }
        const { data: reservation, error } = await client
            .from('reservations')
            .update({
            chauffeur_id: dto.chauffeurId,
            vehicle_id: dto.vehicleId ?? null,
            status: enums_1.ReservationStatus.CHAUFFEUR_ASSIGNED,
        })
            .eq('id', reservationId)
            .select()
            .single();
        if (error || !reservation)
            throw new common_1.NotFoundException('Reservation not found');
        await client.from('chauffeurs').update({ status: 'busy' }).eq('id', dto.chauffeurId);
        await this.notificationsService.sendTemplate(reservation.customer_id, enums_1.NotificationType.CHAUFFEUR_ASSIGNED, reservation.id);
        await this.notificationsService.sendTemplate(dto.chauffeurId, enums_1.NotificationType.GENERAL, reservation.id, { message: 'You have been assigned a new reservation.' });
        this.trackingGateway.broadcastReservationEvent(reservation.id, 'status:update', {
            status: reservation.status,
        });
        return reservation;
    }
    async updateStatus(reservationId, dto, actingUser) {
        const client = this.supabase.getClient();
        const { data: existing, error: fetchError } = await client
            .from('reservations')
            .select('id, customer_id, chauffeur_id, status')
            .eq('id', reservationId)
            .single();
        if (fetchError || !existing)
            throw new common_1.NotFoundException('Reservation not found');
        const isOwner = existing.customer_id === actingUser.id;
        const isAssignedChauffeur = existing.chauffeur_id === actingUser.id;
        const isAdmin = actingUser.role === enums_1.AppRole.ADMIN;
        if (dto.status === enums_1.ReservationStatus.CANCELLED) {
            if (!isOwner && !isAdmin) {
                throw new common_1.ForbiddenException('Only the customer or an admin can cancel a reservation');
            }
        }
        else if (!isAssignedChauffeur && !isAdmin) {
            throw new common_1.ForbiddenException('Only the assigned chauffeur or an admin can update trip status');
        }
        const { data: updated, error } = await client
            .from('reservations')
            .update({
            status: dto.status,
            cancelled_reason: dto.status === enums_1.ReservationStatus.CANCELLED ? dto.cancelledReason ?? null : undefined,
        })
            .eq('id', reservationId)
            .select()
            .single();
        if (error || !updated)
            throw new common_1.BadRequestException(error?.message ?? 'Could not update status');
        if (dto.status === enums_1.ReservationStatus.CANCELLED || dto.status === enums_1.ReservationStatus.COMPLETED) {
            if (existing.chauffeur_id) {
                await client.from('chauffeurs').update({ status: 'available' }).eq('id', existing.chauffeur_id);
            }
        }
        const notificationType = enums_1.STATUS_TO_NOTIFICATION[dto.status];
        if (notificationType) {
            await this.notificationsService.sendTemplate(updated.customer_id, notificationType, updated.id);
        }
        if (dto.status === enums_1.ReservationStatus.COMPLETED) {
            this.invoicesService.generateForReservation(updated.id).catch((err) => {
                this.logger.error(`Invoice generation failed for reservation ${updated.id}: ${err.message}`);
            });
        }
        this.trackingGateway.broadcastReservationEvent(updated.id, 'status:update', {
            status: updated.status,
        });
        return updated;
    }
};
exports.ReservationsService = ReservationsService;
exports.ReservationsService = ReservationsService = ReservationsService_1 = __decorate([
    (0, common_1.Injectable)(),
    __metadata("design:paramtypes", [supabase_service_1.SupabaseService,
        pricing_service_1.PricingService,
        maps_service_1.MapsService,
        notifications_service_1.NotificationsService,
        tracking_gateway_1.TrackingGateway,
        invoices_service_1.InvoicesService,
        promo_service_1.PromoService,
        credits_service_1.CreditsService])
], ReservationsService);
function round2(value) {
    return Math.round((value + Number.EPSILON) * 100) / 100;
}
//# sourceMappingURL=reservations.service.js.map