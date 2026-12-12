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
exports.ChauffeurDocumentsController = void 0;
const common_1 = require("@nestjs/common");
const platform_express_1 = require("@nestjs/platform-express");
const jwt_auth_guard_1 = require("../auth/guards/jwt-auth.guard");
const roles_guard_1 = require("../auth/guards/roles.guard");
const roles_decorator_1 = require("../auth/decorators/roles.decorator");
const current_user_decorator_1 = require("../auth/decorators/current-user.decorator");
const enums_1 = require("../common/enums");
const chauffeur_documents_service_1 = require("./chauffeur-documents.service");
const MAX_SIZE_BYTES = 8 * 1024 * 1024;
let ChauffeurDocumentsController = class ChauffeurDocumentsController {
    constructor(documentsService) {
        this.documentsService = documentsService;
    }
    uploadLicense(user, file) {
        if (!file)
            throw new common_1.BadRequestException('No file uploaded');
        return this.documentsService.uploadLicense(user.id, file);
    }
    uploadInsurance(user, expiry, file) {
        if (!file)
            throw new common_1.BadRequestException('No file uploaded');
        return this.documentsService.uploadInsurance(user.id, file, expiry);
    }
};
exports.ChauffeurDocumentsController = ChauffeurDocumentsController;
__decorate([
    (0, common_1.Post)('license'),
    (0, common_1.UseInterceptors)((0, platform_express_1.FileInterceptor)('file', { limits: { fileSize: MAX_SIZE_BYTES } })),
    __param(0, (0, current_user_decorator_1.CurrentUser)()),
    __param(1, (0, common_1.UploadedFile)()),
    __metadata("design:type", Function),
    __metadata("design:paramtypes", [Object, Object]),
    __metadata("design:returntype", void 0)
], ChauffeurDocumentsController.prototype, "uploadLicense", null);
__decorate([
    (0, common_1.Post)('insurance'),
    (0, common_1.UseInterceptors)((0, platform_express_1.FileInterceptor)('file', { limits: { fileSize: MAX_SIZE_BYTES } })),
    __param(0, (0, current_user_decorator_1.CurrentUser)()),
    __param(1, (0, common_1.Body)('expiry')),
    __param(2, (0, common_1.UploadedFile)()),
    __metadata("design:type", Function),
    __metadata("design:paramtypes", [Object, Object, Object]),
    __metadata("design:returntype", void 0)
], ChauffeurDocumentsController.prototype, "uploadInsurance", null);
exports.ChauffeurDocumentsController = ChauffeurDocumentsController = __decorate([
    (0, common_1.UseGuards)(jwt_auth_guard_1.JwtAuthGuard, roles_guard_1.RolesGuard),
    (0, roles_decorator_1.Roles)(enums_1.AppRole.CHAUFFEUR),
    (0, common_1.Controller)('chauffeur-documents'),
    __metadata("design:paramtypes", [chauffeur_documents_service_1.ChauffeurDocumentsService])
], ChauffeurDocumentsController);
//# sourceMappingURL=chauffeur-documents.controller.js.map