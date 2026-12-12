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
var __importDefault = (this && this.__importDefault) || function (mod) {
    return (mod && mod.__esModule) ? mod : { "default": mod };
};
var InvoicesService_1;
Object.defineProperty(exports, "__esModule", { value: true });
exports.InvoicesService = void 0;
const common_1 = require("@nestjs/common");
const config_1 = require("@nestjs/config");
const pdfkit_1 = __importDefault(require("pdfkit"));
const supabase_service_1 = require("../supabase/supabase.service");
let InvoicesService = InvoicesService_1 = class InvoicesService {
    constructor(supabase, config) {
        this.supabase = supabase;
        this.config = config;
        this.logger = new common_1.Logger(InvoicesService_1.name);
        this.bucket = this.config.get('storage.invoicesBucket') ?? 'invoices';
    }
    async generateForReservation(reservationId) {
        const client = this.supabase.getClient();
        const { data: reservation, error } = await client
            .from('reservations')
            .select('*, customers:customer_id(id, profiles!customers_id_fkey(full_name, email)), vehicle_categories(display_name)')
            .eq('id', reservationId)
            .single();
        if (error || !reservation) {
            this.logger.error(`generateForReservation query failed: ${error?.message}`);
            throw new common_1.NotFoundException('Reservation not found');
        }
        const { data: existing } = await client
            .from('invoices')
            .select('id')
            .eq('reservation_id', reservationId)
            .maybeSingle();
        if (existing)
            return existing;
        const subtotal = Number(reservation.subtotal);
        const totalAmount = Number(reservation.total_price);
        const taxAmount = round2(totalAmount - subtotal);
        const { data: invoice, error: insertError } = await client
            .from('invoices')
            .insert({
            reservation_id: reservationId,
            customer_id: reservation.customer_id,
            subtotal,
            tax_amount: taxAmount,
            total_amount: totalAmount,
            currency: 'USD',
        })
            .select()
            .single();
        if (insertError || !invoice) {
            throw new common_1.BadRequestException(insertError?.message ?? 'Could not create invoice record');
        }
        const customerName = reservation.customers?.profiles?.full_name ?? 'Customer';
        const customerEmail = reservation.customers?.profiles?.email ?? '';
        const categoryName = reservation.vehicle_categories?.display_name ?? '';
        const pdfBuffer = await this.renderPdf({
            invoiceNumber: invoice.invoice_number,
            issuedAt: invoice.issued_at,
            customerName,
            customerEmail,
            categoryName,
            reservationReference: reservation.reference_code,
            pickupAddress: reservation.pickup_address,
            destinationAddress: reservation.destination_address,
            distanceKm: reservation.distance_km,
            bookedHours: reservation.booked_hours,
            basePrice: Number(reservation.base_price),
            stopsPrice: Number(reservation.stops_price),
            optionsPrice: Number(reservation.options_price),
            subtotal,
            taxAmount,
            totalAmount,
        });
        const path = `${invoice.invoice_number}.pdf`;
        const { error: uploadError } = await client.storage
            .from(this.bucket)
            .upload(path, pdfBuffer, { contentType: 'application/pdf', upsert: true });
        if (uploadError) {
            this.logger.error(`Invoice PDF upload failed: ${uploadError.message}`);
        }
        else {
            await client.from('invoices').update({ pdf_url: path }).eq('id', invoice.id);
        }
        return { ...invoice, pdf_url: path };
    }
    async listForCustomer(customerId) {
        const { data, error } = await this.supabase
            .getClient()
            .from('invoices')
            .select('*')
            .eq('customer_id', customerId)
            .order('issued_at', { ascending: false });
        if (error)
            throw new common_1.BadRequestException(error.message);
        return data;
    }
    async listAll() {
        const { data, error } = await this.supabase
            .getClient()
            .from('invoices')
            .select('*, customers!invoices_customer_id_fkey(profiles!customers_id_fkey(full_name, email))')
            .order('issued_at', { ascending: false });
        if (error)
            throw new common_1.BadRequestException(error.message);
        return data;
    }
    async getDownloadUrl(invoiceId, requestingCustomerId) {
        const client = this.supabase.getClient();
        const { data: invoice, error } = await client
            .from('invoices')
            .select('id, customer_id, pdf_url')
            .eq('id', invoiceId)
            .single();
        if (error || !invoice)
            throw new common_1.NotFoundException('Invoice not found');
        if (requestingCustomerId && invoice.customer_id !== requestingCustomerId) {
            throw new common_1.BadRequestException('This invoice does not belong to you');
        }
        if (!invoice.pdf_url)
            throw new common_1.BadRequestException('Invoice PDF is not ready yet');
        const { data: signed, error: signError } = await client.storage
            .from(this.bucket)
            .createSignedUrl(invoice.pdf_url, 60 * 10);
        if (signError || !signed)
            throw new common_1.BadRequestException('Could not create download link');
        return { url: signed.signedUrl };
    }
    async renderPdf(fields) {
        return new Promise((resolve, reject) => {
            const doc = new pdfkit_1.default({ size: 'A4', margin: 50 });
            const chunks = [];
            doc.on('data', (chunk) => chunks.push(chunk));
            doc.on('end', () => resolve(Buffer.concat(chunks)));
            doc.on('error', reject);
            doc.rect(0, 0, doc.page.width, 90).fill('#0B0B0B');
            doc
                .fillColor('#D4AF37')
                .fontSize(22)
                .font('Helvetica-Bold')
                .text('BLACKLABEL', 50, 30)
                .fontSize(10)
                .fillColor('#CFCFCF')
                .font('Helvetica')
                .text('CAR SERVICES', 50, 58);
            doc.fillColor('#000000');
            doc.moveDown(4);
            doc.fontSize(16).font('Helvetica-Bold').text(`Invoice ${fields.invoiceNumber}`, { align: 'right' });
            doc
                .fontSize(10)
                .font('Helvetica')
                .text(`Issued: ${new Date(fields.issuedAt).toLocaleDateString()}`, { align: 'right' })
                .text(`Reservation: ${fields.reservationReference}`, { align: 'right' });
            doc.moveDown(1.5);
            doc.fontSize(11).font('Helvetica-Bold').text('Billed to');
            doc.font('Helvetica').text(fields.customerName).text(fields.customerEmail);
            doc.moveDown(1.5);
            doc.font('Helvetica-Bold').text('Trip details');
            doc.font('Helvetica');
            doc.text(`Vehicle category: ${fields.categoryName}`);
            doc.text(`Pickup: ${fields.pickupAddress}`);
            if (fields.destinationAddress)
                doc.text(`Destination: ${fields.destinationAddress}`);
            if (fields.distanceKm)
                doc.text(`Distance: ${fields.distanceKm} km`);
            if (fields.bookedHours)
                doc.text(`Duration: ${fields.bookedHours} hours`);
            doc.moveDown(1.5);
            doc.font('Helvetica-Bold').text('Charges');
            doc.font('Helvetica');
            this.lineItem(doc, 'Base fare', fields.basePrice);
            if (fields.stopsPrice > 0)
                this.lineItem(doc, 'Intermediate stops', fields.stopsPrice);
            if (fields.optionsPrice > 0)
                this.lineItem(doc, 'Options (Meet & Greet, etc.)', fields.optionsPrice);
            doc.moveDown(0.3);
            this.lineItem(doc, 'Subtotal', fields.subtotal);
            this.lineItem(doc, 'Service & tax', fields.taxAmount);
            doc.moveDown(0.5);
            doc.font('Helvetica-Bold').fontSize(13);
            this.lineItem(doc, 'Total', fields.totalAmount);
            doc.moveDown(3);
            doc
                .fontSize(9)
                .font('Helvetica')
                .fillColor('#777777')
                .text('Thank you for choosing BlackLabel Car Services.', { align: 'center' });
            doc.end();
        });
    }
    lineItem(doc, label, amount) {
        const y = doc.y;
        doc.text(label, 50, y);
        doc.text(`$${amount.toFixed(2)}`, 0, y, { align: 'right' });
    }
};
exports.InvoicesService = InvoicesService;
exports.InvoicesService = InvoicesService = InvoicesService_1 = __decorate([
    (0, common_1.Injectable)(),
    __metadata("design:paramtypes", [supabase_service_1.SupabaseService,
        config_1.ConfigService])
], InvoicesService);
function round2(value) {
    return Math.round((value + Number.EPSILON) * 100) / 100;
}
//# sourceMappingURL=invoices.service.js.map