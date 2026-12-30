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
import { indiaNow } from '../bus/bus-time';
import { FlightRazorpayVerifyDto } from '../flights/dto/flight-checkout.dto';
import { BookRazorpayClient } from '../wallet/razorpay.client';
import { BosHotelClient, field } from './bos-hotel.client';
import { HotelCheckoutDto } from './dto/hotel.dto';
import { priceHotel, toPaise, toRupees } from './hotel-pricing';
import { HotelService } from './hotel.service';
import { HotelOrder, HotelOrderDocument, HotelOrderGuest } from './schemas/hotel-order.schema';

export type HotelStay = {
  hotelName: string;
  address: string;
  city: string;
  stars: number;
  photo: string;
  checkIn: string;
  checkOut: string;
  checkInTime: string;
  checkOutTime: string;
  nights: number;
  rooms: number;
  adults: number;
  roomName: string;
  roomLines: string[];
  inclusions: string[];
  breakfast: boolean;
  policy: string[];
};

/** How long we show the room as held. BOS has not said, so this stays on the safe side. */
const HOLD_MINUTES = 10;
const MAX_OPEN_HOLDS = 3;
const STUCK_MS = 3 * 60_000;
/** BOS product id for hotels in AddPayment (from the Hotel API docs). */
const HOTEL_PRODUCT_ID = '26';

type BookingState = { kind: 'confirmed' | 'cancelled' | 'open' | 'unknown'; detail: string; voucher: string };

@Injectable()
export class HotelOrdersService implements OnModuleInit, OnModuleDestroy {
  private readonly logger = new Logger(HotelOrdersService.name);
  private timer?: NodeJS.Timeout;

  constructor(
    @InjectModel(HotelOrder.name) private readonly orders: Model<HotelOrderDocument>,
    @InjectModel(Traveller.name) private readonly travellers: Model<TravellerDocument>,
    private readonly bos: BosHotelClient,
    private readonly hotels: HotelService,
    private readonly razorpay: BookRazorpayClient,
  ) {}

  /** In production, finish orders whose traveller closed the page after paying, and retry refunds. */
  onModuleInit() {
    if (this.bos.environment() !== 'production') return;
    this.timer = setInterval(() => void this.sweep().catch((e) => this.logger.warn(`Hotel order check failed: ${String(e)}`)), 60_000);
    this.timer.unref();
  }

  onModuleDestroy() {
    if (this.timer) clearInterval(this.timer);
  }

