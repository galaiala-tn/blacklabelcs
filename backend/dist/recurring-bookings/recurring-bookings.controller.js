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
exports.RecurringBookingsController = void 0;
const common_1 = require("@nestjs/common");
const jwt_auth_guard_1 = require("../auth/guards/jwt-auth.guard");
const roles_guard_1 = require("../auth/guards/roles.guard");
const roles_decorator_1 = require("../auth/decorators/roles.decorator");
const current_user_decorator_1 = require("../auth/decorators/current-user.decorator");
const enums_1 = require("../common/enums");
const recurring_bookings_service_1 = require("./recurring-bookings.service");
const recurring_bookings_dto_1 = require("./dto/recurring-bookings.dto");
let RecurringBookingsController = class RecurringBookingsController {
    constructor(recurringBookingsService) {
        this.recurringBookingsService = recurringBookingsService;
    }
    create(user, dto) {
        return this.recurringBookingsService.create(user.id, dto);
    }
    list(user) {
        return this.recurringBookingsService.listForCustomer(user.id);
    }
    update(user, id, dto) {
        return this.recurringBookingsService.update(user.id, id, dto);
    }
    remove(user, id) {
        return this.recurringBookingsService.remove(user.id, id);
    }
    runNow() {
        return this.recurringBookingsService.generateDueReservations();
    }
};
exports.RecurringBookingsController = RecurringBookingsController;
__decorate([
    (0, common_1.Post)(),
    __param(0, (0, current_user_decorator_1.CurrentUser)()),
    __param(1, (0, common_1.Body)()),
    __metadata("design:type", Function),
    __metadata("design:paramtypes", [Object, recurring_bookings_dto_1.CreateRecurringBookingDto]),
    __metadata("design:returntype", void 0)
], RecurringBookingsController.prototype, "create", null);
__decorate([
    (0, common_1.Get)(),
    __param(0, (0, current_user_decorator_1.CurrentUser)()),
    __metadata("design:type", Function),
    __metadata("design:paramtypes", [Object]),
    __metadata("design:returntype", void 0)
], RecurringBookingsController.prototype, "list", null);
__decorate([
    (0, common_1.Put)(':id'),
    __param(0, (0, current_user_decorator_1.CurrentUser)()),
    __param(1, (0, common_1.Param)('id')),
    __param(2, (0, common_1.Body)()),
    __metadata("design:type", Function),
    __metadata("design:paramtypes", [Object, String, recurring_bookings_dto_1.UpdateRecurringBookingDto]),
    __metadata("design:returntype", void 0)
], RecurringBookingsController.prototype, "update", null);
__decorate([
    (0, common_1.Delete)(':id'),
    __param(0, (0, current_user_decorator_1.CurrentUser)()),
    __param(1, (0, common_1.Param)('id')),
    __metadata("design:type", Function),
    __metadata("design:paramtypes", [Object, String]),
    __metadata("design:returntype", void 0)
], RecurringBookingsController.prototype, "remove", null);
__decorate([
    (0, common_1.UseGuards)(roles_guard_1.RolesGuard),
    (0, roles_decorator_1.Roles)(enums_1.AppRole.ADMIN),
    (0, common_1.Post)('run-now'),
    __metadata("design:type", Function),
    __metadata("design:paramtypes", []),
    __metadata("design:returntype", void 0)
], RecurringBookingsController.prototype, "runNow", null);
exports.RecurringBookingsController = RecurringBookingsController = __decorate([
    (0, common_1.UseGuards)(jwt_auth_guard_1.JwtAuthGuard),
    (0, common_1.Controller)('recurring-bookings'),
    __metadata("design:paramtypes", [recurring_bookings_service_1.RecurringBookingsService])
], RecurringBookingsController);
//# sourceMappingURL=recurring-bookings.controller.js.map