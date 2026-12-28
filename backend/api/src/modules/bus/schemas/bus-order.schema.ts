import { Prop, Schema, SchemaFactory } from '@nestjs/mongoose';
import { HydratedDocument, SchemaTypes, Types } from 'mongoose';

/**
 * pending: seats held, waiting for payment. paid: money received, ticket not started.
 * ticketing: ticket being issued. review: BOS did not answer clearly, checked again later or by our team.
 * failed: no ticket (any payment is refunded). cancelling / cancelled: traveller cancelled.
 */
export const BUS_ORDER_STATUSES = ['pending', 'paid', 'ticketing', 'review', 'ticketed', 'cancelling', 'cancelled', 'failed'] as const;
export type BusOrderStatus = (typeof BUS_ORDER_STATUSES)[number];

export type BusOrderPassenger = { seat: string; name: string; title: string; gender: string; age: number; farePaise: number; idLast4?: string };

@Schema({ timestamps: true, collection: 'bus_orders' })
export class BusOrder {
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

  /** Where the seats were booked. Only a server running in the same mode may act on the order. */
  @Prop({ required: true, enum: ['mock', 'uat', 'production'] })
  environment!: 'mock' | 'uat' | 'production';

  @Prop({ enum: BUS_ORDER_STATUSES, default: 'pending', index: true })
  status!: BusOrderStatus;

  /** Last BOS step started, so a restart never debits or tickets twice. */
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

  /** BOS booking_RefNo from BusTempBooking. */
  @Prop({ default: '' })
  bookingRef!: string;

  /** BOS paymentID from BusAddMoney. BusTicketing must send it back as PaymentID. */
  @Prop({ default: '' })
  bosPaymentId!: string;

  @Prop({ default: '' })
  pnr!: string;

  @Prop({ type: Object, default: {} })
  trip!: Record<string, unknown>;

  @Prop({ type: [Object], default: [] })
  passengers!: BusOrderPassenger[];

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

export type BusOrderDocument = HydratedDocument<BusOrder>;
export const BusOrderSchema = SchemaFactory.createForClass(BusOrder);
BusOrderSchema.index({ createdAt: -1 });
