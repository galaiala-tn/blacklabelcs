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
exports.LocationsService = void 0;
const common_1 = require("@nestjs/common");
const supabase_service_1 = require("../supabase/supabase.service");
let LocationsService = class LocationsService {
    constructor(supabase) {
        this.supabase = supabase;
    }
    async listForCustomer(customerId) {
        const { data, error } = await this.supabase
            .getClient()
            .from('locations')
            .select('*')
            .eq('customer_id', customerId)
            .order('created_at', { ascending: false });
        if (error)
            throw new common_1.BadRequestException(error.message);
        return data;
    }
    async create(customerId, dto) {
        const { data, error } = await this.supabase
            .getClient()
            .from('locations')
            .insert({
            customer_id: customerId,
            label: dto.label ?? null,
            formatted_address: dto.formattedAddress,
            place_id: dto.placeId ?? null,
            lat: dto.lat,
            lng: dto.lng,
        })
            .select()
            .single();
        if (error)
            throw new common_1.BadRequestException(error.message);
        return data;
    }
    async update(customerId, id, dto) {
        const payload = {};
        if (dto.label !== undefined)
            payload.label = dto.label;
        if (dto.formattedAddress !== undefined)
            payload.formatted_address = dto.formattedAddress;
        const { data, error } = await this.supabase
            .getClient()
            .from('locations')
            .update(payload)
            .eq('id', id)
            .eq('customer_id', customerId)
            .select()
            .single();
        if (error || !data)
            throw new common_1.NotFoundException('Location not found');
        return data;
    }
    async remove(customerId, id) {
        const { error, count } = await this.supabase
            .getClient()
            .from('locations')
            .delete({ count: 'exact' })
            .eq('id', id)
            .eq('customer_id', customerId);
        if (error)
            throw new common_1.BadRequestException(error.message);
        if (!count)
            throw new common_1.NotFoundException('Location not found');
        return { deleted: true };
    }
};
exports.LocationsService = LocationsService;
exports.LocationsService = LocationsService = __decorate([
    (0, common_1.Injectable)(),
    __metadata("design:paramtypes", [supabase_service_1.SupabaseService])
], LocationsService);
//# sourceMappingURL=locations.service.js.map