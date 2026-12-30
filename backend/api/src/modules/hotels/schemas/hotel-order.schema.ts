import { Prop, Schema, SchemaFactory } from '@nestjs/mongoose';
import { HydratedDocument, SchemaTypes, Types } from 'mongoose';

/**
 * pending: room held, waiting for payment. paid: money received, booking not started.
 * ticketing: booking being confirmed. review: BOS did not answer clearly, checked again later or by our team.
 * failed: no booking (any payment is refunded). cancelling / cancelled: traveller cancelled.
 */
export const HOTEL_ORDER_STATUSES = ['pending', 'paid', 'ticketing', 'review', 'ticketed', 'cancelling', 'cancelled', 'failed'] as const;
export type HotelOrderStatus = (typeof HOTEL_ORDER_STATUSES)[number];

export type HotelOrderGuest = { room: number; title: string; firstName: string; lastName: string; type: 'adult' | 'child' };

@Schema({ timestamps: true, collection: 'hotel_orders' })
export class HotelOrder {
  @Prop({ required: true, unique: true })
  requestId!: string;

  @Prop({ required: true, type: SchemaTypes.ObjectId, index: true })
  travellerId!: Types.ObjectId;

  @Prop({ default: '' })
  travellerName!: string;

  @Prop({ default: '' })
  travellerEmail!: string;

  @Prop({ default: '' })
  travellerPhone!: string;

  /** Where the room was booked. Only a server running in the same mode may act on the order. */
  @Prop({ required: true, enum: ['uat', 'production'] })
  environment!: 'uat' | 'production';

  @Prop({ enum: HOTEL_ORDER_STATUSES, default: 'pending', index: true })
  status!: HotelOrderStatus;

  /** Last BOS step started, so a restart never debits or confirms twice. */
  @Prop({ enum: ['none', 'add_money', 'ticket'], default: 'none' })
  stage!: 'none' | 'add_money' | 'ticket';

  @Prop({ type: Date, default: null })
  stageAt!: Date | null;

  @Prop({ required: true })
  netFarePaise!: number;

  @Prop({ required: true })
  markupPaise!: number;

  @Prop({ required: true })
  gstPaise!: number;

  @Prop({ required: true })
  totalPaise!: number;

  @Prop({ default: '' })
  paymentMode!: string;

  @Prop({ default: '', index: true })
  gatewayOrderId!: string;

  @Prop({ default: '' })
  paymentId!: string;

  @Prop({ type: Date, default: null })
  holdUntil!: Date | null;

  /** BOS BookingRefNo from HotelTempBooking. */
  @Prop({ default: '' })
  bookingRef!: string;

  /** BOS SearchKey of the search the room came from. HotelTicketing needs it again. */
  @Prop({ default: '' })
  searchKey!: string;

  /** BOS paymentID from AddPayment. HotelTicketing must send it back. */
  @Prop({ default: '' })
  bosPaymentId!: string;

  /** Hotel voucher number from HotelTicketing. */
  @Prop({ default: '' })
  voucher!: string;

  @Prop({ type: Object, default: {} })
  stay!: Record<string, unknown>;

  @Prop({ type: [Object], default: [] })
  guests!: HotelOrderGuest[];

  @Prop({ enum: ['none', 'pending', 'done'], default: 'none', index: true })
  refundStatus!: 'none' | 'pending' | 'done';

  @Prop({ default: 0 })
  refundPaise!: number;

  @Prop({ default: '' })
  refundId!: string;

  @Prop({ type: Date, default: null })
  refundTriedAt!: Date | null;

  /** Internal note for our team. */
  @Prop({ default: '' })
  note!: string;
}

export type HotelOrderDocument = HydratedDocument<HotelOrder>;
export const HotelOrderSchema = SchemaFactory.createForClass(HotelOrder);
HotelOrderSchema.index({ createdAt: -1 });
