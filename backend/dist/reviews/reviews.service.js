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
exports.ReviewsService = void 0;
const common_1 = require("@nestjs/common");
const supabase_service_1 = require("../supabase/supabase.service");
let ReviewsService = class ReviewsService {
    constructor(supabase) {
        this.supabase = supabase;
    }
    async create(customerId, dto) {
        const client = this.supabase.getClient();
        const { data: reservation, error: fetchError } = await client
            .from('reservations')
            .select('id, customer_id, chauffeur_id, status')
            .eq('id', dto.reservationId)
            .single();
        if (fetchError || !reservation)
            throw new common_1.NotFoundException('Reservation not found');
        if (reservation.customer_id !== customerId) {
            throw new common_1.ForbiddenException('You can only review your own reservations');
        }
        if (reservation.status !== 'completed') {
            throw new common_1.BadRequestException('You can only review a completed trip');
        }
        if (!reservation.chauffeur_id) {
            throw new common_1.BadRequestException('This reservation has no chauffeur to review');
        }
        const { data, error } = await client
            .from('reviews')
            .insert({
            reservation_id: dto.reservationId,
            customer_id: customerId,
            chauffeur_id: reservation.chauffeur_id,
            rating: dto.rating,
            comment: dto.comment ?? null,
        })
            .select()
            .single();
        if (error) {
            if (error.code === '23505') {
                throw new common_1.BadRequestException('You have already reviewed this trip');
            }
            throw new common_1.BadRequestException(error.message);
        }
        return data;
    }
    async getExistingForReservation(reservationId, customerId) {
        const client = this.supabase.getClient();
        const { data, error } = await client
            .from('reviews')
            .select('*')
            .eq('reservation_id', reservationId)
            .eq('customer_id', customerId)
            .maybeSingle();
        if (error)
            throw new common_1.BadRequestException(error.message);
        return data;
    }
    async listForChauffeur(chauffeurId) {
        const { data, error } = await this.supabase
            .getClient()
            .from('reviews')
            .select('*, customers:customer_id(profiles:id(full_name))')
            .eq('chauffeur_id', chauffeurId)
            .order('created_at', { ascending: false });
        if (error)
            throw new common_1.BadRequestException(error.message);
        return data;
    }
    async getChauffeurSummary(chauffeurId) {
        const client = this.supabase.getClient();
        const { data: chauffeur, error: chauffeurError } = await client
            .from('chauffeurs')
            .select('rating_avg')
            .eq('id', chauffeurId)
            .single();
        if (chauffeurError || !chauffeur)
            throw new common_1.NotFoundException('Chauffeur not found');
        const { count } = await client
            .from('reviews')
            .select('*', { count: 'exact', head: true })
            .eq('chauffeur_id', chauffeurId);
        return { ratingAvg: chauffeur.rating_avg, totalReviews: count ?? 0 };
    }
};
exports.ReviewsService = ReviewsService;
exports.ReviewsService = ReviewsService = __decorate([
    (0, common_1.Injectable)(),
    __metadata("design:paramtypes", [supabase_service_1.SupabaseService])
], ReviewsService);
//# sourceMappingURL=reviews.service.js.map