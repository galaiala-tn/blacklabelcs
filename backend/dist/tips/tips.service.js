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
var __importDefault = (this && this.__importDefault) || function (mod) {
    return (mod && mod.__esModule) ? mod : { "default": mod };
};
var TipsService_1;
Object.defineProperty(exports, "__esModule", { value: true });
exports.TipsService = void 0;
const common_1 = require("@nestjs/common");
const config_1 = require("@nestjs/config");
const stripe_1 = __importDefault(require("stripe"));
const supabase_service_1 = require("../supabase/supabase.service");
const notifications_service_1 = require("../notifications/notifications.service");
const enums_1 = require("../common/enums");
let TipsService = TipsService_1 = class TipsService {
    constructor(supabase, config, notifications) {
        this.supabase = supabase;
        this.config = config;
        this.notifications = notifications;
        this.logger = new common_1.Logger(TipsService_1.name);
        const secretKey = this.config.get('stripe.secretKey');
        this.stripe = new stripe_1.default(secretKey ?? 'sk_test_placeholder');
    }
    async createIntent(customerId, reservationId, dto) {
        const client = this.supabase.getClient();
        const { data: reservation, error } = await client
            .from('reservations')
            .select('id, customer_id, chauffeur_id, status')
            .eq('id', reservationId)
            .single();
        if (error || !reservation)
            throw new common_1.NotFoundException('Reservation not found');
        if (reservation.customer_id !== customerId) {
            throw new common_1.ForbiddenException('This reservation does not belong to you');
        }
        if (reservation.status !== enums_1.ReservationStatus.COMPLETED) {
            throw new common_1.BadRequestException('You can only tip your chauffeur after the trip is completed');
        }
        if (!reservation.chauffeur_id) {
            throw new common_1.BadRequestException('No chauffeur is associated with this reservation');
        }
        const { data: existingPaidTip } = await client
            .from('tips')
            .select('id')
            .eq('reservation_id', reservationId)
            .eq('status', 'paid')
            .maybeSingle();
        if (existingPaidTip) {
            throw new common_1.BadRequestException('You have already tipped for this trip');
        }
        const amountCents = Math.round(dto.amount * 100);
        const intent = await this.stripe.paymentIntents.create({
            amount: amountCents,
            currency: 'usd',
            metadata: {
                type: 'tip',
                reservationId,
                customerId,
                chauffeurId: reservation.chauffeur_id,
            },
            automatic_payment_methods: { enabled: true },
        });
        const { data: tip, error: insertError } = await client
            .from('tips')
            .insert({
            reservation_id: reservationId,
            customer_id: customerId,
            chauffeur_id: reservation.chauffeur_id,
            amount: dto.amount,
            currency: 'USD',
            status: 'pending',
            provider: 'stripe',
            provider_ref: intent.id,
        })
            .select()
            .single();
        if (insertError) {
            throw new common_1.BadRequestException(insertError.message);
        }
        return {
            clientSecret: intent.client_secret,
            tipId: tip.id,
            amount: dto.amount,
        };
    }
    async getForReservation(reservationId, user) {
        const { data: reservation, error: resError } = await this.supabase
            .getClient()
            .from('reservations')
            .select('id, customer_id, chauffeur_id')
            .eq('id', reservationId)
            .single();
        if (resError || !reservation)
            throw new common_1.NotFoundException('Reservation not found');
        const involved = reservation.customer_id === user.id || reservation.chauffeur_id === user.id;
        if (!involved && user.role !== 'admin') {
            throw new common_1.ForbiddenException('You do not have access to this reservation');
        }
        const { data, error } = await this.supabase
            .getClient()
            .from('tips')
            .select('*')
            .eq('reservation_id', reservationId)
            .eq('status', 'paid')
            .maybeSingle();
        if (error)
            throw new common_1.BadRequestException(error.message);
        return data;
    }
    async markPaid(intent) {
        const client = this.supabase.getClient();
        const { data: tip, error } = await client
            .from('tips')
            .update({ status: 'paid', paid_at: new Date().toISOString() })
            .eq('provider_ref', intent.id)
            .select()
            .single();
        if (error || !tip) {
            this.logger.error(`No tip row found for Stripe intent ${intent.id}`);
            return;
        }
        await this.notifications.sendTemplate(tip.chauffeur_id, enums_1.NotificationType.GENERAL, tip.reservation_id, { message: `You received a $${Number(tip.amount).toFixed(2)} tip!` });
    }
    async markFailed(intent) {
        const { error } = await this.supabase
            .getClient()
            .from('tips')
            .update({
            status: 'failed',
            failure_reason: intent.last_payment_error?.message ?? 'Payment failed',
        })
            .eq('provider_ref', intent.id);
        if (error)
            this.logger.error(`Failed to record tip failure: ${error.message}`);
    }
};
exports.TipsService = TipsService;
exports.TipsService = TipsService = TipsService_1 = __decorate([
    (0, common_1.Injectable)(),
    __metadata("design:paramtypes", [supabase_service_1.SupabaseService,
        config_1.ConfigService,
        notifications_service_1.NotificationsService])
], TipsService);
//# sourceMappingURL=tips.service.js.map