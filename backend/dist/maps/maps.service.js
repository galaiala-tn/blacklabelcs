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
var MapsService_1;
Object.defineProperty(exports, "__esModule", { value: true });
exports.MapsService = void 0;
const common_1 = require("@nestjs/common");
const config_1 = require("@nestjs/config");
let MapsService = MapsService_1 = class MapsService {
    constructor(config) {
        this.config = config;
        this.logger = new common_1.Logger(MapsService_1.name);
        this.apiKey = this.config.get('googleMaps.apiKey') ?? '';
    }
    ensureApiKey() {
        if (!this.apiKey) {
            throw new common_1.BadRequestException('GOOGLE_MAPS_API_KEY is not configured on the backend (see .env.example)');
        }
    }
    async calculateRoute(origin, destination, waypoints = []) {
        this.ensureApiKey();
        const params = new URLSearchParams({
            origin: `${origin.lat},${origin.lng}`,
            destination: `${destination.lat},${destination.lng}`,
            key: this.apiKey,
        });
        if (waypoints.length > 0) {
            params.set('waypoints', waypoints.map((w) => `${w.lat},${w.lng}`).join('|'));
        }
        const url = `https://maps.googleapis.com/maps/api/directions/json?${params.toString()}`;
        let json;
        try {
            const res = await fetch(url);
            json = await res.json();
        }
        catch (err) {
            this.logger.error('Google Directions API request failed', err);
            throw new common_1.BadGatewayException('Could not reach the Google Maps routing service');
        }
        if (json.status !== 'OK' || !json.routes?.length) {
            throw new common_1.BadRequestException(`Could not compute route: ${json.status ?? 'unknown error'}`);
        }
        const legs = json.routes[0].legs;
        const result = {
            totalDistanceKm: 0,
            totalDurationMinutes: 0,
            legs: [],
        };
        for (const leg of legs) {
            const distanceKm = round2(leg.distance.value / 1000);
            const durationMinutes = Math.round(leg.duration.value / 60);
            result.legs.push({ distanceKm, durationMinutes });
            result.totalDistanceKm = round2(result.totalDistanceKm + distanceKm);
            result.totalDurationMinutes += durationMinutes;
        }
        return result;
    }
    async calculateDirectDistance(origin, destination) {
        return this.calculateRoute(origin, destination, []);
    }
    async autocompletePlaces(input, sessionToken, language = 'en') {
        this.ensureApiKey();
        const trimmed = input?.trim() ?? '';
        if (trimmed.length === 0) {
            return [];
        }
        const params = new URLSearchParams({
            input: trimmed,
            key: this.apiKey,
            language,
        });
        if (sessionToken) {
            params.set('sessiontoken', sessionToken);
        }
        const url = `https://maps.googleapis.com/maps/api/place/autocomplete/json?${params.toString()}`;
        let json;
        try {
            const res = await fetch(url);
            json = await res.json();
        }
        catch (err) {
            this.logger.error('Google Places Autocomplete request failed', err);
            throw new common_1.BadGatewayException('Could not reach the Google Places service');
        }
        if (json.status === 'ZERO_RESULTS') {
            return [];
        }
        if (json.status !== 'OK') {
            this.logger.warn(`Places Autocomplete non-OK status: ${json.status} ${json.error_message ?? ''}`);
            throw new common_1.BadRequestException(`Could not fetch suggestions: ${json.status ?? 'unknown error'}`);
        }
        return json.predictions.map((p) => ({
            placeId: p.place_id,
            description: p.description,
        }));
    }
    async getPlaceDetails(placeId, sessionToken) {
        this.ensureApiKey();
        if (!placeId) {
            throw new common_1.BadRequestException('placeId is required');
        }
        const params = new URLSearchParams({
            place_id: placeId,
            key: this.apiKey,
            fields: 'formatted_address,geometry',
        });
        if (sessionToken) {
            params.set('sessiontoken', sessionToken);
        }
        const url = `https://maps.googleapis.com/maps/api/place/details/json?${params.toString()}`;
        let json;
        try {
            const res = await fetch(url);
            json = await res.json();
        }
        catch (err) {
            this.logger.error('Google Place Details request failed', err);
            throw new common_1.BadGatewayException('Could not reach the Google Places service');
        }
        if (json.status !== 'OK' || !json.result) {
            throw new common_1.BadRequestException(`Could not fetch place details: ${json.status ?? 'unknown error'}`);
        }
        const result = json.result;
        return {
            placeId,
            formattedAddress: result.formatted_address,
            lat: result.geometry.location.lat,
            lng: result.geometry.location.lng,
        };
    }
};
exports.MapsService = MapsService;
exports.MapsService = MapsService = MapsService_1 = __decorate([
    (0, common_1.Injectable)(),
    __metadata("design:paramtypes", [config_1.ConfigService])
], MapsService);
function round2(value) {
    return Math.round((value + Number.EPSILON) * 100) / 100;
}
//# sourceMappingURL=maps.service.js.map