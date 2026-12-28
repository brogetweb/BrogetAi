import {
  BadGatewayException,
  BadRequestException,
  ConflictException,
  Injectable,
  Logger,
  NotFoundException,
  OnModuleDestroy,
  OnModuleInit,
  ServiceUnavailableException,
  UnauthorizedException,
} from '@nestjs/common';
import { InjectModel } from '@nestjs/mongoose';
import { randomBytes } from 'crypto';
import { Model } from 'mongoose';
import { Traveller, TravellerDocument } from '../book/schemas/traveller.schema';
import { FlightRazorpayVerifyDto } from '../flights/dto/flight-checkout.dto';
import { BookRazorpayClient } from '../wallet/razorpay.client';
import { BosBusClient } from './bos-bus.client';
import { priceBus, toPaise, toRupees } from './bus-pricing';
import { buildBusTicketPdf } from './bus-ticket.pdf';
import { bosDate, indiaNow } from './bus-time';
import { BusService, BusStop } from './bus.service';
import { BusCheckoutDto } from './dto/bus.dto';
import { BusOrder, BusOrderDocument, BusOrderPassenger } from './schemas/bus-order.schema';

type Row = Record<string, any>;
export type BusTrip = {
  fromCity: string;
  toCity: string;
  date: string;
  operator: string;
  type: string;
  depart: string;
  arrive: string;
  durationMinutes: number;
  boarding?: BusStop;
  dropping?: BusStop;
  policy: string;
};

/** How long we show the seats as held. BOS only says "a short duration", so this stays on the safe side. */
const HOLD_MINUTES = 8;
const MAX_OPEN_HOLDS = 3;
const STUCK_MS = 3 * 60_000;

type TicketState = { kind: 'confirmed' | 'cancelled' | 'open' | 'unknown'; pnr: string; detail: string; pax: Row[]; policy: string };

@Injectable()
export class BusOrdersService implements OnModuleInit, OnModuleDestroy {
  private readonly logger = new Logger(BusOrdersService.name);
  private timer?: NodeJS.Timeout;

  constructor(
    @InjectModel(BusOrder.name) private readonly orders: Model<BusOrderDocument>,
    @InjectModel(Traveller.name) private readonly travellers: Model<TravellerDocument>,
    private readonly bos: BosBusClient,
    private readonly buses: BusService,
    private readonly razorpay: BookRazorpayClient,
  ) {}

  /** In production, finish orders whose traveller closed the page after paying, and retry refunds. */
  onModuleInit() {
    if (this.bos.environment() !== 'production') return;
    this.timer = setInterval(() => void this.sweep().catch((e) => this.logger.warn(`Bus order check failed: ${String(e)}`)), 60_000);
    this.timer.unref();
  }

  onModuleDestroy() {
    if (this.timer) clearInterval(this.timer);
  }

