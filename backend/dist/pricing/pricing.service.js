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
var PricingService_1;
Object.defineProperty(exports, "__esModule", { value: true });
exports.PricingService = void 0;
const common_1 = require("@nestjs/common");
const supabase_service_1 = require("../supabase/supabase.service");
const pricing_calculator_1 = require("./pricing.calculator");
let PricingService = PricingService_1 = class PricingService {
    constructor(supabase) {
        this.supabase = supabase;
        this.logger = new common_1.Logger(PricingService_1.name);
    }
    async getCategoryConfig(categoryId) {
        const { data, error } = await this.supabase
            .getClient()
            .from('vehicle_categories')
            .select('code, min_price_one_way, hourly_rate, min_hours, stop_rate_min_per_km, stop_rate_max_per_km')
            .eq('id', categoryId)
            .eq('is_active', true)
            .single();
        if (error || !data) {
            throw new common_1.NotFoundException(`Vehicle category ${categoryId} not found or inactive`);
        }
        return {
            code: data.code,
            minPriceOneWay: Number(data.min_price_one_way),
            hourlyRate: Number(data.hourly_rate),
            minHours: Number(data.min_hours),
            stopRateMinPerKm: Number(data.stop_rate_min_per_km),
            stopRateMaxPerKm: Number(data.stop_rate_max_per_km),
        };
    }
    async getDistanceTiers(categoryId) {
        const { data, error } = await this.supabase
            .getClient()
            .from('pricing_tiers')
            .select('min_km, max_km, rate_per_km')
            .eq('category_id', categoryId);
        if (error) {
            throw new common_1.BadRequestException(`Could not load pricing tiers: ${error.message}`);
        }
        return (data ?? []).map((t) => ({
            minKm: Number(t.min_km),
            maxKm: t.max_km === null ? null : Number(t.max_km),
            ratePerKm: Number(t.rate_per_km),
        }));
    }
    async getSetting(key) {
        const { data, error } = await this.supabase
            .getClient()
            .from('pricing_settings')
            .select('value')
            .eq('key', key)
            .single();
        if (error || !data) {
            throw new common_1.NotFoundException(`Pricing setting "${key}" not found`);
        }
        return Number(data.value);
    }
    async quoteOneWayTransfer(input) {
        const [config, tiers, minDistanceKm, taxMultiplier, meetAndGreetFee] = await Promise.all([
            this.getCategoryConfig(input.categoryId),
            this.getDistanceTiers(input.categoryId),
            this.getSetting('one_way_min_distance_km'),
            this.getSetting('service_tax_multiplier'),
            this.getSetting('meet_and_greet_fee'),
        ]);
        const basePrice = (0, pricing_calculator_1.calculateOneWayBasePrice)(input.distanceKm, config, tiers, minDistanceKm);
        const stopsPrice = input.extraStopsKm && input.extraStopsKm > 0
            ? (0, pricing_calculator_1.calculateStopsPrice)(input.extraStopsKm, this.resolveStopRate(input, config), config)
            : 0;
        const optionsPrice = input.meetAndGreet ? meetAndGreetFee : 0;
        return (0, pricing_calculator_1.calculateFinalPrice)(basePrice, stopsPrice, optionsPrice, taxMultiplier);
    }
    async quoteHourlyChauffeur(input) {
        const [config, taxMultiplier, meetAndGreetFee] = await Promise.all([
            this.getCategoryConfig(input.categoryId),
            this.getSetting('service_tax_multiplier'),
            this.getSetting('meet_and_greet_fee'),
        ]);
        const basePrice = (0, pricing_calculator_1.calculateHourlyBasePrice)(input.hours, config);
        const stopsPrice = input.extraStopsKm && input.extraStopsKm > 0
            ? (0, pricing_calculator_1.calculateStopsPrice)(input.extraStopsKm, this.resolveStopRate(input, config), config)
            : 0;
        const optionsPrice = input.meetAndGreet ? meetAndGreetFee : 0;
        return (0, pricing_calculator_1.calculateFinalPrice)(basePrice, stopsPrice, optionsPrice, taxMultiplier);
    }
    resolveStopRate(input, config) {
        if (input.stopRatePerKm !== undefined)
            return input.stopRatePerKm;
        return (config.stopRateMinPerKm + config.stopRateMaxPerKm) / 2;
    }
};
exports.PricingService = PricingService;
exports.PricingService = PricingService = PricingService_1 = __decorate([
    (0, common_1.Injectable)(),
    __metadata("design:paramtypes", [supabase_service_1.SupabaseService])
], PricingService);
//# sourceMappingURL=pricing.service.js.map