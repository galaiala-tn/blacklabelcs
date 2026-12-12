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
exports.JwtStrategy = void 0;
const common_1 = require("@nestjs/common");
const config_1 = require("@nestjs/config");
const passport_1 = require("@nestjs/passport");
const supabase_service_1 = require("../../supabase/supabase.service");
const passport_jwt_1 = require("passport-jwt");
const jwks_rsa_1 = require("jwks-rsa");
let JwtStrategy = class JwtStrategy extends (0, passport_1.PassportStrategy)(passport_jwt_1.Strategy) {
    constructor(config, supabase) {
        super({
            jwtFromRequest: passport_jwt_1.ExtractJwt.fromAuthHeaderAsBearerToken(),
            ignoreExpiration: false,
            algorithms: ['ES256'],
            secretOrKeyProvider: (0, jwks_rsa_1.passportJwtSecret)({
                jwksUri: `${config.get('supabase.url')}/auth/v1/.well-known/jwks.json`,
                cache: true,
                rateLimit: true,
            }),
        });
        this.supabase = supabase;
    }
    async validate(payload) {
        const { data, error } = await this.supabase
            .getClient()
            .from('profiles')
            .select('id, role, full_name, email, is_active')
            .eq('id', payload.sub)
            .single();
        if (error || !data) {
            throw new common_1.UnauthorizedException('User profile not found');
        }
        if (!data.is_active) {
            throw new common_1.UnauthorizedException('Account is deactivated');
        }
        return {
            id: data.id,
            email: data.email,
            role: data.role,
            fullName: data.full_name,
        };
    }
};
exports.JwtStrategy = JwtStrategy;
exports.JwtStrategy = JwtStrategy = __decorate([
    (0, common_1.Injectable)(),
    __metadata("design:paramtypes", [config_1.ConfigService,
        supabase_service_1.SupabaseService])
], JwtStrategy);
//# sourceMappingURL=jwt.strategy.js.map