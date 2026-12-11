import PDFDocument from 'pdfkit';
import { C, L, PAGE_H, PAGE_W, W, barcode, field, fitText, footer, formatDate, inr, label, newPage, panel, pill, sectionTitle, shortDate } from '../flights/flight-ticket.pdf';
import type { PublicBusOrder } from './bus-orders.service';

const BUS = 'M8 6v6M16 6v6M4 12h16M6 18h.01M18 18h.01M4 17V6a3 3 0 0 1 3-3h10a3 3 0 0 1 3 3v11a1 1 0 0 1-1 1H5a1 1 0 0 1-1-1zM6 18v3M18 18v3';

/** Bus e-ticket in the same look as the flight ticket. Test bookings are clearly marked as not valid. */
export function buildBusTicketPdf(o: PublicBusOrder): Promise<Buffer> {
  return new Promise((resolve, reject) => {
    const t = o.trip;
    const doc = new PDFDocument({ size: 'A4', margin: 0, info: { Title: `Bus ticket ${o.pnr} | ${t.fromCity} to ${t.toCity}`, Author: 'Book by Broget AI', Subject: 'Bus e-ticket' } });
    const chunks: Buffer[] = [];
    doc.on('data', (c: Buffer) => chunks.push(c));
    doc.on('end', () => resolve(Buffer.concat(chunks)));
    doc.on('error', reject);

    header(doc, o);
    const seats = o.passengers.map((p) => p.seat).join(', ');
    let y = 108;
    doc.fillColor(C.ink).font('Helvetica-Bold').fontSize(19).text(o.testBooking ? 'Test booking' : 'Your bus is confirmed', L, y, { lineBreak: false });
    if (o.testBooking) pill(doc, PAGE_W - L, y + 3, 'TEST ONLY, NOT VALID FOR TRAVEL', '#B42318', '#FEF3F2', 'right');
    else pill(doc, PAGE_W - L, y + 3, 'CONFIRMED', C.green, C.greenBg, 'right');
    doc.fillColor(C.muted).font('Helvetica').fontSize(10).text(`${t.fromCity} to ${t.toCity}  ·  ${formatDate(t.date)}  ·  ${o.passengers.length} passenger${o.passengers.length > 1 ? 's' : ''}`, L, y + 26, { lineBreak: false });

    y = 156;
    doc.rect(0, y, PAGE_W, 202).fill(C.soft);
    ticket(doc, o, y + 15, seats);

    y = 372;
    const half = (W - 16) / 2;
    stop(doc, L, y, half, 'Boarding point', t.boarding, t.depart);
    stop(doc, L + half + 16, y, half, 'Dropping point', t.dropping, t.arrive);

    y += 90;
    sectionTitle(doc, 'Passengers', y);
    y += 22;
    const cols = [L, L + 260, L + 350, L + 430];
    doc.roundedRect(L, y, W, 24, 6).fill(C.soft);
    doc.fillColor(C.subtle).font('Helvetica-Bold').fontSize(8);
    ['PASSENGER NAME', 'AGE', 'SEAT', 'FARE'].forEach((h, i) => doc.text(h, cols[i] + 12, y + 8.5, { characterSpacing: 0.8, lineBreak: false }));
    y += 24;
    for (const p of o.passengers) {
      if (y > PAGE_H - 90) y = newPage(doc);
      fitText(doc, `${p.title} ${p.name}`, cols[0] + 12, y + 8, 230, 10, 'left');
      doc.fillColor(C.muted).font('Helvetica').fontSize(10).text(String(p.age), cols[1] + 12, y + 8, { lineBreak: false });
      doc.fillColor(C.ink).font('Helvetica-Bold').text(p.seat, cols[2] + 12, y + 8, { lineBreak: false });
      doc.text(inr(p.fare), cols[3] + 12, y + 8, { lineBreak: false });
      y += 24;
      doc.moveTo(L, y).lineTo(L + W, y).lineWidth(0.6).strokeColor(C.line).stroke();
    }

    y += 16;
    if (y + 120 > PAGE_H - 60) y = newPage(doc);
    panel(doc, L, y, half, 114, 'Fare summary');
    pairs(doc, L + 16, y + 36, half - 32, [['Bus fare', inr(o.netFare)], ['Convenience fee', inr(o.markup)], ['GST', inr(o.gst)]]);
    doc.fillColor(C.ink).font('Helvetica-Bold').fontSize(11).text(o.testBooking ? 'Total (not charged)' : 'Total paid', L + 16, y + 90, { lineBreak: false });
    doc.fontSize(14).text(inr(o.total), L + 16, y + 88, { width: half - 32, align: 'right', lineBreak: false });
    panel(doc, L + half + 16, y, half, 114, 'Booking details');
    pairs(doc, L + half + 32, y + 36, half - 32, [['Booking ID', o.requestId], ['PNR', o.pnr], ['Email', o.travellerEmail || 'Not given'], ['Mobile', o.travellerPhone ? `+91 ${o.travellerPhone}` : 'Not given']]);

    y += 124;
    if (y > PAGE_H - 46 - 96) y = newPage(doc);
    sectionTitle(doc, 'Before you board', y);
    y += 22;
    const policy = t.policy.split(';').map((s) => s.trim()).filter(Boolean);
    const notes = [
      'Reach the boarding point at least 15 minutes before the boarding time.',
      'Carry a government photo ID and show this ticket on your phone or on paper.',
      'Bus timings, seats and the vehicle are managed by the operator and can change.',
      ...(policy.length ? [`Cancellation charges: ${policy.join('; ')}.`] : []),
    ];
    for (const n of notes) {
      doc.circle(L + 4, y + 5, 2).fill(C.brand);
      doc.fillColor(C.muted).font('Helvetica').fontSize(9).text(n, L + 14, y, { width: W - 14, lineGap: 1.5 });
      y = doc.y + 4;
    }
    footer(doc);
    doc.end();
  });
}