  async checkout(travellerId: string, input: BusCheckoutDto) {
    const environment = this.bos.environment();
    // Real tickets need real money, and test tickets must never take any.
    if (environment === 'production' && (!this.razorpay.configured() || this.razorpay.isTestMode())) {
      throw new ServiceUnavailableException('Bus booking is not open yet. Please try again later.');
    }
    const traveller = await this.travellers.findById(travellerId);
    if (!traveller || traveller.status !== 'active') throw new UnauthorizedException('Sign in again.');
    const held = await this.orders.countDocuments({ travellerId: traveller._id, status: 'pending', holdUntil: { $gt: new Date() } });
    if (held >= MAX_OPEN_HOLDS) throw new ConflictException('You already have seats on hold. Pay for them in My trips, or try again in a few minutes.');
    if (new Set(input.passengers.map((p) => p.seat)).size !== input.passengers.length) throw new BadRequestException('Each passenger needs a different seat.');

    const { search, keys } = this.buses.pick(input.searchId, input.busId);
    const { view, seatMapKey } = await this.buses.seatMap(input.searchId, input.busId, input.boardingId, input.droppingId);
    const bus = view.bus;
    const boarding = bus.boarding.find((s) => s.id === input.boardingId);
    const dropping = bus.dropping.find((s) => s.id === input.droppingId);
    if (bus.boarding.length && !boarding) throw new BadRequestException('Choose a boarding point.');
    if (bus.dropRequired && bus.dropping.length && !dropping) throw new BadRequestException('Choose a dropping point.');

    const passengers: BusOrderPassenger[] = input.passengers.map((p) => {
      const seat = view.seats.find((s) => s.number === p.seat);
      if (!seat?.available) throw new ConflictException(`Seat ${p.seat} is no longer available. Please pick another seat.`);
      if (seat.ladies && p.gender !== 'female') throw new BadRequestException(`Seat ${p.seat} is reserved for women.`);
      if (view.need.dob && !p.dob) throw new BadRequestException('This operator needs the date of birth of each passenger.');
      if (view.need.idProof && (!p.idType || !p.idNumber)) throw new BadRequestException('This operator needs an ID number for each passenger.');
      return {
        seat: p.seat,
        name: p.name.trim(),
        title: p.gender === 'female' ? 'Ms' : 'Mr',
        gender: p.gender,
        age: p.age,
        farePaise: toPaise(seat.price),
        ...(p.idNumber ? { idLast4: p.idNumber.slice(-4) } : {}),
      };
    });
    const price = priceBus(passengers.reduce((sum, p) => sum + p.farePaise, 0));
    if (price.netFarePaise !== toPaise(input.expectedFare)) throw new ConflictException('The fare for these seats has changed. Please check the seats again.');

    const hold = await this.bos.call('BusTempBooking', {
      boarding_Id: boarding?.id ?? '',
      dropping_Id: dropping?.id ?? '',
      corporatePaymentMode: 0,
      corporateStatus: '0',
      costCenterId: 0,
      projectId: 0,
      customer_Mobile: input.mobile,
      passenger_Mobile: `91${input.mobile}`,
      passenger_Email: traveller.email,
      deal_Key: '',
      gst: false,
      gstin: '',
      gstinHolderAddress: '',
      gstinHolderName: '',
      paX_Details: input.passengers.map((p, i) => ({
        age: p.age,
        dob: p.dob ? bosDate(p.dob) : '',
        fare: [],
        gender: p.gender === 'female' ? 1 : 0,
        id_Number: p.idType && p.idNumber ? p.idNumber : '',
        id_Type: p.idType && p.idNumber ? p.idType : 0,
        ladies_Seat: view.seats.find((s) => s.number === p.seat)?.ladies ?? false,
        paX_Id: String(i + 1),
        paX_Name: p.name.trim(),
        penalty_Charge: '0',
        primary: i === 0,
        seat_Number: p.seat,
        status: '',
        ticket_Number: '',
        title: passengers[i].title,
      })),
      remarks: 'Book by Broget AI',
      ...keys,
      seatMap_Key: seatMapKey,
      sendEmail: false,
      sendSMS: false,
    });
    if (!hold.ok) {
      if (hold.kind === 'rejected') throw new ConflictException('The operator could not hold these seats. Please pick other seats or another bus.');
      throw new BadGatewayException(hold.message);
    }
    const bookingRef = String(hold.data.booking_RefNo ?? '').trim();
    if (!bookingRef) throw new BadGatewayException('The operator did not confirm the hold. Please try again.');
    const updated = rows(hold.data.updatedFares).map((f) => toPaise(f.total_Amount ?? f.fareMaster?.total_Amount)).filter((p) => p > 0);
    if (updated.length === passengers.length && updated.reduce((a, b) => a + b, 0) !== price.netFarePaise) {
      throw new ConflictException('The operator changed the fare for these seats. Please check the seats again.');
    }

    const trip: BusTrip = {
      fromCity: search.from.name,
      toCity: search.to.name,
      date: search.date,
      operator: bus.operator,
      type: bus.type,
      depart: bus.depart,
      arrive: bus.arrive,
      durationMinutes: bus.durationMinutes,
      boarding,
      dropping,
      policy: bus.policy,
    };
    const order = await this.orders.create({
      requestId: `BUS${randomBytes(6).toString('hex')}`,
      travellerId: traveller._id,
      travellerName: traveller.fullName,
      travellerEmail: traveller.email,
      travellerPhone: input.mobile,
      environment,
      ...price,
      paymentMode: environment === 'production' ? 'razorpay' : 'test',
      holdUntil: new Date(Date.now() + HOLD_MINUTES * 60_000),
      bookingRef,
      trip,
      passengers,
      note: 'Seats held, waiting for payment',
    });
    if (environment === 'production') {
      try {
        const rzp = await this.razorpay.createOrder({
          amountPaise: price.totalPaise,
          receipt: order.requestId,
          notes: { requestId: order.requestId, product: 'bus', route: `${trip.fromCity} to ${trip.toCity}` },
        });
        order.gatewayOrderId = rzp.id;
        await order.save();
      } catch (error) {
        await this.orders.updateOne({ _id: order._id }, { status: 'failed', note: 'Razorpay order could not be created' });
        throw error;
      }
    }
    return this.present(order);
  }

