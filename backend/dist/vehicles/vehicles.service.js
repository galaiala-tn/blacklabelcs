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
exports.VehiclesService = void 0;
const common_1 = require("@nestjs/common");
const supabase_service_1 = require("../supabase/supabase.service");
let VehiclesService = class VehiclesService {
    constructor(supabase) {
        this.supabase = supabase;
    }
    async listCategories() {
        const { data, error } = await this.supabase
            .getClient()
            .from('vehicle_categories')
            .select('*')
            .eq('is_active', true)
            .order('min_price_one_way', { ascending: true });
        if (error)
            throw new common_1.BadRequestException(error.message);
        return data;
    }
    async updateCategory(id, dto) {
        const payload = {};
        if (dto.minPriceOneWay !== undefined)
            payload.min_price_one_way = dto.minPriceOneWay;
        if (dto.hourlyRate !== undefined)
            payload.hourly_rate = dto.hourlyRate;
        if (dto.stopRateMinPerKm !== undefined)
            payload.stop_rate_min_per_km = dto.stopRateMinPerKm;
        if (dto.stopRateMaxPerKm !== undefined)
            payload.stop_rate_max_per_km = dto.stopRateMaxPerKm;
        if (dto.isActive !== undefined)
            payload.is_active = dto.isActive;
        const { data, error } = await this.supabase
            .getClient()
            .from('vehicle_categories')
            .update(payload)
            .eq('id', id)
            .select()
            .single();
        if (error || !data)
            throw new common_1.NotFoundException('Vehicle category not found');
        return data;
    }
    async listVehicles() {
        const { data, error } = await this.supabase
            .getClient()
            .from('vehicles')
            .select('*, vehicle_categories(code, display_name)')
            .eq('is_active', true);
        if (error)
            throw new common_1.BadRequestException(error.message);
        return data;
    }
    async createVehicle(dto) {
        const { data, error } = await this.supabase
            .getClient()
            .from('vehicles')
            .insert({
            category_id: dto.categoryId,
            chauffeur_id: dto.chauffeurId,
            make: dto.make,
            model: dto.model,
            year: dto.year,
            color: dto.color,
            plate_number: dto.plateNumber,
            photo_url: dto.photoUrl,
        })
            .select()
            .single();
        if (error)
            throw new common_1.BadRequestException(error.message);
        return data;
    }
    async deleteVehicle(id) {
        const { data, error } = await this.supabase
            .getClient()
            .from('vehicles')
            .update({ is_active: false })
            .eq('id', id)
            .select()
            .single();
        if (error || !data)
            throw new common_1.NotFoundException('Vehicle not found');
        return data;
    }
};
exports.VehiclesService = VehiclesService;
exports.VehiclesService = VehiclesService = __decorate([
    (0, common_1.Injectable)(),
    __metadata("design:paramtypes", [supabase_service_1.SupabaseService])
], VehiclesService);
//# sourceMappingURL=vehicles.service.js.map