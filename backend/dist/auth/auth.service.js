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
var AuthService_1;
Object.defineProperty(exports, "__esModule", { value: true });
exports.AuthService = void 0;
const common_1 = require("@nestjs/common");
const config_1 = require("@nestjs/config");
const supabase_js_1 = require("@supabase/supabase-js");
const supabase_service_1 = require("../supabase/supabase.service");
const enums_1 = require("../common/enums");
let AuthService = AuthService_1 = class AuthService {
    constructor(supabase, config) {
        this.supabase = supabase;
        this.config = config;
        this.logger = new common_1.Logger(AuthService_1.name);
        this.publicClient = (0, supabase_js_1.createClient)(this.config.get('supabase.url'), this.config.get('supabase.anonKey'), { auth: { autoRefreshToken: false, persistSession: false } });
    }
    async register(dto) {
        const role = dto.role ?? enums_1.AppRole.CUSTOMER;
        if (role === enums_1.AppRole.CHAUFFEUR && !dto.licenseNumber) {
            throw new common_1.BadRequestException('licenseNumber is required when registering as a chauffeur');
        }
        const { data, error } = await this.supabase.getClient().auth.admin.createUser({
            email: dto.email,
            password: dto.password,
            email_confirm: true,
            user_metadata: {
                full_name: dto.fullName,
                role,
                phone: dto.phone,
                license_number: dto.licenseNumber,
            },
        });
        if (error || !data.user) {
            this.logger.error(`Supabase admin.createUser failed for ${dto.email}: ${this.describeError(error)}`);
            throw new common_1.BadRequestException(this.extractMessage(error));
        }
        return this.login({ email: dto.email, password: dto.password });
    }
    async login(dto) {
        const { data, error } = await this.publicClient.auth.signInWithPassword({
            email: dto.email,
            password: dto.password,
        });
        if (error || !data.session) {
            throw new common_1.UnauthorizedException(error?.message ?? 'Invalid credentials');
        }
        const profile = await this.getProfile(data.user.id);
        return {
            accessToken: data.session.access_token,
            refreshToken: data.session.refresh_token,
            expiresAt: data.session.expires_at,
            user: profile,
        };
    }
    async refresh(dto) {
        const { data, error } = await this.publicClient.auth.refreshSession({
            refresh_token: dto.refreshToken,
        });
        if (error || !data.session) {
            throw new common_1.UnauthorizedException('Could not refresh session');
        }
        return {
            accessToken: data.session.access_token,
            refreshToken: data.session.refresh_token,
            expiresAt: data.session.expires_at,
        };
    }
    async getProfile(userId) {
        const { data, error } = await this.supabase
            .getClient()
            .from('profiles')
            .select('id, role, full_name, email, phone, avatar_url, is_active, created_at')
            .eq('id', userId)
            .single();
        if (error || !data) {
            throw new common_1.UnauthorizedException('User profile not found');
        }
        return data;
    }
    async updateProfile(userId, updates) {
        const patch = {};
        if (updates.fullName !== undefined) {
            const trimmed = updates.fullName.trim();
            if (!trimmed) {
                throw new common_1.BadRequestException('fullName cannot be empty');
            }
            patch.full_name = trimmed;
        }
        if (updates.phone !== undefined) {
            const trimmed = updates.phone.trim();
            if (!trimmed) {
                throw new common_1.BadRequestException('phone cannot be empty');
            }
            patch.phone = trimmed;
        }
        if (Object.keys(patch).length === 0) {
            return this.getProfile(userId);
        }
        const { data, error } = await this.supabase
            .getClient()
            .from('profiles')
            .update(patch)
            .eq('id', userId)
            .select('id, role, full_name, email, phone, avatar_url, is_active, created_at')
            .single();
        if (error || !data) {
            this.logger.error(`Profile update failed for ${userId}: ${this.describeError(error)}`);
            throw new common_1.BadRequestException('Could not update profile');
        }
        return data;
    }
    async uploadAvatar(userId, file) {
        if (!file) {
            throw new common_1.BadRequestException('No file uploaded');
        }
        const { data: existingProfile } = await this.supabase
            .getClient()
            .from('profiles')
            .select('avatar_url')
            .eq('id', userId)
            .single();
        const oldAvatarUrl = existingProfile?.avatar_url;
        const ext = file.originalname.split('.').pop() || 'jpg';
        const path = `${userId}/${Date.now()}.${ext}`;
        const { error: uploadError } = await this.supabase
            .getClient()
            .storage.from('photo')
            .upload(path, file.buffer, {
            contentType: file.mimetype,
            upsert: true,
        });
        if (uploadError) {
            this.logger.error(`Avatar upload failed for ${userId}: ${this.describeError(uploadError)}`);
            throw new common_1.BadRequestException('Avatar upload failed');
        }
        const { data: publicUrlData } = this.supabase
            .getClient()
            .storage.from('photo')
            .getPublicUrl(path);
        const avatarUrl = publicUrlData.publicUrl;
        const { error: updateError } = await this.supabase
            .getClient()
            .from('profiles')
            .update({ avatar_url: avatarUrl })
            .eq('id', userId);
        if (updateError) {
            this.logger.error(`Profile avatar_url update failed for ${userId}: ${this.describeError(updateError)}`);
            throw new common_1.BadRequestException('Could not save avatar');
        }
        if (oldAvatarUrl) {
            const oldPath = this.extractStoragePath(oldAvatarUrl);
            if (oldPath) {
                const { error: removeError } = await this.supabase
                    .getClient()
                    .storage.from('photo')
                    .remove([oldPath]);
                if (removeError) {
                    this.logger.warn(`Could not delete old avatar for ${userId}: ${this.describeError(removeError)}`);
                }
            }
        }
        return { avatar_url: avatarUrl };
    }
    extractStoragePath(url) {
        const marker = '/object/public/photo/';
        const idx = url.indexOf(marker);
        if (idx === -1)
            return null;
        return url.substring(idx + marker.length);
    }
    async testSupabase() {
        try {
            const { data, error } = await this.supabase.getClient().auth.admin.listUsers();
            if (error) {
                return { success: false, error: error.message };
            }
            return { success: true, usersCount: data.users.length };
        }
        catch (err) {
            return { success: false, error: err instanceof Error ? err.message : 'Unknown error' };
        }
    }
    extractMessage(error) {
        if (!error)
            return 'Registration failed';
        const e = error;
        return e.message || e.msg || e.error_description || `Registration failed (status ${e.status ?? 'unknown'})`;
    }
    describeError(error) {
        try {
            return JSON.stringify(error, Object.getOwnPropertyNames(error));
        }
        catch {
            return String(error);
        }
    }
};
exports.AuthService = AuthService;
exports.AuthService = AuthService = AuthService_1 = __decorate([
    (0, common_1.Injectable)(),
    __metadata("design:paramtypes", [supabase_service_1.SupabaseService,
        config_1.ConfigService])
], AuthService);
//# sourceMappingURL=auth.service.js.map