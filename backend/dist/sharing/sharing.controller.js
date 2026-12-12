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
exports.SharingController = void 0;
const common_1 = require("@nestjs/common");
const jwt_auth_guard_1 = require("../auth/guards/jwt-auth.guard");
const current_user_decorator_1 = require("../auth/decorators/current-user.decorator");
const sharing_service_1 = require("./sharing.service");
const sharing_dto_1 = require("./dto/sharing.dto");
let SharingController = class SharingController {
    constructor(sharingService) {
        this.sharingService = sharingService;
    }
    create(user, dto) {
        return this.sharingService.createLink(user.id, dto);
    }
    revoke(user, id) {
        return this.sharingService.revoke(user.id, id);
    }
    getJson(token) {
        return this.sharingService.getPublicTrip(token);
    }
    async getHtml(token, res) {
        try {
            const trip = await this.sharingService.getPublicTrip(token);
            res.send(this.renderHtml(trip, token));
        }
        catch (err) {
            res.status(200).send(this.renderError(err.message));
        }
    }
    renderHtml(trip, token) {
        const statusLabels = {
            pending: 'Pending', confirmed: 'Confirmed', chauffeur_assigned: 'Chauffeur assigned',
            on_the_way: 'Chauffeur on the way', arrived: 'Chauffeur arrived', in_progress: 'Trip in progress',
            completed: 'Trip completed', cancelled: 'Trip cancelled',
        };
        const locationLine = trip.lastLocation
            ? `Last known position: ${trip.lastLocation.lat.toFixed(4)}, ${trip.lastLocation.lng.toFixed(4)}
         <br><small>as of ${new Date(trip.lastLocation.at).toLocaleTimeString()}</small>`
            : 'Location not available yet.';
        return `<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <meta http-equiv="refresh" content="15">
  <title>BlackLabel — Trip ${trip.referenceCode}</title>
  <style>
    body { background:#0B0B0B; color:#F5F5F5; font-family: Arial, sans-serif; padding:24px; max-width:480px; margin:0 auto; }
    h1 { color:#D4AF37; font-size:20px; letter-spacing:2px; }
    .card { background:#1A1A1A; border:1px solid #2A2A2A; border-radius:12px; padding:20px; margin-top:16px; }
    .label { color:#AAAAAA; font-size:12px; text-transform:uppercase; letter-spacing:1px; }
    .value { font-size:16px; margin-bottom:14px; }
    .status { color:#D4AF37; font-weight:bold; }
  </style>
</head>
<body>
  <h1>BLACKLABEL CAR SERVICES</h1>
  <div class="card">
    <div class="label">Status</div>
    <div class="value status">${statusLabels[trip.status] ?? trip.status}</div>

    <div class="label">Pickup</div>
    <div class="value">${trip.pickupAddress}</div>

    ${trip.destinationAddress ? `<div class="label">Destination</div><div class="value">${trip.destinationAddress}</div>` : ''}

    ${trip.chauffeurFirstName ? `<div class="label">Chauffeur</div><div class="value">${trip.chauffeurFirstName}</div>` : ''}

    <div class="label">Live tracking</div>
    <div class="value">${locationLine}</div>
  </div>
  <p style="color:#666;font-size:11px;margin-top:16px;">This page refreshes automatically. Reference: ${trip.referenceCode}</p>
</body>
</html>`;
    }
    renderError(message) {
        return `<!DOCTYPE html>
<html><head><meta charset="UTF-8"><title>BlackLabel</title>
<style>body{background:#0B0B0B;color:#F5F5F5;font-family:Arial,sans-serif;padding:40px;text-align:center;}</style>
</head><body><h2>Link unavailable</h2><p>${message}</p></body></html>`;
    }
};
exports.SharingController = SharingController;
__decorate([
    (0, common_1.UseGuards)(jwt_auth_guard_1.JwtAuthGuard),
    (0, common_1.Post)('sharing'),
    __param(0, (0, current_user_decorator_1.CurrentUser)()),
    __param(1, (0, common_1.Body)()),
    __metadata("design:type", Function),
    __metadata("design:paramtypes", [Object, sharing_dto_1.CreateShareLinkDto]),
    __metadata("design:returntype", void 0)
], SharingController.prototype, "create", null);
__decorate([
    (0, common_1.UseGuards)(jwt_auth_guard_1.JwtAuthGuard),
    (0, common_1.Delete)('sharing/:id'),
    __param(0, (0, current_user_decorator_1.CurrentUser)()),
    __param(1, (0, common_1.Param)('id')),
    __metadata("design:type", Function),
    __metadata("design:paramtypes", [Object, String]),
    __metadata("design:returntype", void 0)
], SharingController.prototype, "revoke", null);
__decorate([
    (0, common_1.Get)('public/track/:token'),
    __param(0, (0, common_1.Param)('token')),
    __metadata("design:type", Function),
    __metadata("design:paramtypes", [String]),
    __metadata("design:returntype", void 0)
], SharingController.prototype, "getJson", null);
__decorate([
    (0, common_1.Get)('public/track/:token/view'),
    (0, common_1.Header)('Content-Type', 'text/html; charset=utf-8'),
    __param(0, (0, common_1.Param)('token')),
    __param(1, (0, common_1.Res)()),
    __metadata("design:type", Function),
    __metadata("design:paramtypes", [String, Object]),
    __metadata("design:returntype", Promise)
], SharingController.prototype, "getHtml", null);
exports.SharingController = SharingController = __decorate([
    (0, common_1.Controller)(),
    __metadata("design:paramtypes", [sharing_service_1.SharingService])
], SharingController);
//# sourceMappingURL=sharing.controller.js.map