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
exports.CreditsService = void 0;
const common_1 = require("@nestjs/common");
const supabase_service_1 = require("../supabase/supabase.service");
let CreditsService = class CreditsService {
    constructor(supabase) {
        this.supabase = supabase;
    }
    async getBalance(customerId) {
        const { data, error } = await this.supabase
            .getClient()
            .from('customers')
            .select('credit_balance')
            .eq('id', customerId)
            .single();
        if (error || !data)
            throw new common_1.NotFoundException('Customer not found');
        return { balance: Number(data.credit_balance) };
    }
    async listTransactions(customerId) {
        const { data, error } = await this.supabase
            .getClient()
            .from('credit_transactions')
            .select('*')
            .eq('customer_id', customerId)
            .order('created_at', { ascending: false });
        if (error)
            throw new common_1.BadRequestException(error.message);
        return data;
    }
    async redeemGiftCard(customerId, dto) {
        const { data, error } = await this.supabase.getClient().rpc('redeem_gift_card', {
            p_code: dto.code,
            p_customer_id: customerId,
        });
        if (error)
            throw new common_1.BadRequestException(error.message);
        return { credited: Number(data) };
    }
    async getReferralInfo(userId) {
        const client = this.supabase.getClient();
        const { data: profile, error } = await client
            .from('profiles')
            .select('referral_code')
            .eq('id', userId)
            .single();
        if (error || !profile)
            throw new common_1.NotFoundException('Profile not found');
        const { count } = await client
            .from('profiles')
            .select('*', { count: 'exact', head: true })
            .eq('referred_by', userId);
        return { referralCode: profile.referral_code, totalReferred: count ?? 0 };
    }
    async debitForTrip(customerId, amount, reservationId) {
        if (amount <= 0)
            return;
        const { error } = await this.supabase.getClient().from('credit_transactions').insert({
            customer_id: customerId,
            amount: -amount,
            type: 'trip_redemption',
            description: 'Applied to trip fare',
            related_reservation_id: reservationId,
        });
        if (error)
            throw new common_1.BadRequestException(error.message);
    }
};
exports.CreditsService = CreditsService;
exports.CreditsService = CreditsService = __decorate([
    (0, common_1.Injectable)(),
    __metadata("design:paramtypes", [supabase_service_1.SupabaseService])
], CreditsService);
//# sourceMappingURL=credits.service.js.map