  async list(travellerId: string) {
    const found = await this.orders.find({ travellerId }).sort({ createdAt: -1 }).limit(50);
    return found.filter((o) => !this.lapsed(o)).map((o) => this.present(o));
  }

  async status(travellerId: string, requestId: string) {
    return this.present(await this.advance(await this.own(travellerId, requestId)));
  }

  /** Test bookings only: continues without any payment. */
  async confirmTest(travellerId: string, requestId: string) {
    const order = await this.own(travellerId, requestId);
    if (order.environment === 'production' || order.environment !== this.bos.environment()) throw new BadRequestException('This booking has to be paid online.');
    if (this.lapsed(order)) throw new ConflictException('The seats are no longer on hold. Please search again.');
    const claimed = await this.move(order, ['pending'], { status: 'paid', note: 'Test booking, no payment taken' });
    return this.present(claimed ? await this.issue(claimed) : await this.fresh(order));
  }

  /** Razorpay Checkout success handler. A wrong order id or signature never marks the order paid. */
  async verifyRazorpay(requestId: string, input: FlightRazorpayVerifyDto) {
    const order = await this.orders.findOne({ requestId: String(requestId) });
    if (!order?.gatewayOrderId) throw new NotFoundException('Booking not found.');
    if (input.razorpay_order_id !== order.gatewayOrderId || !this.razorpay.verifyCheckout(input.razorpay_order_id, input.razorpay_payment_id, input.razorpay_signature)) {
      throw new BadRequestException('Payment signature did not match.');
    }
    return this.present(await this.advance(order));
  }

  async cancelQuote(travellerId: string, requestId: string) {
    const order = this.assertCancellable(await this.own(travellerId, requestId));
    return (await this.readCancelCharges(order)).quote;
  }

