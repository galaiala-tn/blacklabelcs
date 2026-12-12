"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.PRICING_SETTINGS_DEFAULTS = exports.DEFAULT_DISTANCE_TIERS = exports.DEFAULT_CATEGORY_CONFIG = void 0;
const pricing_types_1 = require("./dto/pricing.types");
exports.DEFAULT_CATEGORY_CONFIG = {
    [pricing_types_1.VehicleCategoryCode.BUSINESS]: {
        code: pricing_types_1.VehicleCategoryCode.BUSINESS,
        minPriceOneWay: 90,
        hourlyRate: 85,
        minHours: 3,
        stopRateMinPerKm: 6,
        stopRateMaxPerKm: 9,
    },
    [pricing_types_1.VehicleCategoryCode.BUSINESS_VAN]: {
        code: pricing_types_1.VehicleCategoryCode.BUSINESS_VAN,
        minPriceOneWay: 110,
        hourlyRate: 120,
        minHours: 3,
        stopRateMinPerKm: 8,
        stopRateMaxPerKm: 11,
    },
    [pricing_types_1.VehicleCategoryCode.FIRST_CLASS]: {
        code: pricing_types_1.VehicleCategoryCode.FIRST_CLASS,
        minPriceOneWay: 160,
        hourlyRate: 180,
        minHours: 3,
        stopRateMinPerKm: 12,
        stopRateMaxPerKm: 16,
    },
};
exports.DEFAULT_DISTANCE_TIERS = {
    [pricing_types_1.VehicleCategoryCode.BUSINESS]: [
        { minKm: 20, maxKm: 30, ratePerKm: 4.47 },
        { minKm: 31, maxKm: 50, ratePerKm: 4.15 },
        { minKm: 51, maxKm: 100, ratePerKm: 3.85 },
        { minKm: 101, maxKm: 200, ratePerKm: 3.0 },
        { minKm: 200, maxKm: null, ratePerKm: 2.7 },
    ],
    [pricing_types_1.VehicleCategoryCode.BUSINESS_VAN]: [
        { minKm: 20, maxKm: 30, ratePerKm: 4.95 },
        { minKm: 31, maxKm: 50, ratePerKm: 4.65 },
        { minKm: 51, maxKm: 100, ratePerKm: 4.4 },
        { minKm: 101, maxKm: 200, ratePerKm: 3.8 },
        { minKm: 200, maxKm: null, ratePerKm: 3.2 },
    ],
    [pricing_types_1.VehicleCategoryCode.FIRST_CLASS]: [
        { minKm: 20, maxKm: 30, ratePerKm: 7.8 },
        { minKm: 31, maxKm: 50, ratePerKm: 7.5 },
        { minKm: 51, maxKm: 100, ratePerKm: 7.0 },
        { minKm: 101, maxKm: 200, ratePerKm: 5.0 },
        { minKm: 200, maxKm: null, ratePerKm: 4.0 },
    ],
};
exports.PRICING_SETTINGS_DEFAULTS = {
    serviceTaxMultiplier: 1.199,
    meetAndGreetFee: 30,
    oneWayMinDistanceKm: 19,
};
//# sourceMappingURL=pricing.constants.js.map