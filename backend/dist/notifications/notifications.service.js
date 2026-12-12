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
var NotificationsService_1;
Object.defineProperty(exports, "__esModule", { value: true });
exports.NotificationsService = void 0;
const common_1 = require("@nestjs/common");
const supabase_service_1 = require("../supabase/supabase.service");
const enums_1 = require("../common/enums");
const TEMPLATES = {
    [enums_1.NotificationType.RESERVATION_CONFIRMED]: {
        title: 'Reservation confirmed',
        body: 'Your BlackLabel reservation has been confirmed.',
    },
    [enums_1.NotificationType.CHAUFFEUR_ASSIGNED]: {
        title: 'Chauffeur assigned',
        body: 'A chauffeur has been assigned to your reservation.',
    },
    [enums_1.NotificationType.CHAUFFEUR_ON_THE_WAY]: {
        title: 'Chauffeur is on the way',
        body: 'Your chauffeur is on the way to the pickup location.',
    },
    [enums_1.NotificationType.CHAUFFEUR_ARRIVED]: {
        title: 'Chauffeur has arrived',
        body: 'Your chauffeur is waiting at the pickup location.',
    },
    [enums_1.NotificationType.TRIP_COMPLETED]: {
        title: 'Trip completed',
        body: 'Your trip is complete. Thank you for choosing BlackLabel. You can now tip and rate your driver.',
    },
    [enums_1.NotificationType.PAYMENT_RECEIVED]: {
        title: 'Payment received',
        body: 'Your payment was successfully processed.',
    },
    [enums_1.NotificationType.GENERAL]: {
        title: 'BlackLabel Car Services',
        body: '',
    },
};
let NotificationsService = NotificationsService_1 = class NotificationsService {
    constructor(supabase) {
        this.supabase = supabase;
        this.logger = new common_1.Logger(NotificationsService_1.name);
    }
    async sendTemplate(userId, type, reservationId, data) {
        const template = TEMPLATES[type];
        return this.send({ userId, reservationId, type, title: template.title, body: template.body, data });
    }
    async send(input) {
        const { data, error } = await this.supabase
            .getClient()
            .from('notifications')
            .insert({
            user_id: input.userId,
            reservation_id: input.reservationId ?? null,
            type: input.type,
            title: input.title,
            body: input.body,
            data: input.data ?? null,
        })
            .select()
            .single();
        if (error) {
            this.logger.error(`Failed to persist/deliver notification: ${error.message}`);
            return null;
        }
        return data;
    }
    async listForUser(userId) {
        const { data, error } = await this.supabase
            .getClient()
            .from('notifications')
            .select('*')
            .eq('user_id', userId)
            .order('created_at', { ascending: false });
        if (error)
            throw error;
        return data;
    }
    async markRead(notificationId, userId) {
        const { data, error } = await this.supabase
            .getClient()
            .from('notifications')
            .update({ is_read: true })
            .eq('id', notificationId)
            .eq('user_id', userId)
            .select()
            .single();
        if (error)
            throw error;
        return data;
    }
    async delete(notificationId, userId) {
        const { error } = await this.supabase
            .getClient()
            .from('notifications')
            .delete()
            .eq('id', notificationId)
            .eq('user_id', userId);
        if (error) {
            this.logger.error(`Failed to delete notification ${notificationId}: ${error.message}`);
            throw error;
        }
        return { success: true };
    }
    async deleteAll(userId) {
        const { error } = await this.supabase
            .getClient()
            .from('notifications')
            .delete()
            .eq('user_id', userId);
        if (error) {
            this.logger.error(`Failed to delete all notifications for user ${userId}: ${error.message}`);
            throw error;
        }
        return { success: true };
    }
};
exports.NotificationsService = NotificationsService;
exports.NotificationsService = NotificationsService = NotificationsService_1 = __decorate([
    (0, common_1.Injectable)(),
    __metadata("design:paramtypes", [supabase_service_1.SupabaseService])
], NotificationsService);
//# sourceMappingURL=notifications.service.js.map