  async cancel(travellerId: string, requestId: string, expectedRefund: number) {
    const order = this.assertCancellable(await this.own(travellerId, requestId));
    const claimed = await this.move(order, ['ticketed'], { status: 'cancelling', stageAt: new Date() });
    if (!claimed) throw new ConflictException('This booking is already being cancelled.');

    let charges: Awaited<ReturnType<BusOrdersService['readCancelCharges']>>;
    try {
      charges = await this.readCancelCharges(claimed);
      if (toPaise(charges.quote.refund) < toPaise(expectedRefund)) throw new ConflictException('The cancellation charge has changed. Please check the new refund amount.');
    } catch (error) {
      await this.move(claimed, ['cancelling'], { status: 'ticketed' });
      throw error;
    }

    const result = await this.bos.call('BusCancellation', { booking_RefNo: claimed.bookingRef, busTicketstoCancel: charges.tickets, cancellationCharge_Key: charges.key });
    if (!result.ok) {
      // Ask the operator what really happened before telling the traveller anything.
      const state = await this.readTicket(claimed);
      if (state.kind === 'confirmed') {
        await this.move(claimed, ['cancelling'], { status: 'ticketed', note: `Cancellation refused: ${result.message}` });
        throw new ConflictException('The operator did not accept the cancellation. Your ticket is still valid.');
      }
      if (state.kind !== 'cancelled') {
        const review = await this.move(claimed, ['cancelling'], { status: 'review', stage: 'none', note: `Cancellation not confirmed: ${result.message}. Check with BOS, then refund by hand.` });
        return this.present(review ?? (await this.fresh(claimed)));
      }
    }
    const refundPaise = toPaise(charges.quote.refund);
    const cancelled = await this.move(claimed, ['cancelling'], {
      status: 'cancelled',
      refundPaise,
      refundStatus: refundPaise > 0 && claimed.paymentId ? 'pending' : 'none',
      note: `Cancelled by traveller. Operator charge ${charges.quote.charge}`,
    });
    return this.present(cancelled ? await this.refund(cancelled) : await this.fresh(claimed));
  }

  async ticketPdf(travellerId: string, requestId: string) {
    const order = await this.own(travellerId, requestId);
    if (order.status !== 'ticketed') throw new BadRequestException('The ticket is ready once the booking is confirmed.');
    return { filename: `Bus-ticket-${order.pnr || order.requestId}.pdf`.replace(/[^\w.-]/g, ''), body: await buildBusTicketPdf(this.present(order)) };
  }

  async listForAdmin() {
    const found = await this.orders.find().sort({ createdAt: -1 }).limit(200);
    return found.map((o) => ({ ...this.present(o), environment: o.environment, bookingRef: o.bookingRef, paymentId: o.paymentId, refundId: o.refundId, stage: o.stage, note: o.note }));
  }

  /** For orders stuck in review, after our team confirmed with BOS that there is no valid ticket. */
  async refundByAdmin(requestId: string) {
    const order = await this.orders.findOne({ requestId: String(requestId), status: 'review', environment: this.bos.environment() });
    if (!order) throw new NotFoundException('Only bookings in review can be refunded here.');
    return this.present(await this.fail(order, 'Closed by our team with a full refund'));
  }

  // ---- order steps ----

  private async own(travellerId: string, requestId: string) {
    const order = await this.orders.findOne({ requestId: String(requestId), travellerId });
    if (!order) throw new NotFoundException('Booking not found.');
    return order;
  }

  private async fresh(order: BusOrderDocument) {
    return (await this.orders.findById(order._id)) ?? order;
  }

  /** Changes the order only while it is still in one of the given states. Null means another request was first. */
  private move(order: BusOrderDocument, from: BusOrder['status'][], change: Partial<BusOrder>) {
    return this.orders.findOneAndUpdate({ _id: order._id, status: { $in: from } }, { $set: change }, { new: true });
  }

  /** Moves an order forward as far as it can go now. Safe to call again and again. */
  private async advance(order: BusOrderDocument): Promise<BusOrderDocument> {
    if (order.environment !== this.bos.environment()) return order;
    if (order.status === 'pending') return this.settle(order);
    if (order.status === 'paid') return this.issue(order);
    if (order.refundStatus === 'pending') return this.refund(order);
    const idle = Date.now() - (order.stageAt?.getTime() ?? 0);
    if (order.status === 'ticketing' && idle > STUCK_MS) {
      if (order.stage === 'ticket') return this.recheck(order);
      // Stopped while money was being added. It may or may not have been debited, so a person has to look.
      return this.review(order, 'Stopped while adding money. Check the BOS wallet.');
    }
    if (order.status === 'review' && order.stage === 'ticket' && idle > 30_000) return this.recheck(order);
    if (order.status === 'cancelling' && idle > STUCK_MS) {
      const state = await this.readTicket(order);
      const change: Partial<BusOrder> = state.kind === 'confirmed' ? { status: 'ticketed', note: 'Cancellation did not finish, ticket is valid' } : { status: 'review', stage: 'none', note: `Cancellation stopped half way (${state.detail}). Check with BOS, then refund by hand.` };
      return (await this.move(order, ['cancelling'], change)) ?? this.fresh(order);
    }
    return order;
  }

