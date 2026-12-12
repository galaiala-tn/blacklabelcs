"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.STATUS_TO_NOTIFICATION = exports.ChauffeurStatus = exports.NotificationType = exports.InvoiceStatus = exports.PaymentMethod = exports.PaymentStatus = exports.ChauffeurTripStatus = exports.ReservationStatus = exports.ReservationType = exports.AppRole = void 0;
var AppRole;
(function (AppRole) {
    AppRole["CUSTOMER"] = "customer";
    AppRole["ADMIN"] = "admin";
    AppRole["CHAUFFEUR"] = "chauffeur";
})(AppRole || (exports.AppRole = AppRole = {}));
var ReservationType;
(function (ReservationType) {
    ReservationType["ONE_WAY_TRANSFER"] = "one_way_transfer";
    ReservationType["HOURLY_CHAUFFEUR"] = "hourly_chauffeur";
})(ReservationType || (exports.ReservationType = ReservationType = {}));
var ReservationStatus;
(function (ReservationStatus) {
    ReservationStatus["PENDING"] = "pending";
    ReservationStatus["CONFIRMED"] = "confirmed";
    ReservationStatus["CHAUFFEUR_ASSIGNED"] = "chauffeur_assigned";
    ReservationStatus["ON_THE_WAY"] = "on_the_way";
    ReservationStatus["ARRIVED"] = "arrived";
    ReservationStatus["IN_PROGRESS"] = "in_progress";
    ReservationStatus["COMPLETED"] = "completed";
    ReservationStatus["CANCELLED"] = "cancelled";
})(ReservationStatus || (exports.ReservationStatus = ReservationStatus = {}));
var ChauffeurTripStatus;
(function (ChauffeurTripStatus) {
    ChauffeurTripStatus["ACCEPTED"] = "accepted";
    ChauffeurTripStatus["ON_THE_WAY"] = "on_the_way";
    ChauffeurTripStatus["ARRIVED"] = "arrived";
    ChauffeurTripStatus["STARTED"] = "started";
    ChauffeurTripStatus["COMPLETED"] = "completed";
    ChauffeurTripStatus["CANCELLED"] = "cancelled";
})(ChauffeurTripStatus || (exports.ChauffeurTripStatus = ChauffeurTripStatus = {}));
var PaymentStatus;
(function (PaymentStatus) {
    PaymentStatus["PENDING"] = "pending";
    PaymentStatus["AUTHORIZED"] = "authorized";
    PaymentStatus["PAID"] = "paid";
    PaymentStatus["FAILED"] = "failed";
    PaymentStatus["REFUNDED"] = "refunded";
})(PaymentStatus || (exports.PaymentStatus = PaymentStatus = {}));
var PaymentMethod;
(function (PaymentMethod) {
    PaymentMethod["CARD"] = "card";
    PaymentMethod["APPLE_PAY"] = "apple_pay";
    PaymentMethod["GOOGLE_PAY"] = "google_pay";
    PaymentMethod["CASH"] = "cash";
    PaymentMethod["OTHER"] = "other";
})(PaymentMethod || (exports.PaymentMethod = PaymentMethod = {}));
var InvoiceStatus;
(function (InvoiceStatus) {
    InvoiceStatus["ISSUED"] = "issued";
    InvoiceStatus["PAID"] = "paid";
    InvoiceStatus["VOID"] = "void";
})(InvoiceStatus || (exports.InvoiceStatus = InvoiceStatus = {}));
var NotificationType;
(function (NotificationType) {
    NotificationType["RESERVATION_CONFIRMED"] = "reservation_confirmed";
    NotificationType["CHAUFFEUR_ASSIGNED"] = "chauffeur_assigned";
    NotificationType["CHAUFFEUR_ON_THE_WAY"] = "chauffeur_on_the_way";
    NotificationType["CHAUFFEUR_ARRIVED"] = "chauffeur_arrived";
    NotificationType["TRIP_COMPLETED"] = "trip_completed";
    NotificationType["PAYMENT_RECEIVED"] = "payment_received";
    NotificationType["GENERAL"] = "general";
})(NotificationType || (exports.NotificationType = NotificationType = {}));
var ChauffeurStatus;
(function (ChauffeurStatus) {
    ChauffeurStatus["OFFLINE"] = "offline";
    ChauffeurStatus["AVAILABLE"] = "available";
    ChauffeurStatus["BUSY"] = "busy";
})(ChauffeurStatus || (exports.ChauffeurStatus = ChauffeurStatus = {}));
exports.STATUS_TO_NOTIFICATION = {
    [ReservationStatus.CONFIRMED]: NotificationType.RESERVATION_CONFIRMED,
    [ReservationStatus.CHAUFFEUR_ASSIGNED]: NotificationType.CHAUFFEUR_ASSIGNED,
    [ReservationStatus.ON_THE_WAY]: NotificationType.CHAUFFEUR_ON_THE_WAY,
    [ReservationStatus.ARRIVED]: NotificationType.CHAUFFEUR_ARRIVED,
    [ReservationStatus.COMPLETED]: NotificationType.TRIP_COMPLETED,
};
//# sourceMappingURL=index.js.map