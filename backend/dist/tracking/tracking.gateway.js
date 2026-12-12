"use strict";
var __createBinding = (this && this.__createBinding) || (Object.create ? (function(o, m, k, k2) {
    if (k2 === undefined) k2 = k;
    var desc = Object.getOwnPropertyDescriptor(m, k);
    if (!desc || ("get" in desc ? !m.__esModule : desc.writable || desc.configurable)) {
      desc = { enumerable: true, get: function() { return m[k]; } };
    }
    Object.defineProperty(o, k2, desc);
}) : (function(o, m, k, k2) {
    if (k2 === undefined) k2 = k;
    o[k2] = m[k];
}));
var __setModuleDefault = (this && this.__setModuleDefault) || (Object.create ? (function(o, v) {
    Object.defineProperty(o, "default", { enumerable: true, value: v });
}) : function(o, v) {
    o["default"] = v;
});
var __decorate = (this && this.__decorate) || function (decorators, target, key, desc) {
    var c = arguments.length, r = c < 3 ? target : desc === null ? desc = Object.getOwnPropertyDescriptor(target, key) : desc, d;
    if (typeof Reflect === "object" && typeof Reflect.decorate === "function") r = Reflect.decorate(decorators, target, key, desc);
    else for (var i = decorators.length - 1; i >= 0; i--) if (d = decorators[i]) r = (c < 3 ? d(r) : c > 3 ? d(target, key, r) : d(target, key)) || r;
    return c > 3 && r && Object.defineProperty(target, key, r), r;
};
var __importStar = (this && this.__importStar) || (function () {
    var ownKeys = function(o) {
        ownKeys = Object.getOwnPropertyNames || function (o) {
            var ar = [];
            for (var k in o) if (Object.prototype.hasOwnProperty.call(o, k)) ar[ar.length] = k;
            return ar;
        };
        return ownKeys(o);
    };
    return function (mod) {
        if (mod && mod.__esModule) return mod;
        var result = {};
        if (mod != null) for (var k = ownKeys(mod), i = 0; i < k.length; i++) if (k[i] !== "default") __createBinding(result, mod, k[i]);
        __setModuleDefault(result, mod);
        return result;
    };
})();
var __metadata = (this && this.__metadata) || function (k, v) {
    if (typeof Reflect === "object" && typeof Reflect.metadata === "function") return Reflect.metadata(k, v);
};
var __param = (this && this.__param) || function (paramIndex, decorator) {
    return function (target, key) { decorator(target, key, paramIndex); }
};
var TrackingGateway_1;
Object.defineProperty(exports, "__esModule", { value: true });
exports.TrackingGateway = void 0;
const common_1 = require("@nestjs/common");
const config_1 = require("@nestjs/config");
const websockets_1 = require("@nestjs/websockets");
const socket_io_1 = require("socket.io");
const jwt = __importStar(require("jsonwebtoken"));
const supabase_service_1 = require("../supabase/supabase.service");
const enums_1 = require("../common/enums");
let TrackingGateway = TrackingGateway_1 = class TrackingGateway {
    constructor(config, supabase) {
        this.config = config;
        this.supabase = supabase;
        this.logger = new common_1.Logger(TrackingGateway_1.name);
    }
    async handleConnection(client) {
        try {
            const user = await this.authenticate(client);
            client.data.user = user;
            this.logger.debug(`Socket connected: ${client.id} (user ${user.id}, role ${user.role})`);
        }
        catch (err) {
            this.logger.warn(`Rejected socket connection: ${err.message}`);
            client.disconnect(true);
        }
    }
    handleDisconnect(client) {
        this.logger.debug(`Socket disconnected: ${client.id}`);
    }
    handleJoin(client, payload) {
        client.join(this.room(payload.reservationId));
        return { joined: payload.reservationId };
    }
    handleLeave(client, payload) {
        client.leave(this.room(payload.reservationId));
        return { left: payload.reservationId };
    }
    async handleLocationUpdate(client, payload) {
        const user = client.data.user;
        if (user.role !== enums_1.AppRole.CHAUFFEUR) {
            throw new common_1.UnauthorizedException('Only chauffeurs can push location updates');
        }
        await this.supabase
            .getClient()
            .from('tracking_history')
            .insert({
            reservation_id: payload.reservationId,
            chauffeur_id: user.id,
            lat: payload.lat,
            lng: payload.lng,
            heading: payload.heading ?? null,
            speed_kmh: payload.speedKmh ?? null,
        });
        await this.supabase
            .getClient()
            .from('chauffeurs')
            .update({ current_lat: payload.lat, current_lng: payload.lng })
            .eq('id', user.id);
        this.server.to(this.room(payload.reservationId)).emit('location:update', {
            reservationId: payload.reservationId,
            lat: payload.lat,
            lng: payload.lng,
            heading: payload.heading,
            speedKmh: payload.speedKmh,
            at: new Date().toISOString(),
        });
        return { ok: true };
    }
    broadcastReservationEvent(reservationId, event, payload) {
        this.server.to(this.room(reservationId)).emit(event, payload);
    }
    room(reservationId) {
        return `reservation:${reservationId}`;
    }
    async authenticate(client) {
        const token = client.handshake.auth?.token ??
            client.handshake.query?.token;
        if (!token)
            throw new Error('Missing auth token');
        const secret = this.config.get('supabase.jwtSecret');
        const decoded = jwt.verify(token, secret);
        const { data, error } = await this.supabase
            .getClient()
            .from('profiles')
            .select('id, role, is_active')
            .eq('id', decoded.sub)
            .single();
        if (error || !data || !data.is_active)
            throw new Error('Invalid user');
        return { id: data.id, role: data.role };
    }
};
exports.TrackingGateway = TrackingGateway;
__decorate([
    (0, websockets_1.WebSocketServer)(),
    __metadata("design:type", socket_io_1.Server)
], TrackingGateway.prototype, "server", void 0);
__decorate([
    (0, websockets_1.SubscribeMessage)('reservation:join'),
    __param(0, (0, websockets_1.ConnectedSocket)()),
    __param(1, (0, websockets_1.MessageBody)()),
    __metadata("design:type", Function),
    __metadata("design:paramtypes", [socket_io_1.Socket, Object]),
    __metadata("design:returntype", void 0)
], TrackingGateway.prototype, "handleJoin", null);
__decorate([
    (0, websockets_1.SubscribeMessage)('reservation:leave'),
    __param(0, (0, websockets_1.ConnectedSocket)()),
    __param(1, (0, websockets_1.MessageBody)()),
    __metadata("design:type", Function),
    __metadata("design:paramtypes", [socket_io_1.Socket, Object]),
    __metadata("design:returntype", void 0)
], TrackingGateway.prototype, "handleLeave", null);
__decorate([
    (0, websockets_1.SubscribeMessage)('location:update'),
    __param(0, (0, websockets_1.ConnectedSocket)()),
    __param(1, (0, websockets_1.MessageBody)()),
    __metadata("design:type", Function),
    __metadata("design:paramtypes", [socket_io_1.Socket, Object]),
    __metadata("design:returntype", Promise)
], TrackingGateway.prototype, "handleLocationUpdate", null);
exports.TrackingGateway = TrackingGateway = TrackingGateway_1 = __decorate([
    (0, websockets_1.WebSocketGateway)({ namespace: '/tracking', cors: { origin: '*' } }),
    __metadata("design:paramtypes", [config_1.ConfigService,
        supabase_service_1.SupabaseService])
], TrackingGateway);
//# sourceMappingURL=tracking.gateway.js.map