  /** Asks Razorpay for a captured payment and, when the amount matches, starts the ticket. */
  private async settle(order: BusOrderDocument) {
    if (!order.gatewayOrderId || !this.razorpay.configured()) return order;
    const payments = await this.razorpay.orderPayments(order.gatewayOrderId).catch(() => null);
    if (!payments) return order;
    let paid = payments.find((p) => p.status === 'captured');
    const authorized = payments.find((p) => p.status === 'authorized');
    if (!paid && authorized) paid = await this.razorpay.capture(authorized.id, order.totalPaise).catch(() => undefined);
    if (paid?.status !== 'captured') return order;
    const matches = paid.amount === order.totalPaise && paid.currency === 'INR';
    const claimed = await this.move(
      order,
      ['pending'],
      matches ? { status: 'paid', paymentId: paid.id, note: `Paid with ${paid.method ?? 'online payment'}` } : { status: 'review', paymentId: paid.id, note: `Payment ${paid.id} has a different amount` },
    );
    if (!claimed) return this.fresh(order);
    return matches ? this.issue(claimed) : claimed;
  }

  /** BusAddMoney (debits our BOS wallet), then BusTicketing. The status change makes sure only one request does this. */
  private async issue(order: BusOrderDocument): Promise<BusOrderDocument> {
    const claimed = await this.move(order, ['paid'], { status: 'ticketing', stage: 'add_money', stageAt: new Date() });
    if (!claimed) return this.fresh(order);

    const money = await this.bos.call('BusAddMoney', { clientRefNo: claimed.requestId, refNo: claimed.bookingRef, transactionType: 0, productId: '0' });
    if (!money.ok) {
      if (money.kind === 'rejected') return this.fail(claimed, `BOS did not accept the payment: ${money.message}`);
      return this.review(claimed, `No clear answer while adding money: ${money.message} Check the BOS wallet.`);
    }
    const paymentId = String(money.data.paymentID ?? money.data.paymentId ?? '').trim();
    if (!paymentId) return this.review(claimed, 'BOS took the money but sent no paymentID, so the ticket was not requested. Check the BOS wallet.');
    const ready = (await this.move(claimed, ['ticketing'], { stage: 'ticket', stageAt: new Date(), bosPaymentId: paymentId })) ?? claimed;

    const ticket = await this.bos.call('BusTicketing', { booking_RefNo: ready.bookingRef, PaymentID: paymentId }, 90_000);
    const pnr = ticket.ok ? String(ticket.data.transport_PNR || ticket.data.supplier_Refno || '').trim() : '';
    if (pnr) return this.confirm(ready, pnr);
    return this.recheck(ready, !ticket.ok && ticket.kind === 'rejected' ? ticket.message : '');
  }

  /** Reads the real ticket state. `refusal` is set when BOS clearly refused the ticket, so a full refund is safe. */
  private async recheck(order: BusOrderDocument, refusal = '') {
    const state = await this.readTicket(order);
    if (state.kind === 'confirmed') return this.confirm(order, state.pnr || order.bookingRef);
    if (state.kind === 'cancelled' || (refusal && state.kind === 'open')) {
      return this.fail(order, `Ticket not issued: ${refusal || state.detail}. Ask BOS to reverse the wallet debit.`);
    }
    return this.review(order, `Ticket not confirmed yet: ${refusal || state.detail}`);
  }