  async checkout(travellerId: string, input: HotelCheckoutDto) {
    const environment = this.bos.environment();
    // Real bookings need real money, and test bookings must never take any.
    if (environment === 'production' && (!this.razorpay.configured() || this.razorpay.isTestMode())) {
      throw new ServiceUnavailableException('Hotel booking is not open yet. Please try again later.');
    }
    const traveller = await this.travellers.findById(travellerId);
    if (!traveller || traveller.status !== 'active') throw new UnauthorizedException('Sign in again.');
    const held = await this.orders.countDocuments({ travellerId: traveller._id, status: 'pending', holdUntil: { $gt: new Date() } });
    if (held >= MAX_OPEN_HOLDS) throw new ConflictException('You already have rooms on hold. Pay for them in My trips, or try again in a few minutes.');

    // Always the live price, never the cached one.
    const { search, detail, plans } = await this.hotels.detail(input.searchId, input.hotelId, true);
    const { hotelKey } = this.hotels.pick(input.searchId, input.hotelId);
    const plan = detail.plans.find((p) => p.id === input.planId);
    const rateplanId = plans.get(input.planId);
    if (!plan || !rateplanId) throw new ConflictException('This room is not available any more. Please pick another room.');
    const stay = search.stay;
    if (input.rooms.length !== stay.rooms.length || input.rooms.some((r, i) => r.adults.length !== stay.rooms[i].adults)) {
      throw new BadRequestException('Enter the name of every guest in every room.');
    }
    const price = priceHotel(toPaise(plan.total));
    if (price.netFarePaise !== toPaise(input.expectedFare)) throw new ConflictException('The price of this room has changed. Please check the room again.');

    const guests: HotelOrderGuest[] = input.rooms.flatMap((r, i) =>
      r.adults.map((g) => ({ room: i + 1, title: g.title, firstName: g.firstName.trim(), lastName: g.lastName.trim(), type: 'adult' as const })),
    );
    const lead = guests[0];
    const hold = await this.bos.call('HotelTempBooking', {
      CustomerName: `${lead.firstName} ${lead.lastName}`,
      CustomerAddress: input.address.trim(),
      CustomerMobile: input.mobile,
      CustomerPostalCode: input.pinCode,
      HotelKey: hotelKey,
      SearchKey: search.searchKey,
      RateplanId: rateplanId,
      PassengerEmail: traveller.email,
      PassengerMobile: input.mobile,
      OccupantEmail: traveller.email,
      OccupantMobile: input.mobile,
      PAXDetails: guests.map((g, i) => ({ EmployeeID: String(i + 1), FirstName: g.firstName, LastName: g.lastName, Passengertyp: 'Adult', RoomNo: String(g.room), Title: g.title })),
      Remarks: 'Book by Broget AI',
      SpecialRequestRemarks: (input.requests ?? '').trim(),
      PANnumber: (input.pan ?? '').toUpperCase(),
    });
    if (!hold.ok) {
      if (hold.kind === 'rejected') throw new ConflictException(`The hotel could not hold this room: ${hold.message}`);
      throw new BadGatewayException(hold.message);
    }
    const bookingRef = String(field(hold.data, 'bookingRefNo') ?? '').trim();
    if (!bookingRef) throw new BadGatewayException('The hotel did not confirm the hold. Please try again.');
    if (/^true$/i.test(String(field(hold.data, 'isPriceChanged') ?? ''))) {
      throw new ConflictException('The hotel changed the price of this room. Please check the room again.');
    }

    const stayInfo: HotelStay = {
      hotelName: detail.name,
      address: detail.address,
      city: detail.city || stay.name,
      stars: detail.stars,
      photo: detail.photo,
      checkIn: stay.checkIn,
      checkOut: stay.checkOut,
      checkInTime: detail.checkInTime,
      checkOutTime: detail.checkOutTime,
      nights: stay.nights,
      rooms: stay.rooms.length,
      adults: guests.length,
      roomName: plan.name,
      roomLines: plan.rooms,
      inclusions: plan.inclusions,
      breakfast: plan.breakfast,
      policy: plan.policy,
    };
    const order = await this.orders.create({
      requestId: `HTL${randomBytes(6).toString('hex')}`,
      travellerId: traveller._id,
      travellerName: traveller.fullName,
      travellerEmail: traveller.email,
      travellerPhone: input.mobile,
      environment,
      ...price,
      paymentMode: environment === 'production' ? 'razorpay' : 'test',
      holdUntil: new Date(Date.now() + HOLD_MINUTES * 60_000),
      bookingRef,
      searchKey: search.searchKey,
      stay: stayInfo,
      guests,
      note: 'Room held, waiting for payment',
    });
    if (environment === 'production') {
      try {
        const rzp = await this.razorpay.createOrder({
          amountPaise: price.totalPaise,
          receipt: order.requestId,
          notes: { requestId: order.requestId, product: 'hotel', hotel: stayInfo.hotelName.slice(0, 200) },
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
    if (this.lapsed(order)) throw new ConflictException('The room is no longer on hold. Please search again.');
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

  /**
   * BOS has no "cancellation charges" call for hotels, so the charge is only known after cancelling.
   * The traveller gets back what they paid for the room minus the hotel's charge. Our fee is not refunded.
   */
  async cancel(travellerId: string, requestId: string) {
    const order = this.assertCancellable(await this.own(travellerId, requestId));
    const claimed = await this.move(order, ['ticketed'], { status: 'cancelling', stageAt: new Date() });
    if (!claimed) throw new ConflictException('This booking is already being cancelled.');

    const result = await this.bos.call('HotelCancellation', { BookingRefNo: claimed.bookingRef });
    if (!result.ok) {
      // Ask BOS what really happened before telling the traveller anything.
      const state = await this.readBooking(claimed);
      if (state.kind === 'confirmed') {
        await this.move(claimed, ['cancelling'], { status: 'ticketed', note: `Cancellation refused: ${result.message}` });
        throw new ConflictException(`The hotel did not accept the cancellation: ${result.message} Your booking is still valid.`);
      }
      const review = await this.move(claimed, ['cancelling'], { status: 'review', stage: 'none', note: `Cancellation not clear (${state.detail || result.message}). Check the charge with BOS, then refund by hand.` });
      return this.present(review ?? (await this.fresh(claimed)));
    }
    const penaltyPaise = toPaise(field(result.data, 'cancellationPenalty'));
    const refundPaise = Math.max(0, claimed.netFarePaise - penaltyPaise);
    const cancelled = await this.move(claimed, ['cancelling'], {
      status: 'cancelled',
      refundPaise,
      refundStatus: refundPaise > 0 && claimed.paymentId ? 'pending' : 'none',
      note: `Cancelled by traveller. Hotel charge ${toRupees(penaltyPaise)}`,
    });
    return this.present(cancelled ? await this.refund(cancelled) : await this.fresh(claimed));
  }

  async listForAdmin() {
    const found = await this.orders.find().sort({ createdAt: -1 }).limit(200);
    return found.map((o) => ({ ...this.present(o), environment: o.environment, bookingRef: o.bookingRef, paymentId: o.paymentId, refundId: o.refundId, stage: o.stage, note: o.note }));
  }

  /** For orders stuck in review, after our team confirmed with BOS that there is no valid booking. */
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

  private async fresh(order: HotelOrderDocument) {
    return (await this.orders.findById(order._id)) ?? order;
  }

  /** Changes the order only while it is still in one of the given states. Null means another request was first. */
  private move(order: HotelOrderDocument, from: HotelOrder['status'][], change: Partial<HotelOrder>) {
    return this.orders.findOneAndUpdate({ _id: order._id, status: { $in: from } }, { $set: change }, { new: true });
  }

  /** Moves an order forward as far as it can go now. Safe to call again and again. */
  private async advance(order: HotelOrderDocument): Promise<HotelOrderDocument> {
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
      const state = await this.readBooking(order);
      const change: Partial<HotelOrder> =
        state.kind === 'confirmed'
          ? { status: 'ticketed', note: 'Cancellation did not finish, booking is valid' }
          : { status: 'review', stage: 'none', note: `Cancellation stopped half way (${state.detail}). Check with BOS, then refund by hand.` };
      return (await this.move(order, ['cancelling'], change)) ?? this.fresh(order);
    }
    return order;
  }

  /** Asks Razorpay for a captured payment and, when the amount matches, confirms the room. */
  private async settle(order: HotelOrderDocument) {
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

  /** AddPayment (debits our BOS wallet), then HotelTicketing. The status change makes sure only one request does this. */
  private async issue(order: HotelOrderDocument): Promise<HotelOrderDocument> {
    const claimed = await this.move(order, ['paid'], { status: 'ticketing', stage: 'add_money', stageAt: new Date() });
    if (!claimed) return this.fresh(order);

    const money = await this.bos.call('AddPayment', { IMEI_Number: '', ClientRefNo: claimed.requestId, RefNo: claimed.bookingRef, TransactionType: 0, ProductId: HOTEL_PRODUCT_ID });
    if (!money.ok) {
      if (money.kind === 'rejected') return this.fail(claimed, `BOS did not accept the payment: ${money.message}`);
      return this.review(claimed, `No clear answer while adding money: ${money.message} Check the BOS wallet.`);
    }
    const paymentId = String(field(money.data, 'paymentID') ?? '').trim();
    if (!paymentId) return this.review(claimed, 'BOS took the money but sent no paymentID, so the booking was not confirmed. Check the BOS wallet.');
    const debited = toPaise(field(money.data, 'debitedAmount') ?? field(money.data, 'amount'));
    const note = debited > claimed.netFarePaise + 100 ? `BOS debited ${toRupees(debited)}, more than the room price ${toRupees(claimed.netFarePaise)}` : claimed.note;
    const ready = (await this.move(claimed, ['ticketing'], { stage: 'ticket', stageAt: new Date(), bosPaymentId: paymentId, note })) ?? claimed;

    const ticket = await this.bos.call('HotelTicketing', { BookingRefNo: ready.bookingRef, SearchKey: ready.searchKey, paymentID: paymentId }, 90_000);
    const voucher = ticket.ok ? String(field(ticket.data, 'hotelvoucherNumber') ?? '').trim() : '';
    if (voucher) return this.confirm(ready, voucher);
    return this.recheck(ready, !ticket.ok && ticket.kind === 'rejected' ? ticket.message : '');
  }

  /** Reads the real booking state. `refusal` is set when BOS clearly refused, so a full refund is safe. */
  private async recheck(order: HotelOrderDocument, refusal = '') {
    const state = await this.readBooking(order);
    if (state.kind === 'confirmed') return this.confirm(order, state.voucher || order.voucher || order.bookingRef);
    if (state.kind === 'cancelled' || (refusal && state.kind === 'open')) {
      return this.fail(order, `Booking not confirmed: ${refusal || state.detail}. Ask BOS to reverse the wallet debit.`);
    }
    return this.review(order, `Booking not confirmed yet: ${refusal || state.detail}`);
  }

  private async readBooking(order: HotelOrderDocument): Promise<BookingState> {
    const r = await this.bos.call('HotelRequery', { BookingRefNo: order.bookingRef, VoucherId: order.voucher || '' });
    if (!r.ok) return { kind: 'unknown', detail: r.message, voucher: '' };
    const detail = String(field(r.data, 'ticketStatusDesc') ?? '').trim();
    const voucher = String(field(r.data, 'hotelvoucherNumber') ?? field(r.data, 'voucherNumber') ?? '').trim();
    const kind = /cancel/i.test(detail) ? 'cancelled' : /confirm|vouchered|booked|ticketed|success/i.test(detail) ? 'confirmed' : /pending|fail|hold|block|reject/i.test(detail) ? 'open' : 'unknown';
    return { kind, detail, voucher };
  }

  private async confirm(order: HotelOrderDocument, voucher: string) {
    const done = await this.move(order, ['ticketing', 'review'], { status: 'ticketed', voucher, note: 'Booking confirmed' });
    if (done) this.logger.log(`Hotel order ${order.requestId} confirmed`);
    return done ?? this.fresh(order);
  }

  private async review(order: HotelOrderDocument, note: string) {
    this.logger.error(`Hotel order ${order.requestId} needs a check: ${note}`);
    return (await this.move(order, ['ticketing', 'review'], { status: 'review', stageAt: new Date(), note })) ?? this.fresh(order);
  }

  /** No booking: give back everything the traveller paid. */
  private async fail(order: HotelOrderDocument, note: string) {
    this.logger.warn(`Hotel order ${order.requestId} failed: ${note}`);
    const failed = await this.move(order, ['ticketing', 'review'], { status: 'failed', note, ...(order.paymentId ? { refundStatus: 'pending' as const, refundPaise: order.totalPaise } : {}) });
    return failed ? this.refund(failed) : this.fresh(order);
  }

  /** Sends the refund through Razorpay. It looks for an earlier refund first, so a retry never pays twice. */
  private async refund(order: HotelOrderDocument): Promise<HotelOrderDocument> {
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
      this.logger.error(`Refund for hotel order ${claimed.requestId} will be tried again: ${error instanceof Error ? error.message : 'unknown error'}`);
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
    for (const order of open) await this.advance(order).catch((e) => this.logger.warn(`Hotel order ${order.requestId}: ${String(e)}`));
  }

  private assertCancellable(order: HotelOrderDocument) {
    if (order.status !== 'ticketed') throw new BadRequestException('Only confirmed bookings can be cancelled.');
    if (order.environment !== this.bos.environment()) throw new BadRequestException('This was a test booking from an older setup, there is nothing to cancel.');
    if (String((order.stay as HotelStay).checkIn) <= indiaNow().date) throw new BadRequestException('Check-in day has come, so the booking can not be cancelled online. Please contact support.');
    return order;
  }

  // ---- output ----

  private lapsed(order: HotelOrderDocument) {
    return order.status === 'pending' && (order.holdUntil?.getTime() ?? 0) < Date.now();
  }

  private present(order: HotelOrderDocument) {
    const created = (order as HotelOrderDocument & { createdAt?: Date }).createdAt ?? new Date();
    const lapsed = this.lapsed(order);
    const payable = order.status === 'pending' && !lapsed && order.environment === this.bos.environment();
    return {
      kind: 'hotel' as const,
      requestId: order.requestId,
      status: lapsed ? ('expired' as const) : order.status,
      testBooking: order.environment !== 'production',
      holdUntil: payable ? (order.holdUntil?.toISOString() ?? null) : null,
      netFare: toRupees(order.netFarePaise),
      markup: toRupees(order.markupPaise),
      gst: toRupees(order.gstPaise),
      total: toRupees(order.totalPaise),
      voucher: order.voucher,
      razorpay:
        payable && order.gatewayOrderId && this.razorpay.configured()
          ? { keyId: this.razorpay.keyId(), orderId: order.gatewayOrderId, amount: order.totalPaise, currency: 'INR', testMode: this.razorpay.isTestMode() }
          : null,
      refund: order.refundStatus === 'none' ? null : { amount: toRupees(order.refundPaise), done: order.refundStatus === 'done' },
      travellerName: order.travellerName,
      travellerEmail: order.travellerEmail,
      travellerPhone: order.travellerPhone,
      stay: order.stay as HotelStay,
      guests: order.guests.map((g) => ({ room: g.room, title: g.title, firstName: g.firstName, lastName: g.lastName })),
      createdAt: created.toISOString(),
    };
  }
}

export type PublicHotelOrder = ReturnType<HotelOrdersService['present']>;
