"use strict";
var __decorate = (this && this.__decorate) || function (decorators, target, key, desc) {
    var c = arguments.length, r = c < 3 ? target : desc === null ? desc = Object.getOwnPropertyDescriptor(target, key) : desc, d;
    if (typeof Reflect === "object" && typeof Reflect.decorate === "function") r = Reflect.decorate(decorators, target, key, desc);
    else for (var i = decorators.length - 1; i >= 0; i--) if (d = decorators[i]) r = (c < 3 ? d(r) : c > 3 ? d(target, key, r) : d(target, key)) || r;
    return c > 3 && r && Object.defineProperty(target, key, r), r;
};
var __importDefault = (this && this.__importDefault) || function (mod) {
    return (mod && mod.__esModule) ? mod : { "default": mod };
};
Object.defineProperty(exports, "__esModule", { value: true });
exports.AppModule = void 0;
const common_1 = require("@nestjs/common");
const config_1 = require("@nestjs/config");
const schedule_1 = require("@nestjs/schedule");
const configuration_1 = __importDefault(require("./config/configuration"));
const supabase_module_1 = require("./supabase/supabase.module");
const auth_module_1 = require("./auth/auth.module");
const pricing_module_1 = require("./pricing/pricing.module");
const vehicles_module_1 = require("./vehicles/vehicles.module");
const maps_module_1 = require("./maps/maps.module");
const reservations_module_1 = require("./reservations/reservations.module");
const payments_module_1 = require("./payments/payments.module");
const invoices_module_1 = require("./invoices/invoices.module");
const notifications_module_1 = require("./notifications/notifications.module");
const tracking_module_1 = require("./tracking/tracking.module");
const admin_module_1 = require("./admin/admin.module");
const locations_module_1 = require("./locations/locations.module");
const reviews_module_1 = require("./reviews/reviews.module");
const promo_module_1 = require("./promo/promo.module");
const recurring_bookings_module_1 = require("./recurring-bookings/recurring-bookings.module");
const chat_module_1 = require("./chat/chat.module");
const earnings_module_1 = require("./earnings/earnings.module");
const sharing_module_1 = require("./sharing/sharing.module");
const credits_module_1 = require("./credits/credits.module");
const chauffeur_documents_module_1 = require("./chauffeur-documents/chauffeur-documents.module");
let AppModule = class AppModule {
};
exports.AppModule = AppModule;
exports.AppModule = AppModule = __decorate([
    (0, common_1.Module)({
        imports: [
            config_1.ConfigModule.forRoot({ isGlobal: true, load: [configuration_1.default] }),
            schedule_1.ScheduleModule.forRoot(),
            supabase_module_1.SupabaseModule,
            auth_module_1.AuthModule,
            pricing_module_1.PricingModule,
            vehicles_module_1.VehiclesModule,
            maps_module_1.MapsModule,
            notifications_module_1.NotificationsModule,
            tracking_module_1.TrackingModule,
            invoices_module_1.InvoicesModule,
            payments_module_1.PaymentsModule,
            promo_module_1.PromoModule,
            credits_module_1.CreditsModule,
            reservations_module_1.ReservationsModule,
            admin_module_1.AdminModule,
            locations_module_1.LocationsModule,
            reviews_module_1.ReviewsModule,
            recurring_bookings_module_1.RecurringBookingsModule,
            chat_module_1.ChatModule,
            earnings_module_1.EarningsModule,
            sharing_module_1.SharingModule,
            chauffeur_documents_module_1.ChauffeurDocumentsModule,
        ],
    })
], AppModule);
//# sourceMappingURL=app.module.js.map