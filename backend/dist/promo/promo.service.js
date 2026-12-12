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
exports.PromoService = void 0;
const common_1 = require("@nestjs/common");
const supabase_service_1 = require("../supabase/supabase.service");
let PromoService = class PromoService {
    constructor(supabase) {
        this.supabase = supabase;
    }
    async create(dto) {
        const { data, error } = await this.supabase
            .getClient()
            .from('promo_codes')
            .insert({
            code: dto.code.toUpperCase(),
            description: dto.description ?? null,
            discount_type: dto.discountType,
            discount_value: dto.discountValue,
            max_discount_amount: dto.maxDiscountAmount ?? null,
            min_trip_amount: dto.minTripAmount ?? 0,
            valid_from: dto.validFrom ?? new Date().toISOString(),
            valid_until: dto.validUntil ?? null,
            max_total_uses: dto.maxTotalUses ?? null,
            max_uses_per_customer: dto.maxUsesPerCustomer ?? 1,
            applicable_category_ids: dto.applicableCategoryIds ?? null,
        })
            .select()
            .single();
        if (error) {
            if (error.code === '23505')
                throw new common_1.BadRequestException('A promo code with this code already exists');
            throw new common_1.BadRequestException(error.message);
        }
        return data;
    }
    async update(id, dto) {
        const payload = {};
        if (dto.isActive !== undefined)
            payload.is_active = dto.isActive;
        if (dto.validUntil !== undefined)
            payload.valid_until = dto.validUntil;
        const { data, error } = await this.supabase
            .getClient()
            .from('promo_codes')
            .update(payload)
            .eq('id', id)
            .select()
            .single();
        if (error || !data)
            throw new common_1.NotFoundException('Promo code not found');
        return data;
    }
    async listAll() {
        const { data, error } = await this.supabase
            .getClient()
            .from('promo_codes')
            .select('*')
            .order('created_at', { ascending: false });
        if (error)
            throw new common_1.BadRequestException(error.message);
        return data;
    }
    async remove(id) {
        const { error, count } = await this.supabase
            .getClient()
            .from('promo_codes')
            .delete({ count: 'exact' })
            .eq('id', id);
        if (error)
            throw new common_1.BadRequestException(error.message);
        if (!count)
            throw new common_1.NotFoundException('Promo code not found');
        return { deleted: true };
    }
    async preview(customerId, dto) {
        const { data, error } = await this.supabase.getClient().rpc('preview_promo_discount', {
            p_code: dto.code,
            p_customer_id: customerId,
            p_subtotal: dto.subtotal,
            p_category_id: dto.categoryId,
        });
        if (error) {
            throw new common_1.BadRequestException(error.message);
        }
        return { discount: Number(data) };
    }
    async redeem(promoCode, customerId, reservationId, discountAmount) {
        const client = this.supabase.getClient();
        const { data: promo, error: promoError } = await client
            .from('promo_codes')
            .select('id, times_used')
            .ilike('code', promoCode)
            .single();
        if (promoError || !promo)
            throw new common_1.BadRequestException('Promo code not found at redemption time');
        const { error: redemptionError } = await client.from('promo_code_redemptions').insert({
            promo_code_id: promo.id,
            customer_id: customerId,
            reservation_id: reservationId,
            discount_amount: discountAmount,
        });
        if (redemptionError)
            throw new common_1.BadRequestException(redemptionError.message);
        await client
            .from('promo_codes')
            .update({ times_used: promo.times_used + 1 })
            .eq('id', promo.id);
        return { id: promo.id };
    }
    async findByCode(code) {
        const { data, error } = await this.supabase
            .getClient()
            .from('promo_codes')
            .select('*')
            .ilike('code', code)
            .single();
        if (error || !data)
            throw new common_1.NotFoundException('Promo code not found');
        return data;
    }
};
exports.PromoService = PromoService;
exports.PromoService = PromoService = __decorate([
    (0, common_1.Injectable)(),
    __metadata("design:paramtypes", [supabase_service_1.SupabaseService])
], PromoService);
//# sourceMappingURL=promo.service.js.map