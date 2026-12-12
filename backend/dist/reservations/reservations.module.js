"use strict";
var __decorate = (this && this.__decorate) || function (decorators, target, key, desc) {
    var c = arguments.length, r = c < 3 ? target : desc === null ? desc = Object.getOwnPropertyDescriptor(target, key) : desc, d;
    if (typeof Reflect === "object" && typeof Reflect.decorate === "function") r = Reflect.decorate(decorators, target, key, desc);
    else for (var i = decorators.length - 1; i >= 0; i--) if (d = decorators[i]) r = (c < 3 ? d(r) : c > 3 ? d(target, key, r) : d(target, key)) || r;
    return c > 3 && r && Object.defineProperty(target, key, r), r;
};
Object.defineProperty(exports, "__esModule", { value: true });
exports.ReservationsModule = void 0;
const common_1 = require("@nestjs/common");
const reservations_controller_1 = require("./reservations.controller");
const reservations_service_1 = require("./reservations.service");
const pricing_module_1 = require("../pricing/pricing.module");
const maps_module_1 = require("../maps/maps.module");
const notifications_module_1 = require("../notifications/notifications.module");
const tracking_module_1 = require("../tracking/tracking.module");
const invoices_module_1 = require("../invoices/invoices.module");
const promo_module_1 = require("../promo/promo.module");
const credits_module_1 = require("../credits/credits.module");
let ReservationsModule = class ReservationsModule {
};
exports.ReservationsModule = ReservationsModule;
exports.ReservationsModule = ReservationsModule = __decorate([
    (0, common_1.Module)({
        imports: [pricing_module_1.PricingModule, maps_module_1.MapsModule, notifications_module_1.NotificationsModule, tracking_module_1.TrackingModule, invoices_module_1.InvoicesModule, promo_module_1.PromoModule, credits_module_1.CreditsModule],
        controllers: [reservations_controller_1.ReservationsController],
        providers: [reservations_service_1.ReservationsService],
        exports: [reservations_service_1.ReservationsService],
    })
], ReservationsModule);
//# sourceMappingURL=reservations.module.js.map