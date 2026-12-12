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
var PaymentsService_1;
Object.defineProperty(exports, "__esModule", { value: true });
exports.PaymentsService = void 0;
const common_1 = require("@nestjs/common");
const config_1 = require("@nestjs/config");
const stripe_1 = __importDefault(require("stripe"));
const supabase_service_1 = require("../supabase/supabase.service");
const notifications_service_1 = require("../notifications/notifications.service");
const tips_service_1 = require("../tips/tips.service");
const enums_1 = require("../common/enums");
let PaymentsService = PaymentsService_1 = class PaymentsService {
    constructor(supabase, config, notifications, tipsService) {
        this.supabase = supabase;
        this.config = config;
        this.notifications = notifications;
        this.tipsService = tipsService;
        this.logger = new common_1.Logger(PaymentsService_1.name);
        const secretKey = this.config.get('stripe.secretKey');
        this.stripe = new stripe_1.default(secretKey ?? 'sk_test_placeholder');
    }
    async createIntent(customerId, dto) {
        const client = this.supabase.getClient();
        const { data: reservation, error } = await client
            .from('reservations')
            .select('id, customer_id, total_price')
            .eq('id', dto.reservationId)
            .single();
        if (error || !reservation)
            throw new common_1.NotFoundException('Reservation not found');
        if (reservation.customer_id !== customerId) {
            throw new common_1.BadRequestException('This reservation does not belong to you');
        }
        const amountCents = Math.round(Number(reservation.total_price) * 100);
        const intent = await this.stripe.paymentIntents.create({
            amount: amountCents,
            currency: 'usd',
            metadata: { reservationId: reservation.id, customerId },
            automatic_payment_methods: { enabled: true },
        });
        const { data: payment, error: insertError } = await client
            .from('payments')
            .insert({
            reservation_id: reservation.id,
            customer_id: customerId,
            amount: reservation.total_price,
            currency: 'USD',
            method: dto.method ?? 'card',
            status: enums_1.PaymentStatus.PENDING,
            provider: 'stripe',
            provider_ref: intent.id,
        })
            .select()
            .single();
        if (insertError)
            throw new common_1.BadRequestException(insertError.message);
        return {
            clientSecret: intent.client_secret,
            paymentId: payment.id,
            amount: reservation.total_price,
        };
    }
    async handleWebhookEvent(rawBody, signature) {
        const webhookSecret = this.config.get('stripe.webhookSecret');
        let event;
        try {
            event = this.stripe.webhooks.constructEvent(rawBody, signature, webhookSecret);
        }
        catch (err) {
            throw new common_1.BadRequestException(`Invalid Stripe webhook signature: ${err.message}`);
        }
        switch (event.type) {
            case 'payment_intent.succeeded': {
                const intent = event.data.object;
                if (intent.metadata?.type === 'tip') {
                    await this.tipsService.markPaid(intent);
                }
                else {
                    await this.markPaid(intent);
                }
                break;
            }
            case 'payment_intent.payment_failed': {
                const intent = event.data.object;
                if (intent.metadata?.type === 'tip') {
                    await this.tipsService.markFailed(intent);
                }
                else {
                    await this.markFailed(intent);
                }
                break;
            }
            default:
                this.logger.debug(`Unhandled Stripe event type: ${event.type}`);
        }
        return { received: true };
    }
    async markPaid(intent) {
        const client = this.supabase.getClient();
        const { data: payment, error } = await client
            .from('payments')
            .update({ status: enums_1.PaymentStatus.PAID, paid_at: new Date().toISOString() })
            .eq('provider_ref', intent.id)
            .select()
            .single();
        if (error || !payment) {
            this.logger.error(`No payment row found for Stripe intent ${intent.id}`);
            return;
        }
        await client
            .from('reservations')
            .update({ status: enums_1.ReservationStatus.CONFIRMED })
            .eq('id', payment.reservation_id);
        await this.notifications.sendTemplate(payment.customer_id, enums_1.NotificationType.PAYMENT_RECEIVED, payment.reservation_id);
    }
    async markFailed(intent) {
        const { error } = await this.supabase
            .getClient()
            .from('payments')
            .update({
            status: enums_1.PaymentStatus.FAILED,
            failure_reason: intent.last_payment_error?.message ?? 'Payment failed',
        })
            .eq('provider_ref', intent.id);
        if (error)
            this.logger.error(`Failed to record payment failure: ${error.message}`);
    }
    async listForCustomer(customerId) {
        const { data, error } = await this.supabase
            .getClient()
            .from('payments')
            .select('*')
            .eq('customer_id', customerId)
            .order('created_at', { ascending: false });
        if (error)
            throw new common_1.BadRequestException(error.message);
        return data;
    }
    async listAll() {
        const { data, error } = await this.supabase
            .getClient()
            .from('payments')
            .select('*, customers!payments_customer_id_fkey(profiles!customers_id_fkey(full_name, email))')
            .order('created_at', { ascending: false });
        if (error)
            throw new common_1.BadRequestException(error.message);
        return data;
    }
};
exports.PaymentsService = PaymentsService;
exports.PaymentsService = PaymentsService = PaymentsService_1 = __decorate([
    (0, common_1.Injectable)(),
    __metadata("design:paramtypes", [supabase_service_1.SupabaseService,
        config_1.ConfigService,
        notifications_service_1.NotificationsService,
        tips_service_1.TipsService])
], PaymentsService);
//# sourceMappingURL=payments.service.js.map