type Doc = PDFKit.PDFDocument;

function gradient(doc: Doc, x: number, y: number, w: number, h: number) {
  const g = doc.linearGradient(x, y, x + w, y + h);
  g.stop(0, C.ink).stop(0.6, C.navy).stop(1, C.brand);
  return g;
}

function busIcon(doc: Doc, x: number, y: number, size: number, color: string) {
  doc.save().translate(x, y).scale(size / 24);
  doc.path(BUS).lineWidth(2).lineJoin('round').lineCap('round').strokeColor(color).stroke();
  doc.restore();
}

function header(doc: Doc, o: PublicBusOrder) {
  doc.rect(0, 0, PAGE_W, 86).fill(gradient(doc, 0, 0, PAGE_W, 86));
  doc.roundedRect(L, 25, 36, 36, 9).fill(C.brand);
  busIcon(doc, L + 8, 32, 20, C.white);
  doc.fillColor(C.white).font('Helvetica-Bold').fontSize(16).text('Book by Broget ', L + 48, 28, { continued: true, lineBreak: false }).fillColor('#9DB8FF').text('AI');
  doc.fillColor('#C9D6F5').font('Helvetica').fontSize(9).text('Bus e-ticket', L + 48, 48);
  doc.fontSize(8).text('BOOKING ID', L, 28, { width: W, align: 'right', characterSpacing: 1 });
  doc.fillColor(C.white).font('Helvetica-Bold').fontSize(12).text(o.requestId, L, 40, { width: W, align: 'right' });
  doc.fillColor('#C9D6F5').font('Helvetica').fontSize(8).text(`Issued ${formatDate(new Date().toISOString().slice(0, 10))}`, L, 57, { width: W, align: 'right' });
}

