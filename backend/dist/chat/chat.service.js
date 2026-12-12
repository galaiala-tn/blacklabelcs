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
exports.ChatService = void 0;
const common_1 = require("@nestjs/common");
const supabase_service_1 = require("../supabase/supabase.service");
const enums_1 = require("../common/enums");
let ChatService = class ChatService {
    constructor(supabase) {
        this.supabase = supabase;
    }
    async assertInvolved(reservationId, user) {
        const { data: reservation, error } = await this.supabase
            .getClient()
            .from('reservations')
            .select('id, customer_id, chauffeur_id')
            .eq('id', reservationId)
            .single();
        if (error || !reservation)
            throw new common_1.NotFoundException('Reservation not found');
        const involved = reservation.customer_id === user.id || reservation.chauffeur_id === user.id;
        if (!involved && user.role !== enums_1.AppRole.ADMIN) {
            throw new common_1.ForbiddenException('You are not part of this trip');
        }
        return reservation;
    }
    async sendMessage(sender, dto) {
        await this.assertInvolved(dto.reservationId, sender);
        const { data, error } = await this.supabase
            .getClient()
            .from('chat_messages')
            .insert({
            reservation_id: dto.reservationId,
            sender_id: sender.id,
            message: dto.message,
        })
            .select()
            .single();
        if (error)
            throw new common_1.BadRequestException(error.message);
        return data;
    }
    async getHistory(reservationId, user) {
        await this.assertInvolved(reservationId, user);
        const { data, error } = await this.supabase
            .getClient()
            .from('chat_messages')
            .select('*')
            .eq('reservation_id', reservationId)
            .order('created_at', { ascending: true });
        if (error)
            throw new common_1.BadRequestException(error.message);
        return data;
    }
    async markRead(reservationId, user) {
        await this.assertInvolved(reservationId, user);
        const { error } = await this.supabase
            .getClient()
            .from('chat_messages')
            .update({ read_at: new Date().toISOString() })
            .eq('reservation_id', reservationId)
            .neq('sender_id', user.id)
            .is('read_at', null);
        if (error)
            throw new common_1.BadRequestException(error.message);
        return { ok: true };
    }
};
exports.ChatService = ChatService;
exports.ChatService = ChatService = __decorate([
    (0, common_1.Injectable)(),
    __metadata("design:paramtypes", [supabase_service_1.SupabaseService])
], ChatService);
//# sourceMappingURL=chat.service.js.map