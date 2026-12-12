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
var RecurringBookingsService_1;
Object.defineProperty(exports, "__esModule", { value: true });
exports.RecurringBookingsService = void 0;
const common_1 = require("@nestjs/common");
const schedule_1 = require("@nestjs/schedule");
const supabase_service_1 = require("../supabase/supabase.service");
const reservations_service_1 = require("../reservations/reservations.service");
const DAY_CODES = ['SU', 'MO', 'TU', 'WE', 'TH', 'FR', 'SA'];
let RecurringBookingsService = RecurringBookingsService_1 = class RecurringBookingsService {
    constructor(supabase, reservationsService) {
        this.supabase = supabase;
        this.reservationsService = reservationsService;
        this.logger = new common_1.Logger(RecurringBookingsService_1.name);
    }
    async create(customerId, dto) {
        if (dto.type === 'hourly_chauffeur' && (!dto.bookedHours || dto.bookedHours < 3)) {
            throw new common_1.BadRequestException('bookedHours (>= 3) is required for hourly_chauffeur templates');
        }
        if (dto.type === 'one_way_transfer' && !dto.destinationAddress) {
            throw new common_1.BadRequestException('destinationAddress is required for one_way_transfer templates');
        }
        const { data, error } = await this.supabase
            .getClient()
            .from('recurring_bookings')
            .insert({
            customer_id: customerId,
            category_id: dto.categoryId,
            type: dto.type,
            pickup_address: dto.pickupAddress,
            pickup_lat: dto.pickupLat,
            pickup_lng: dto.pickupLng,
            destination_address: dto.destinationAddress ?? null,
            destination_lat: dto.destinationLat ?? null,
            destination_lng: dto.destinationLng ?? null,
            booked_hours: dto.bookedHours ?? null,
            days_of_week: dto.daysOfWeek,
            time_of_day: dto.timeOfDay,
            meet_and_greet: dto.meetAndGreet ?? false,
            notes_for_chauffeur: dto.notesForChauffeur ?? null,
            starts_on: dto.startsOn ?? new Date().toISOString().slice(0, 10),
            ends_on: dto.endsOn ?? null,
        })
            .select()
            .single();
        if (error)
            throw new common_1.BadRequestException(error.message);
        return data;
    }
    async listForCustomer(customerId) {
        const { data, error } = await this.supabase
            .getClient()
            .from('recurring_bookings')
            .select('*, vehicle_categories(code, display_name)')
            .eq('customer_id', customerId)
            .order('created_at', { ascending: false });
        if (error)
            throw new common_1.BadRequestException(error.message);
        return data;
    }
    async update(customerId, id, dto) {
        const payload = {};
        if (dto.isActive !== undefined)
            payload.is_active = dto.isActive;
        if (dto.daysOfWeek !== undefined)
            payload.days_of_week = dto.daysOfWeek;
        if (dto.timeOfDay !== undefined)
            payload.time_of_day = dto.timeOfDay;
        if (dto.endsOn !== undefined)
            payload.ends_on = dto.endsOn;
        const { data, error } = await this.supabase
            .getClient()
            .from('recurring_bookings')
            .update(payload)
            .eq('id', id)
            .eq('customer_id', customerId)
            .select()
            .single();
        if (error || !data)
            throw new common_1.NotFoundException('Recurring booking not found');
        return data;
    }
    async remove(customerId, id) {
        const { error, count } = await this.supabase
            .getClient()
            .from('recurring_bookings')
            .delete({ count: 'exact' })
            .eq('id', id)
            .eq('customer_id', customerId);
        if (error)
            throw new common_1.BadRequestException(error.message);
        if (!count)
            throw new common_1.NotFoundException('Recurring booking not found');
        return { deleted: true };
    }
    async handleDailyGeneration() {
        await this.generateDueReservations();
    }
    async generateDueReservations() {
        const today = new Date();
        const todayStr = today.toISOString().slice(0, 10);
        const todayCode = DAY_CODES[today.getUTCDay()];
        const { data: templates, error } = await this.supabase
            .getClient()
            .from('recurring_bookings')
            .select('*')
            .eq('is_active', true)
            .contains('days_of_week', [todayCode])
            .lte('starts_on', todayStr)
            .or(`ends_on.is.null,ends_on.gte.${todayStr}`)
            .or(`last_generated_date.is.null,last_generated_date.lt.${todayStr}`);
        if (error) {
            this.logger.error(`Could not load recurring booking templates: ${error.message}`);
            return { generated: 0, failed: 0 };
        }
        let generated = 0;
        let failed = 0;
        for (const template of templates ?? []) {
            try {
                const [hours, minutes] = template.time_of_day.split(':').map(Number);
                const scheduledAt = new Date(Date.UTC(today.getUTCFullYear(), today.getUTCMonth(), today.getUTCDate(), hours, minutes));
                const reservation = await this.reservationsService.create(template.customer_id, {
                    type: template.type,
                    categoryId: template.category_id,
                    scheduledAt: scheduledAt.toISOString(),
                    pickupAddress: template.pickup_address,
                    pickupLat: template.pickup_lat,
                    pickupLng: template.pickup_lng,
                    destinationAddress: template.destination_address ?? undefined,
                    destinationLat: template.destination_lat ?? undefined,
                    destinationLng: template.destination_lng ?? undefined,
                    bookedHours: template.booked_hours ?? undefined,
                    meetAndGreet: template.meet_and_greet,
                    notesForChauffeur: template.notes_for_chauffeur ?? undefined,
                });
                await this.supabase
                    .getClient()
                    .from('reservations')
                    .update({ recurring_booking_id: template.id })
                    .eq('id', reservation.id);
                await this.supabase
                    .getClient()
                    .from('recurring_bookings')
                    .update({ last_generated_date: todayStr })
                    .eq('id', template.id);
                generated++;
            }
            catch (err) {
                failed++;
                this.logger.error(`Failed to generate reservation from recurring booking ${template.id}: ${err.message}`);
            }
        }
        this.logger.log(`Recurring bookings run: ${generated} generated, ${failed} failed`);
        return { generated, failed };
    }
};
exports.RecurringBookingsService = RecurringBookingsService;
__decorate([
    (0, schedule_1.Cron)('0 6 * * *', { name: 'generate-recurring-bookings' }),
    __metadata("design:type", Function),
    __metadata("design:paramtypes", []),
    __metadata("design:returntype", Promise)
], RecurringBookingsService.prototype, "handleDailyGeneration", null);
exports.RecurringBookingsService = RecurringBookingsService = RecurringBookingsService_1 = __decorate([
    (0, common_1.Injectable)(),
    __metadata("design:paramtypes", [supabase_service_1.SupabaseService,
        reservations_service_1.ReservationsService])
], RecurringBookingsService);
//# sourceMappingURL=recurring-bookings.service.js.map