function ticket(doc: Doc, o: PublicBusOrder, y: number, seats: string) {
  const t = o.trip;
  const h = 172;
  const band = 42;
  const cut = L + W - 158;
  doc.save();
  doc.roundedRect(L, y, W, h, 14).clip();
  doc.rect(L, y, W, h).fill(C.white);
  doc.rect(L, y, W, band).fill(gradient(doc, L, y, W, band));
  doc.restore();
  doc.roundedRect(L, y, W, h, 14).lineWidth(0.8).strokeColor(C.line).stroke();

  busIcon(doc, L + 20, y + 11, 20, C.white);
  doc.fillColor(C.white).font('Helvetica-Bold').fontSize(11).text(t.operator, L + 50, y + 9, { width: cut - L - 60, height: 13, ellipsis: true });
  doc.fillColor('#C9D6F5').font('Helvetica').fontSize(8).text(t.type, L + 50, y + 24, { width: cut - L - 60, height: 10, ellipsis: true });
  doc.font('Helvetica-Bold').fontSize(7).text('PASSENGER COPY', cut + 18, y + 17, { characterSpacing: 1.2, lineBreak: false });

  const mainL = L + 22;
  const mainR = cut - 22;
  const half = (mainR - mainL) / 2 - 26;
  const ry = y + band + 16;
  label(doc, 'FROM', mainL, ry);
  label(doc, 'TO', mainR - half, ry, half, 'right');
  fitText(doc, t.fromCity, mainL, ry + 12, half, 20, 'left');
  fitText(doc, t.toCity, mainR - half, ry + 12, half, 20, 'right');
  doc.fillColor(C.brand).font('Helvetica-Bold').fontSize(13).text(t.depart, mainL, ry + 38, { lineBreak: false });
  doc.text(t.arrive, mainR - half, ry + 38, { width: half, align: 'right', lineBreak: false });
  busIcon(doc, (mainL + mainR) / 2 - 9, ry + 14, 18, C.brand);
  if (t.durationMinutes) doc.fillColor(C.muted).font('Helvetica').fontSize(8).text(`${Math.floor(t.durationMinutes / 60)}h ${t.durationMinutes % 60}m`, mainL, ry + 40, { width: mainR - mainL, align: 'center', lineBreak: false });

  const fy = ry + 66;
  doc.moveTo(mainL, fy).lineTo(mainR, fy).lineWidth(0.6).strokeColor(C.line).stroke();
  const lead = o.passengers[0];
  const cw = (mainR - mainL) / 4;
  field(doc, 'PASSENGER', `${lead?.title ?? ''} ${lead?.name ?? ''}${o.passengers.length > 1 ? ` +${o.passengers.length - 1}` : ''}`.trim(), mainL, fy + 14, cw * 1.8);
  field(doc, 'DATE', shortDate(t.date), mainL + cw * 2, fy + 14, cw - 6);
  field(doc, o.passengers.length > 1 ? 'SEATS' : 'SEAT', seats, mainL + cw * 3, fy + 14, cw);

  doc.moveTo(cut, y + 14).lineTo(cut, y + h - 14).dash(4, { space: 4 }).lineWidth(1).strokeColor('#CBD5E6').stroke().undash();
  doc.circle(cut, y, 10).fill(C.soft);
  doc.circle(cut, y + h, 10).fill(C.soft);
  const sL = cut + 18;
  label(doc, 'PNR', sL, y + band + 14);
  fitText(doc, o.pnr, sL, y + band + 26, 122, 16, 'left');
  label(doc, o.passengers.length > 1 ? 'SEATS' : 'SEAT', sL, y + band + 52);
  fitText(doc, seats, sL, y + band + 63, 122, 12, 'left');
  barcode(doc, o.pnr || o.requestId, sL, y + band + 82, 122, 26);
  doc.fillColor(C.subtle).font('Courier').fontSize(7).text(o.requestId, sL, y + band + 113, { width: 122, align: 'center', lineBreak: false });
}

function stop(doc: Doc, x: number, y: number, w: number, title: string, s: PublicBusOrder['trip']['boarding'], fallbackTime: string) {
  panel(doc, x, y, w, 76, title);
  doc.fillColor(C.brand).font('Helvetica-Bold').fontSize(11).text(s?.time || fallbackTime, x + 16, y + 14, { width: w - 32, align: 'right', lineBreak: false });
  if (!s) {
    doc.fillColor(C.muted).font('Helvetica').fontSize(9.5).text('Ask the operator for the exact place.', x + 16, y + 36, { width: w - 32 });
    return;
  }
  fitText(doc, s.name, x + 16, y + 35, w - 32, 10.5, 'left');
  const rest = [s.address === s.name ? '' : s.address, s.landmark, s.contact ? `Phone: ${s.contact}` : ''].filter(Boolean).join(', ');
  doc.fillColor(C.muted).font('Helvetica').fontSize(9).text(rest, x + 16, y + 52, { width: w - 32, height: 23, ellipsis: true, lineGap: 1.5 });
}

function pairs(doc: Doc, x: number, y: number, w: number, list: [string, string][]) {
  list.forEach(([k, v], i) => {
    doc.fillColor(C.muted).font('Helvetica').fontSize(10).text(k, x, y + i * 16, { lineBreak: false });
    fitText(doc, v, x + 90, y + i * 16, w - 90, 10, 'right');
  });
}