  private async readTicket(order: BusOrderDocument): Promise<TicketState> {
    const r = await this.bos.call('BusRequery', { booking_RefNo: order.bookingRef });
    if (!r.ok) return { kind: 'unknown', pnr: '', detail: r.message, pax: [], policy: '' };
    const pax = rows(r.data.paX_Details);
    const detail = String(r.data.ticket_Status_Desc ?? '').trim();
    const states = pax.length ? pax.map((p) => String(p.status ?? '').trim()) : [detail];
    const all = (pattern: RegExp) => states.every((s) => pattern.test(s));
    const kind = all(/^(confirmed|booked|ticketed)$/i) ? 'confirmed' : all(/cancel/i) ? 'cancelled' : all(/pending|fail|hold|blocked/i) ? 'open' : 'unknown';
    return { kind, pnr: String(r.data.transport_PNR ?? '').trim(), detail: detail || states.join(', '), pax, policy: String(r.data.cancellationPolicy ?? '').trim() };
  }

  private async confirm(order: BusOrderDocument, pnr: string) {
    const done = await this.move(order, ['ticketing', 'review'], { status: 'ticketed', pnr, note: 'Ticket confirmed' });
    if (done) this.logger.log(`Bus order ${order.requestId} ticketed`);
    return done ?? this.fresh(order);
  }

  private async review(order: BusOrderDocument, note: string) {
    this.logger.error(`Bus order ${order.requestId} needs a check: ${note}`);
    return (await this.move(order, ['ticketing', 'review'], { status: 'review', stageAt: new Date(), note })) ?? this.fresh(order);
  }

  /** No ticket: give back everything the traveller paid. */
  private async fail(order: BusOrderDocument, note: string) {
    this.logger.warn(`Bus order ${order.requestId} failed: ${note}`);
    const failed = await this.move(order, ['ticketing', 'review'], { status: 'failed', note, ...(order.paymentId ? { refundStatus: 'pending' as const, refundPaise: order.totalPaise } : {}) });
    return failed ? this.refund(failed) : this.fresh(order);
  }

  /** Sends the refund through Razorpay. It looks for an earlier refund first, so a retry never pays twice. */
  private async refund(order: BusOrderDocument): Promise<BusOrderDocument> {
    if (order.refundStatus !== 'pending' || !order.paymentId) return order;
    const claimed = await this.orders.findOneAndUpdate(
      { _id: order._id, refundStatus: 'pending', $or: [{ refundTriedAt: null }, { refundTriedAt: { $lt: new Date(Date.now() - 2 * 60_000) } }] },
      { refundTriedAt: new Date() },
      { new: true },
    );
    if (!claimed) return this.fresh(order);
    try {
      const earlier = (await this.razorpay.paymentRefunds(claimed.paymentId)).find((r) => r.status !== 'failed');
      const refund = earlier ?? (await this.razorpay.refund(claimed.paymentId, claimed.refundPaise, { requestId: claimed.requestId }));
      return (await this.orders.findOneAndUpdate({ _id: claimed._id, refundStatus: 'pending' }, { refundStatus: 'done', refundId: refund.id }, { new: true })) ?? claimed;
    } catch (error) {
      this.logger.error(`Refund for bus order ${claimed.requestId} will be tried again: ${error instanceof Error ? error.message : 'unknown error'}`);
      return claimed;
    }
  }

  private async sweep() {
    const day = new Date(Date.now() - 24 * 3_600_000);
    const open = await this.orders
      .find({
        environment: 'production',
        $or: [
          { status: 'pending', gatewayOrderId: { $ne: '' }, createdAt: { $gt: day } },
          { status: { $in: ['paid', 'ticketing', 'cancelling'] } },
          { status: 'review', stage: 'ticket', createdAt: { $gt: day } },
          { refundStatus: 'pending' },
        ],
      })
      .limit(50);
    for (const order of open) await this.advance(order).catch((e) => this.logger.warn(`Bus order ${order.requestId}: ${String(e)}`));
  }

  // ---- cancelling ----

  private assertCancellable(order: BusOrderDocument) {
    if (order.status !== 'ticketed') throw new BadRequestException('Only confirmed bookings can be cancelled.');
    if (order.environment !== this.bos.environment()) throw new BadRequestException('This was a test booking, there is nothing to cancel.');
    if (String((order.trip as BusTrip).date) < indiaNow().date) throw new BadRequestException('This trip is already over.');
    return order;
  }

