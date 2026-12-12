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
var __param = (this && this.__param) || function (paramIndex, decorator) {
    return function (target, key) { decorator(target, key, paramIndex); }
};
Object.defineProperty(exports, "__esModule", { value: true });
exports.PricingController = void 0;
const common_1 = require("@nestjs/common");
const jwt_auth_guard_1 = require("../auth/guards/jwt-auth.guard");
const pricing_service_1 = require("./pricing.service");
const quote_price_dto_1 = require("./dto/quote-price.dto");
let PricingController = class PricingController {
    constructor(pricingService) {
        this.pricingService = pricingService;
    }
    async quote(dto) {
        if (dto.type === 'one_way_transfer') {
            if (dto.distanceKm === undefined) {
                throw new common_1.BadRequestException('distanceKm is required for one_way_transfer');
            }
            return this.pricingService.quoteOneWayTransfer({
                categoryId: dto.categoryId,
                distanceKm: dto.distanceKm,
                extraStopsKm: dto.extraStopsKm,
                stopRatePerKm: dto.stopRatePerKm,
                meetAndGreet: dto.meetAndGreet,
            });
        }
        if (dto.hours === undefined) {
            throw new common_1.BadRequestException('hours is required for hourly_chauffeur');
        }
        return this.pricingService.quoteHourlyChauffeur({
            categoryId: dto.categoryId,
            hours: dto.hours,
            extraStopsKm: dto.extraStopsKm,
            stopRatePerKm: dto.stopRatePerKm,
            meetAndGreet: dto.meetAndGreet,
        });
    }
};
exports.PricingController = PricingController;
__decorate([
    (0, common_1.Post)('quote'),
    __param(0, (0, common_1.Body)()),
    __metadata("design:type", Function),
    __metadata("design:paramtypes", [quote_price_dto_1.QuotePriceDto]),
    __metadata("design:returntype", Promise)
], PricingController.prototype, "quote", null);
exports.PricingController = PricingController = __decorate([
    (0, common_1.UseGuards)(jwt_auth_guard_1.JwtAuthGuard),
    (0, common_1.Controller)('pricing'),
    __metadata("design:paramtypes", [pricing_service_1.PricingService])
], PricingController);
//# sourceMappingURL=pricing.controller.js.map