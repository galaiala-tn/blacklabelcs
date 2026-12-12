"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.round2 = round2;
exports.lookupRatePerKm = lookupRatePerKm;
exports.calculateOneWayBasePrice = calculateOneWayBasePrice;
exports.calculateHourlyBasePrice = calculateHourlyBasePrice;
exports.calculateStopsPrice = calculateStopsPrice;
exports.calculateFinalPrice = calculateFinalPrice;
const common_1 = require("@nestjs/common");
function round2(value) {
    return Math.round((value + Number.EPSILON) * 100) / 100;
}
function lookupRatePerKm(distanceKm, tiers) {
    const candidates = tiers.filter((t) => distanceKm >= t.minKm && (t.maxKm === null || distanceKm <= t.maxKm));
    if (candidates.length === 0) {
        throw new common_1.BadRequestException(`No pricing tier found for ${distanceKm}km`);
    }
    candidates.sort((a, b) => {
        const aOpen = a.maxKm === null ? 1 : 0;
        const bOpen = b.maxKm === null ? 1 : 0;
        if (aOpen !== bOpen)
            return aOpen - bOpen;
        return b.minKm - a.minKm;
    });
    return candidates[0].ratePerKm;
}
function calculateOneWayBasePrice(distanceKm, config, tiers, minDistanceKm) {
    if (distanceKm <= 0) {
        throw new common_1.BadRequestException('Distance must be greater than 0km');
    }
    if (distanceKm <= minDistanceKm) {
        return config.minPriceOneWay;
    }
    const rate = lookupRatePerKm(distanceKm, tiers);
    return round2(distanceKm * rate);
}
function calculateHourlyBasePrice(hours, config) {
    if (hours <= 0) {
        throw new common_1.BadRequestException('Booked hours must be greater than 0');
    }
    const effectiveHours = Math.max(hours, config.minHours);
    return round2(config.hourlyRate * effectiveHours);
}
function calculateStopsPrice(extraKm, ratePerKm, config) {
    if (extraKm < 0) {
        throw new common_1.BadRequestException('Extra distance for stops cannot be negative');
    }
    if (ratePerKm < config.stopRateMinPerKm || ratePerKm > config.stopRateMaxPerKm) {
        throw new common_1.BadRequestException(`Stop rate ${ratePerKm} is out of the allowed range [${config.stopRateMinPerKm}, ${config.stopRateMaxPerKm}] for ${config.code}`);
    }
    return round2(extraKm * ratePerKm);
}
function calculateFinalPrice(basePrice, stopsPrice, optionsPrice, taxMultiplier) {
    const subtotal = round2(basePrice + stopsPrice + optionsPrice);
    const totalPrice = round2(subtotal * taxMultiplier);
    return {
        basePrice,
        stopsPrice,
        optionsPrice,
        subtotal,
        taxMultiplier,
        totalPrice,
    };
}
//# sourceMappingURL=pricing.calculator.js.map