  private async readCancelCharges(order: BusOrderDocument) {
    const state = await this.readTicket(order);
    if (state.kind !== 'confirmed' || !state.pax.length) throw new BadGatewayException('The operator could not be reached for this ticket. Please try again in a few minutes.');
    const tickets = state.pax.map((p) => ({ seat_Number: String(p.seat_Number ?? ''), ticket_Number: String(p.ticket_Number ?? ''), transport_PNR: state.pnr || order.pnr }));
    const result = await this.bos.call('BusCancellationCharges', { booking_RefNo: order.bookingRef, cancelTicket_Details: tickets });
    if (!result.ok) throw new ConflictException('The operator does not allow cancelling this ticket now.');
    if (String(result.data.cancellable).toLowerCase() !== 'true') throw new ConflictException('This ticket can not be cancelled.');
    // The docs do not say if cancellation_Penalty is rupees or percent. Read as rupees; confirm in UAT before going live.
    const penalties = rows(result.data.cancellationPenaltyValues).map((p) => ({ seat: String(p.seat_Number ?? ''), paise: toPaise(p.cancellation_Penalty) }));
    const refundFare = order.passengers.reduce((sum, p) => {
      const penalty = penalties.find((x) => x.seat === p.seat);
      if (!penalty) throw new BadGatewayException('The operator did not send the charge for every seat. Please try again.');
      return sum + Math.max(0, p.farePaise - penalty.paise);
    }, 0);
    const refundPaise = Math.max(0, refundFare - toPaise(result.data.serviceCharge));
    return {
      tickets,
      key: String(result.data.cancellationCharge_Key ?? ''),
      quote: {
        paid: toRupees(order.totalPaise),
        charge: toRupees(order.netFarePaise - refundPaise),
        fee: toRupees(order.markupPaise + order.gstPaise),
        refund: toRupees(refundPaise),
        policy: state.policy || String((order.trip as BusTrip).policy ?? ''),
      },
    };
  }

  // ---- output ----

  private lapsed(order: BusOrderDocument) {
    return order.status === 'pending' && (order.holdUntil?.getTime() ?? 0) < Date.now();
  }

  private present(order: BusOrderDocument) {
    const created = (order as BusOrderDocument & { createdAt?: Date }).createdAt ?? new Date();
    const lapsed = this.lapsed(order);
    const payable = order.status === 'pending' && !lapsed && order.environment === this.bos.environment();
    return {
      kind: 'bus' as const,
      requestId: order.requestId,
      status: lapsed ? ('expired' as const) : order.status,
      testBooking: order.environment !== 'production',
      holdUntil: payable ? (order.holdUntil?.toISOString() ?? null) : null,
      netFare: toRupees(order.netFarePaise),
      markup: toRupees(order.markupPaise),
      gst: toRupees(order.gstPaise),
      total: toRupees(order.totalPaise),
      pnr: order.pnr,
      razorpay:
        payable && order.gatewayOrderId && this.razorpay.configured()
          ? { keyId: this.razorpay.keyId(), orderId: order.gatewayOrderId, amount: order.totalPaise, currency: 'INR', testMode: this.razorpay.isTestMode() }
          : null,
      refund: order.refundStatus === 'none' ? null : { amount: toRupees(order.refundPaise), done: order.refundStatus === 'done' },
      travellerName: order.travellerName,
      travellerEmail: order.travellerEmail,
      travellerPhone: order.travellerPhone,
      trip: order.trip as BusTrip,
      passengers: order.passengers.map((p) => ({ seat: p.seat, name: p.name, title: p.title, gender: p.gender, age: p.age, fare: toRupees(p.farePaise) })),
      createdAt: created.toISOString(),
    };
  }
}

export type PublicBusOrder = ReturnType<BusOrdersService['present']>;

function rows(value: unknown): Row[] {
  return Array.isArray(value) ? value.filter((v) => v && typeof v === 'object') : [];
}
