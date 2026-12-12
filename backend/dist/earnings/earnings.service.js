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
exports.EarningsService = void 0;
const common_1 = require("@nestjs/common");
const supabase_service_1 = require("../supabase/supabase.service");
let EarningsService = class EarningsService {
    constructor(supabase) {
        this.supabase = supabase;
    }
    async getForChauffeur(chauffeurId) {
        const client = this.supabase.getClient();
        const [{ data: trips, error: tripsError }, { data: tips, error: tipsError }] = await Promise.all([
            client
                .from('chauffeur_earnings')
                .select('*')
                .eq('chauffeur_id', chauffeurId)
                .order('completed_at', { ascending: false }),
            client
                .from('tips')
                .select('reservation_id, amount')
                .eq('chauffeur_id', chauffeurId)
                .eq('status', 'paid'),
        ]);
        if (tripsError)
            throw new common_1.BadRequestException(tripsError.message);
        if (tipsError)
            throw new common_1.BadRequestException(tipsError.message);
        const tipByReservation = new Map();
        for (const tip of tips ?? []) {
            tipByReservation.set(tip.reservation_id, Number(tip.amount));
        }
        const tripsWithTips = (trips ?? []).map((row) => ({
            ...row,
            tip_amount: tipByReservation.get(row.reservation_id) ?? 0,
        }));
        const totalRideEarnings = tripsWithTips.reduce((sum, row) => sum + Number(row.chauffeur_earning), 0);
        const totalTips = (tips ?? []).reduce((sum, tip) => sum + Number(tip.amount), 0);
        return {
            totalEarnings: round2(totalRideEarnings + totalTips),
            totalTips: round2(totalTips),
            totalTrips: tripsWithTips.length,
            trips: tripsWithTips,
        };
    }
};
exports.EarningsService = EarningsService;
exports.EarningsService = EarningsService = __decorate([
    (0, common_1.Injectable)(),
    __metadata("design:paramtypes", [supabase_service_1.SupabaseService])
], EarningsService);
function round2(value) {
    return Math.round((value + Number.EPSILON) * 100) / 100;
}
//# sourceMappingURL=earnings.service.js.map