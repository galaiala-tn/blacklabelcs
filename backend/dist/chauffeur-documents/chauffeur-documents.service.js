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
exports.ChauffeurDocumentsService = void 0;
const common_1 = require("@nestjs/common");
const config_1 = require("@nestjs/config");
const supabase_service_1 = require("../supabase/supabase.service");
const BUCKET = 'chauffeur-documents';
let ChauffeurDocumentsService = class ChauffeurDocumentsService {
    constructor(supabase, config) {
        this.supabase = supabase;
        this.config = config;
    }
    async uploadLicense(chauffeurId, file) {
        const path = await this.upload(chauffeurId, 'license', file);
        await this.markPendingReview(chauffeurId, { license_document_url: path });
        return { path };
    }
    async uploadInsurance(chauffeurId, file, expiry) {
        const path = await this.upload(chauffeurId, 'insurance', file);
        await this.markPendingReview(chauffeurId, {
            insurance_document_url: path,
            insurance_expiry: expiry ?? null,
        });
        return { path };
    }
    async upload(chauffeurId, kind, file) {
        const ext = file.originalname.split('.').pop() ?? 'pdf';
        const path = `${chauffeurId}/${kind}.${ext}`;
        const { error } = await this.supabase
            .getClient()
            .storage.from(BUCKET)
            .upload(path, file.buffer, { contentType: file.mimetype, upsert: true });
        if (error)
            throw new common_1.BadRequestException(`Upload failed: ${error.message}`);
        return path;
    }
    async markPendingReview(chauffeurId, extra) {
        await this.supabase
            .getClient()
            .from('chauffeurs')
            .update({ ...extra, verification_status: 'pending', verified_at: null, verified_by: null })
            .eq('id', chauffeurId);
    }
    async getDownloadUrl(chauffeurId, path) {
        const { data, error } = await this.supabase
            .getClient()
            .storage.from(BUCKET)
            .createSignedUrl(path, 60 * 10);
        if (error || !data)
            throw new common_1.BadRequestException('Could not create document link');
        return { url: data.signedUrl };
    }
};
exports.ChauffeurDocumentsService = ChauffeurDocumentsService;
exports.ChauffeurDocumentsService = ChauffeurDocumentsService = __decorate([
    (0, common_1.Injectable)(),
    __metadata("design:paramtypes", [supabase_service_1.SupabaseService,
        config_1.ConfigService])
], ChauffeurDocumentsService);
//# sourceMappingURL=chauffeur-documents.service.js.map