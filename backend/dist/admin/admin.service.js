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
exports.AdminService = void 0;
const common_1 = require("@nestjs/common");
const supabase_service_1 = require("../supabase/supabase.service");
const enums_1 = require("../common/enums");
let AdminService = class AdminService {
    constructor(supabase) {
        this.supabase = supabase;
    }
    async createUser(dto) {
        if (dto.role === enums_1.AppRole.CHAUFFEUR && !dto.licenseNumber) {
            throw new common_1.BadRequestException('licenseNumber is required when creating a chauffeur');
        }
        const { data, error } = await this.supabase.getClient().auth.admin.createUser({
            email: dto.email,
            password: dto.password,
            email_confirm: true,
            user_metadata: {
                full_name: dto.fullName,
                role: dto.role,
                phone: dto.phone,
                license_number: dto.licenseNumber,
            },
        });
        if (error || !data.user) {
            throw new common_1.BadRequestException(error?.message ?? 'Could not create user');
        }
        const { data: profile } = await this.supabase
            .getClient()
            .from('profiles')
            .select('id, role, full_name, email, phone, is_active')
            .eq('id', data.user.id)
            .single();
        return profile ?? { id: data.user.id, role: dto.role, fullName: dto.fullName, email: dto.email };
    }
    async getStats() {
        const client = this.supabase.getClient();
        const [{ count: totalCustomers }, { count: totalChauffeurs }, { count: activeTrips }, { count: completedTrips }, { count: cancelledTrips }, { data: revenueRows },] = await Promise.all([
            client.from('customers').select('*', { count: 'exact', head: true }),
            client.from('chauffeurs').select('*', { count: 'exact', head: true }),
            client
                .from('reservations')
                .select('*', { count: 'exact', head: true })
                .in('status', ['confirmed', 'chauffeur_assigned', 'on_the_way', 'arrived', 'in_progress']),
            client.from('reservations').select('*', { count: 'exact', head: true }).eq('status', 'completed'),
            client.from('reservations').select('*', { count: 'exact', head: true }).eq('status', 'cancelled'),
            client.from('reservations').select('total_price').eq('status', 'completed'),
        ]);
        const totalRevenue = (revenueRows ?? []).reduce((sum, r) => sum + Number(r.total_price), 0);
        const { data: byCategory } = await client
            .from('reservations')
            .select('category_id, vehicle_categories(display_name)')
            .eq('status', 'completed');
        const categoryBreakdown = {};
        for (const row of byCategory ?? []) {
            const name = row.vehicle_categories?.display_name ?? 'Unknown';
            categoryBreakdown[name] = (categoryBreakdown[name] ?? 0) + 1;
        }
        return {
            totalCustomers: totalCustomers ?? 0,
            totalChauffeurs: totalChauffeurs ?? 0,
            activeTrips: activeTrips ?? 0,
            completedTrips: completedTrips ?? 0,
            cancelledTrips: cancelledTrips ?? 0,
            totalRevenue: round2(totalRevenue),
            completedTripsByCategory: categoryBreakdown,
        };
    }
    async listCustomers() {
        const { data, error } = await this.supabase
            .getClient()
            .from('customers')
            .select('*, profiles!customers_id_fkey(full_name, email, phone, is_active, created_at)')
            .order('created_at', { ascending: false });
        if (error)
            throw new common_1.BadRequestException(error.message);
        return data;
    }
    async setCustomerActive(customerId, dto) {
        const { data, error } = await this.supabase
            .getClient()
            .from('profiles')
            .update({ is_active: dto.isActive })
            .eq('id', customerId)
            .select()
            .single();
        if (error || !data)
            throw new common_1.NotFoundException('Customer not found');
        return data;
    }
    async listChauffeurs() {
        const { data, error } = await this.supabase
            .getClient()
            .from('chauffeurs')
            .select('*, profiles!chauffeurs_id_fkey(full_name, email, phone, is_active), vehicles!fk_chauffeurs_vehicle(make, model, plate_number)')
            .order('created_at', { ascending: false });
        if (error)
            throw new common_1.BadRequestException(error.message);
        return data;
    }
    async updateChauffeur(chauffeurId, dto) {
        const payload = {};
        if (dto.licenseNumber !== undefined)
            payload.license_number = dto.licenseNumber;
        if (dto.status !== undefined)
            payload.status = dto.status;
        if (dto.vehicleId !== undefined)
            payload.vehicle_id = dto.vehicleId;
        const { data, error } = await this.supabase
            .getClient()
            .from('chauffeurs')
            .update(payload)
            .eq('id', chauffeurId)
            .select()
            .single();
        if (error || !data)
            throw new common_1.NotFoundException('Chauffeur not found');
        return data;
    }
    async verifyChauffeur(chauffeurId, adminId, dto) {
        const { data, error } = await this.supabase
            .getClient()
            .from('chauffeurs')
            .update({
            verification_status: dto.status,
            verification_notes: dto.notes ?? null,
            verified_at: new Date().toISOString(),
            verified_by: adminId,
        })
            .eq('id', chauffeurId)
            .select()
            .single();
        if (error || !data)
            throw new common_1.NotFoundException('Chauffeur not found');
        return data;
    }
    async listPendingVerifications() {
        const { data, error } = await this.supabase
            .getClient()
            .from('chauffeurs')
            .select('*, profiles!chauffeurs_id_fkey(full_name, email, phone)')
            .eq('verification_status', 'pending')
            .order('created_at', { ascending: true });
        if (error)
            throw new common_1.BadRequestException(error.message);
        return data;
    }
    async createGiftCard(dto) {
        const code = (dto.code ?? this.generateGiftCardCode()).toUpperCase();
        const { data, error } = await this.supabase
            .getClient()
            .from('gift_cards')
            .insert({
            code,
            initial_value: dto.initialValue,
            remaining_value: dto.initialValue,
            expires_at: dto.expiresAt ?? null,
        })
            .select()
            .single();
        if (error) {
            if (error.code === '23505')
                throw new common_1.BadRequestException('A gift card with this code already exists');
            throw new common_1.BadRequestException(error.message);
        }
        return data;
    }
    async listGiftCards() {
        const { data, error } = await this.supabase
            .getClient()
            .from('gift_cards')
            .select('*')
            .order('created_at', { ascending: false });
        if (error)
            throw new common_1.BadRequestException(error.message);
        return data;
    }
    generateGiftCardCode() {
        const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
        let code = 'GC-';
        for (let i = 0; i < 8; i++)
            code += chars[Math.floor(Math.random() * chars.length)];
        return code;
    }
};
exports.AdminService = AdminService;
exports.AdminService = AdminService = __decorate([
    (0, common_1.Injectable)(),
    __metadata("design:paramtypes", [supabase_service_1.SupabaseService])
], AdminService);
function round2(value) {
    return Math.round((value + Number.EPSILON) * 100) / 100;
}
//# sourceMappingURL=admin.service.js.map